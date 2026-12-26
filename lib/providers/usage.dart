import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/models/usage_period.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/usage.g.dart';

const _topCount = 5;
const usageAllLimit = 2000;
const _flushInterval = Duration(seconds: 60);
const _maxTrackedConnections = 4096;
const _maxPendingKeys = 512;

typedef _UsageBucketKey = ({
  int day,
  int hour,
  String app,
  String domain,
  String host,
  String node,
  bool direct,
});

class _UsageBucket {
  _UsageBucket({
    required this.slot,
    required this.app,
    required this.domain,
    required this.host,
    required this.node,
    required this.direct,
    required this.up,
    required this.down,
  });

  final DateTime slot;
  final String app;
  final String domain;
  final String host;
  final String node;
  final bool direct;
  int up;
  int down;

  UsageSample toSample() => UsageSample(
    slot: slot,
    app: app,
    domain: domain,
    host: host,
    node: node,
    direct: direct,
    up: up,
    down: down,
  );
}

class _TrackedConnection {
  _TrackedConnection({
    required this.app,
    required this.domain,
    required this.host,
    required this.node,
    required this.direct,
    required this.upload,
    required this.download,
  });

  final String app;
  final String domain;
  final String host;
  final String node;
  final bool direct;
  int upload;
  int download;
}

