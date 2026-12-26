import 'package:drift/native.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/models/usage_period.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late UsageDatabase db;

  setUp(() {
    db = UsageDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('UsageSum aggregates traffic, percentage, equality and formatting', () {
    const empty = UsageSum();
    expect(empty.up, 0);
    expect(empty.down, 0);
    expect(empty.proxy, 0);
    expect(empty.direct, 0);
    expect(empty.total, 0);
    expect(empty.proxyPercent, 0);

    const a = UsageSum(proxyUp: 10, proxyDown: 20, directUp: 5, directDown: 15);
    const b = UsageSum(proxyUp: 30, proxyDown: 40, directUp: 25, directDown: 5);
    final sum = a + b;
    expect(
      sum,
      const UsageSum(proxyUp: 40, proxyDown: 60, directUp: 30, directDown: 20),
    );
    expect(sum.hashCode, (a + b).hashCode);
    expect(sum.up, 70);
    expect(sum.down, 80);
    expect(sum.proxy, 100);
    expect(sum.direct, 50);
    expect(sum.total, 150);
    expect(sum.proxyPercent, 67);
    expect(sum.toString(), 'UsageSum(proxy: 40/60, direct: 30/20)');
  });

  test(
    'recordSamples aggregates hours, days, counts, rankings and daysOf',
    () async {
      expect(await db.recorded(), isFalse);
      await db.recordSamples(const []);
      expect(await db.recorded(), isFalse);

      final day1Slot1 = DateTime(2026, 12, 20, 9, 15);
      final day1Slot2 = DateTime(2026, 12, 20, 9, 45);
      final day1Slot3 = DateTime(2026, 12, 20, 14, 0);
      final day1 = usageDay(day1Slot1);

      await db.recordSamples([
        UsageSample(
          slot: day1Slot1,
          app: 'com.example.browser',
          domain: 'example.com',
          host: 'www.example.com',
          node: 'JP-01',
          direct: false,
          up: 100,
          down: 400,
        ),
        UsageSample(
          slot: day1Slot2,
          app: 'com.example.browser',
          domain: 'example.com',
          host: 'www.example.com',
          node: 'JP-01',
          direct: false,
          up: 50,
          down: 150,
        ),
        UsageSample(
          slot: day1Slot2,
          app: 'com.example.chat',
          domain: 'chat_100%.org',
          host: 'api.chat_100%.org',
          node: 'ignored-node',
          direct: true,
          up: 20,
          down: 80,
        ),
        UsageSample(
          slot: day1Slot3,
          app: '',
          domain: 'video.net',
          host: 'cdn.video.net',
          node: 'US-01',
          direct: false,
          up: 1000,
          down: 2000,
        ),
      ]);

      expect(await db.recorded(), isTrue);

      final hours = await db.hours(day1);
      expect(
        hours[9],
        const UsageSum(
          proxyUp: 150,
          proxyDown: 550,
          directUp: 20,
          directDown: 80,
        ),
      );
      expect(hours[14], const UsageSum(proxyUp: 1000, proxyDown: 2000));

      final days = await db.days(day1, day1);
      expect(
        days[day1],
        const UsageSum(
          proxyUp: 1150,
          proxyDown: 2550,
          directUp: 20,
          directDown: 80,
        ),
      );

      expect(await db.nameCount(UsageDimension.app, day1, day1), 3);
      expect(await db.nameCount(UsageDimension.domain, day1, day1), 3);
      expect(await db.nameCount(UsageDimension.host, day1, day1), 3);
      expect(await db.nameCount(UsageDimension.node, day1, day1), 3);

      final appRanking = await db.ranking(UsageDimension.app, day1, day1);
      expect(appRanking.map((r) => r.name).toList(), [
        'com.example.browser',
        'com.example.chat',
        '',
      ]);
      expect(appRanking.first, (
        name: 'com.example.browser',
        up: 150,
        down: 550,
      ));

      final nodeRanking = await db.ranking(
        UsageDimension.node,
        day1,
        day1,
        limit: 2,
      );
      expect(nodeRanking.map((r) => r.name).toList(), ['US-01', 'JP-01']);

      final withinDirect = await db.ranking(
        UsageDimension.domain,
        day1,
        day1,
        within: (dimension: UsageDimension.node, name: 'DIRECT'),
      );
      expect(withinDirect, [(name: 'chat_100%.org', up: 20, down: 80)]);

      final escapedSearch = await db.ranking(
        UsageDimension.domain,
        day1,
        day1,
        terms: const ['100%'],
      );
      expect(escapedSearch, [(name: 'chat_100%.org', up: 20, down: 80)]);

      final itemDays = await db.daysOf(
        (dimension: UsageDimension.app, name: 'com.example.browser'),
        day1,
        day1,
      );
      expect(itemDays, {day1: const UsageSum(proxyUp: 150, proxyDown: 550)});

      await db.clearAll();
      expect(await db.recorded(), isFalse);
    },
  );

  test(
    'foldSmallHosts rolls small hosts into empty host and day rollover closes old days',
    () async {
      final day1Slot = DateTime(2026, 12, 19, 10);
      final day2Slot = DateTime(2026, 12, 20, 10);
      final day0Slot = DateTime(2026, 12, 18, 10);
      final day1 = usageDay(day1Slot);

      await db.recordSamples([
        UsageSample(
          slot: day1Slot,
          app: 'app',
          domain: 'd.com',
          host: 'big.d.com',
          node: 'N1',
          direct: false,
          up: 500,
          down: 500,
        ),
        UsageSample(
          slot: day1Slot,
          app: 'app',
          domain: 'd.com',
          host: 'small1.d.com',
          node: 'N1',
          direct: false,
          up: 10,
          down: 20,
        ),
        UsageSample(
          slot: day1Slot,
          app: 'app',
          domain: 'd.com',
          host: 'small2.d.com',
          node: 'N1',
          direct: false,
          up: 5,
          down: 15,
        ),
      ]);

      await db.foldSmallHosts(day1, keep: 1);

      final hosts = await db.ranking(UsageDimension.host, day1, day1);
      expect(hosts, [
        (name: 'big.d.com', up: 500, down: 500),
        (name: '', up: 15, down: 35),
      ]);

      await db.recordSamples([
        UsageSample(
          slot: day2Slot,
          app: 'app',
          domain: 'd.com',
          host: 'next.d.com',
          node: 'N1',
          direct: false,
          up: 10,
          down: 10,
        ),
      ]);

      await db.recordSamples([
        UsageSample(
          slot: day0Slot,
          app: 'app',
          domain: 'd.com',
          host: 'old.d.com',
          node: 'N1',
          direct: false,
          up: 1,
          down: 2,
        ),
      ]);

      final allDays = await db.days(usageDay(day0Slot), usageDay(day2Slot));
      expect(allDays.keys.toSet(), {
        usageDay(day0Slot),
        day1,
        usageDay(day2Slot),
      });
    },
  );

  test('usageDatabase getter and setter swap active instance', () {
    final original = usageDatabase;
    addTearDown(() => usageDatabase = original);
    usageDatabase = db;
    expect(identical(usageDatabase, db), isTrue);
  });

  test(
    'UsageRecorder coalesces repeated traffic updates before flush',
    () async {
      var now = DateTime(2026, 12, 26, 21, 10);
      final recorder = UsageRecorder(db, clock: () => now);
      addTearDown(recorder.dispose);

      final tracker = TrackerInfo(
        id: 'c1',
        upload: 100,
        download: 200,
        start: now,
        metadata: const Metadata(
          host: 'api.example.com',
          destinationIP: '1.1.1.1',
          process: 'com.example.app',
        ),
        chains: const ['HY2', 'PROXY'],
        rule: 'MATCH',
        rulePayload: '',
      );

      recorder.trackRequest(tracker);
      recorder.trackTraffic(const {'c1': (upload: 250, download: 600)});
      now = DateTime(2026, 12, 26, 21, 12);
      recorder.trackTraffic(const {'c1': (upload: 400, download: 1000)});

      await recorder.flush();

      final day = usageDay(now);
      final hours = await db.hours(day);
      expect(hours[21], const UsageSum(proxyUp: 400, proxyDown: 1000));

      final hosts = await db.ranking(UsageDimension.host, day, day);
      expect(hosts, [(name: 'api.example.com', up: 400, down: 1000)]);
    },
  );
}