class UsageRecorder {
  UsageRecorder(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final UsageDatabase _database;
  final DateTime Function() _clock;
  final _tracked = <String, _TrackedConnection>{};
  final _pending = <_UsageBucketKey, _UsageBucket>{};
  Timer? _timer;
  Future<void> _writes = Future.value();
  bool _disposed = false;

  void trackRequest(TrackerInfo info) {
    if (_disposed) {
      return;
    }
    final host = info.metadata.host.trim().toLowerCase();
    final effectiveHost = host.isNotEmpty
        ? host
        : info.metadata.destinationIP.trim();
    final domain = host.isNotEmpty ? _extractDomain(host) : '';
    final node = info.chains.firstOrNull ?? '';
    final direct = node == 'DIRECT';
    final app = info.metadata.process.trim();

    final entry = _TrackedConnection(
      app: app,
      domain: domain,
      host: effectiveHost,
      node: direct ? 'DIRECT' : node,
      direct: direct,
      upload: info.upload,
      download: info.download,
    );
    _tracked.remove(info.id);
    _tracked[info.id] = entry;
    while (_tracked.length > _maxTrackedConnections) {
      _tracked.remove(_tracked.keys.first);
    }

    if (info.upload > 0 || info.download > 0) {
      _enqueueSample(entry, info.upload, info.download);
    }
  }

  void trackTraffic(Map<String, RequestTraffic> traffic) {
    if (_disposed || traffic.isEmpty) {
      return;
    }
    for (final MapEntry(key: id, value: report) in traffic.entries) {
      final entry = _tracked[id];
      if (entry == null) {
        continue;
      }
      final deltaUp = report.upload - entry.upload;
      final deltaDown = report.download - entry.download;
      if (deltaUp <= 0 && deltaDown <= 0) {
        continue;
      }
      entry.upload = math.max(entry.upload, report.upload);
      entry.download = math.max(entry.download, report.download);
      _enqueueSample(
        entry,
        deltaUp > 0 ? deltaUp : 0,
        deltaDown > 0 ? deltaDown : 0,
      );
    }
  }

  void _enqueueSample(_TrackedConnection entry, int up, int down) {
    final now = _clock().toLocal();
    final key = (
      day: usageDay(now),
      hour: now.hour,
      app: entry.app,
      domain: entry.domain,
      host: entry.host,
      node: entry.node,
      direct: entry.direct,
    );
    final existing = _pending[key];
    if (existing != null) {
      existing.up += up;
      existing.down += down;
    } else {
      _pending[key] = _UsageBucket(
        slot: now,
        app: entry.app,
        domain: entry.domain,
        host: entry.host,
        node: entry.node,
        direct: entry.direct,
        up: up,
        down: down,
      );
    }
    if (_pending.length >= _maxPendingKeys) {
      unawaited(flush());
      return;
    }
    _timer ??= Timer(_flushInterval, () {
      _timer = null;
      unawaited(flush());
    });
  }

  Future<void> flush() {
    _timer?.cancel();
    _timer = null;
    if (_pending.isEmpty) {
      return _writes;
    }
    final batch = [for (final bucket in _pending.values) bucket.toSample()];
    _pending.clear();
    _writes = _writes.then((_) => _database.recordSamples(batch)).catchError((
      Object error,
    ) {
      commonPrint.log(
        'Unable to persist usage samples: $error',
        logLevel: LogLevel.warning,
      );
    });
    return _writes;
  }

  Future<void> clear() async {
    _timer?.cancel();
    _timer = null;
    _pending.clear();
    await _writes;
    await _database.clearAll();
  }

  void dispose() {
    _disposed = true;
    unawaited(flush());
  }

  static String _extractDomain(String host) {
    final cleaned = host.endsWith('.')
        ? host.substring(0, host.length - 1)
        : host;
    if (cleaned.isEmpty || _isIpLiteral(cleaned)) {
      return '';
    }
    final parts = cleaned.split('.');
    if (parts.length <= 2) {
      return cleaned;
    }
    final last = parts[parts.length - 1];
    final secondLast = parts[parts.length - 2];
    if (last.length == 2 && secondLast.length <= 3 && parts.length >= 3) {
      return parts.sublist(parts.length - 3).join('.');
    }
    return parts.sublist(parts.length - 2).join('.');
  }

  static bool _isIpLiteral(String value) {
    if (value.contains(':')) {
      return true;
    }
    final parts = value.split('.');
    if (parts.length != 4) {
      return false;
    }
    return parts.every((part) => int.tryParse(part) != null);
  }
}

@Riverpod(keepAlive: true)
UsageRecorder usageRecorder(Ref ref) {
  final recorder = UsageRecorder(usageDatabase);
  ref.onDispose(recorder.dispose);
  return recorder;
}

@riverpod
String? usageAppLabel(Ref ref, String name) {
  if (name.isEmpty) {
    return null;
  }
  final packages = ref.watch(packagesProvider);
  for (final pkg in packages) {
    if (pkg.packageName == name) {
      final label = pkg.label.trim();
      return label.isEmpty ? null : label;
    }
  }
  return null;
}

String usageShownName(
  AppLocalizations l,
  UsageDimension dimension,
  String name, {
  String? label,
}) {
  if (name.isEmpty) {
    return dimension == UsageDimension.app ? l.unknown : l.other;
  }
  if (dimension == UsageDimension.node && name == 'DIRECT') {
    return l.direct;
  }
  return label ?? name;
}

UsageSum usageSumOf(Iterable<UsageSum> sums) {
  var total = const UsageSum();
  for (final sum in sums) {
    total = total + sum;
  }
  return total;
}

typedef UsageTop = ({List<UsageRank> rows, int count});

typedef UsageDetail = ({
  UsageSum sum,
  int share,
  List<UsageSum> bars,
  List<(UsageDimension, List<UsageRank>)> parts,
});

List<UsageDimension> usageDetailDimensions(UsageDimension dimension) =>
    switch (dimension) {
      UsageDimension.app => const [UsageDimension.domain, UsageDimension.node],
      UsageDimension.domain => const [
        UsageDimension.host,
        UsageDimension.app,
        UsageDimension.node,
      ],
      UsageDimension.host => const [UsageDimension.app, UsageDimension.node],
      UsageDimension.node => const [UsageDimension.app, UsageDimension.domain],
    };

Stream<T> _watched<T>(Future<T> Function() read) {
  StreamSubscription<void>? updates;
  late final StreamController<void> changes;
  changes = StreamController<void>(
    onListen: () {
      updates = usageDatabase.tableUpdates().listen((_) => changes.add(null));
      changes.add(null);
    },
    onCancel: () {
      final cancelled = updates?.cancel();
      unawaited(changes.close());
      return cancelled;
    },
  );
  return changes.stream.asyncMap((_) => read());
}

@riverpod
Stream<List<UsageSum>> usageBars(Ref ref, UsageRange range) {
  return _watched(() async {
    if (range.period == UsagePeriod.day) {
      final hours = await usageDatabase.hours(range.from);
      return [
        for (var hour = 0; hour < range.barCount; hour++)
          hours[hour] ?? const UsageSum(),
      ];
    }
    final days = await usageDatabase.days(range.from, range.to);
    return [
      for (var index = 0; index < range.barCount; index++)
        days[usageDay(range.dateOfBar(index))] ?? const UsageSum(),
    ];
  });
}

@riverpod
Stream<UsageTop> usageTop(Ref ref, UsageDimension dimension, int from, int to) {
  return _watched(() async {
    final rows = await usageDatabase.ranking(
      dimension,
      from,
      to,
      limit: _topCount,
    );
    final count = rows.length < _topCount
        ? rows.length
        : await usageDatabase.nameCount(dimension, from, to);
    return (rows: rows, count: count);
  });
}

@riverpod
Stream<UsageDetail> usageDetail(Ref ref, UsageItem item, UsageRange range) {
  return _watched(() async {
    final daysOfItem = await usageDatabase.daysOf(item, range.from, range.to);
    final allDays = await usageDatabase.days(range.from, range.to);
    final sum = usageSumOf(daysOfItem.values);
    final total = usageSumOf(allDays.values).total;
    final share = total == 0 ? 0 : (sum.total * 200 + total) ~/ (total * 2);
    final bars = range.period == UsagePeriod.day
        ? <UsageSum>[]
        : [
            for (var index = 0; index < range.barCount; index++)
              daysOfItem[usageDay(range.dateOfBar(index))] ?? const UsageSum(),
          ];
    final parts = <(UsageDimension, List<UsageRank>)>[];
    for (final dimension in usageDetailDimensions(item.dimension)) {
      final rows = await usageDatabase.ranking(
        dimension,
        range.from,
        range.to,
        within: item,
        limit: _topCount,
      );
      if (rows.isNotEmpty) {
        parts.add((dimension, rows));
      }
    }
    return (sum: sum, share: share, bars: bars, parts: parts);
  });
}

@riverpod
Stream<UsageSum> usageTotal(Ref ref, int from, int to) {
  return _watched(
    () async => usageSumOf((await usageDatabase.days(from, to)).values),
  );
}

@riverpod
Stream<UsageSum> usageToday(Ref ref) {
  return _watched(() async {
    final today = usageDay(DateTime.now());
    final days = await usageDatabase.days(today, today);
    return days[today] ?? const UsageSum();
  });
}

@riverpod
Stream<List<UsageRank>> usageAll(
  Ref ref,
  UsageDimension dimension,
  int from,
  int to, {
  UsageItem? within,
  String query = '',
}) {
  final terms = query
      .trim()
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .toList();
  return _watched(
    () => usageDatabase.ranking(
      dimension,
      from,
      to,
      within: within,
      terms: terms,
      limit: usageAllLimit,
    ),
  );
}

@riverpod
Stream<bool> usageRecorded(Ref ref) => _watched(() => usageDatabase.recorded());
