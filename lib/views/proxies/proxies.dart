import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/proxies/list.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_parsing/path_parsing.dart';

import 'tab.dart';

const double proxiesConnectFabSize = 56;
const double _connectFabBottomGap = 16;
const double proxiesConnectFabClearance =
    proxiesConnectFabSize + _connectFabBottomGap;

class ProxiesView extends ConsumerStatefulWidget {
  const ProxiesView({super.key, this.picker = false});

  /// Leaves the bar only its search and delay test, for picking a proxy from a
  /// sheet.
  final bool picker;

  @override
  ConsumerState<ProxiesView> createState() => _ProxiesViewState();
}

class _ProxiesViewState extends ConsumerState<ProxiesView> {
  final GlobalKey<ProxiesTabViewState> _proxiesTabKey = GlobalKey();

  // The same instance on every build, so the bar changing with the current
  // group or its delay test leaves the page alone.
  late final _tabView = ProxiesTabView(
    key: _proxiesTabKey,
    picker: widget.picker,
  );
  bool _isTab = false;

  void _updateStyle(
    ProxiesStyleProps Function(ProxiesStyleProps state) update,
  ) {
    ref.read(proxiesStyleSettingProvider.notifier).update(update);
  }

  List<PopupMenuItem> _buildMenuItems(
    BuildContext context,
    ProxiesStyleProps style,
  ) {
    final appLocalizations = context.appLocalizations;
    return [
      _optionsMenuItem(
        glyph: AppGlyphs.appsList,
        label: appLocalizations.style,
        section: const PopupMenuSection(),
        options: ProxiesType.values,
        value: style.type,
        textOf: (type) => type.label,
        onSelected: (type) =>
            _updateStyle((state) => state.copyWith(type: type)),
      ),
      _optionsMenuItem(
        glyph: AppGlyphs.sort,
        label: appLocalizations.sort,
        options: ProxiesSortType.values,
        value: style.sortType,
        textOf: (type) => switch (type) {
          ProxiesSortType.none => appLocalizations.defaultText,
          ProxiesSortType.delay => appLocalizations.delay,
          ProxiesSortType.name => appLocalizations.name,
        },
        onSelected: (type) =>
            _updateStyle((state) => state.copyWith(sortType: type)),
      ),
      _optionsMenuItem(
        glyph: AppGlyphs.dashboard,
        label: appLocalizations.layout,
        options: ProxiesLayout.values,
        value: style.layout,
        textOf: (layout) => switch (layout) {
          ProxiesLayout.tight => appLocalizations.tight,
          ProxiesLayout.standard => appLocalizations.standard,
          ProxiesLayout.loose => appLocalizations.loose,
        },
        onSelected: (layout) =>
            _updateStyle((state) => state.copyWith(layout: layout)),
      ),
      _optionsMenuItem(
        glyph: AppGlyphs.textSize,
        label: appLocalizations.size,
        options: ProxyCardType.values,
        value: style.cardType,
        textOf: (type) => type.label,
        onSelected: (type) =>
            _updateStyle((state) => state.copyWith(cardType: type)),
      ),
      if (style.type == ProxiesType.list)
        _optionsMenuItem(
          glyph: AppGlyphs.iconTile,
          label: appLocalizations.iconStyle,
          options: ProxiesIconStyle.values,
          value: style.iconStyle,
          textOf: (iconStyle) => switch (iconStyle) {
            ProxiesIconStyle.filled => appLocalizations.iconStyleFilled,
            ProxiesIconStyle.plain => appLocalizations.iconStylePlain,
            ProxiesIconStyle.hidden => appLocalizations.iconStyleHidden,
          },
          onSelected: (iconStyle) =>
              _updateStyle((state) => state.copyWith(iconStyle: iconStyle)),
        ),
      PopupMenuItem(
        glyph: AppGlyphs.eyeOff,
        label: appLocalizations.hideTimeoutProxies,
        checked: style.hideTimeoutProxies,
        section: const PopupMenuSection(),
        onPressed: () => _updateStyle(
          (state) =>
              state.copyWith(hideTimeoutProxies: !state.hideTimeoutProxies),
        ),
      ),
    ];
  }

  IconButtonData? _buildPrimaryAction(bool isTab) {
    if (!isTab) {
      return null;
    }
    final isDelayTesting = ref.watch(currentGroupDelayTestingProvider);
    return IconButtonData(
      glyph: AppGlyphs.bolt,
      onPressed: () {
        _proxiesTabKey.currentState?.delayTestCurrentGroup();
      },
      tooltip: context.appLocalizations.delayTest,
      isLoading: isDelayTesting,
    );
  }

  void _onSearch(String value) {
    ref.read(queryProvider(QueryTag.proxies).notifier).value = value;
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      proxiesStyleSettingProvider.select(
        (state) => state.type == ProxiesType.tab,
      ),
      (prev, next) {
        if (prev != next) {
          setState(() {
            _isTab = next;
          });
        }
      },
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = ref.watch(proxiesStyleSettingProvider);
    final isLoading = ref.watch(loadingProvider(LoadingTag.proxies));
    final isInit = ref.watch(initProvider);
    final isUnlisted =
        !isInit &&
        ref.watch(
          currentGroupsStateProvider.select((state) => state.value.isEmpty),
        );
    final picker = widget.picker;
    final isMobile = ViewScope.isMobileOf(context);
    final isTab = _isTab || isMobile;
    final primaryAction = _buildPrimaryAction(isTab);
    final content = isUnlisted
        ? const SizedBox.shrink()
        : isTab
        ? _tabView
        : ProxiesListView(picker: picker);
    return Scaffold(
      isLoading: isLoading || !isInit,
      resizeToAvoidBottomInset: false,
      backgroundColor: isMobile
          ? context.colorScheme.surfaceContainerLowest
          : null,
      primaryAction: primaryAction,
      searchActions: [?primaryAction],
      iconActions: [
        if (isTab && !picker && !isMobile)
          IconButtonData(
            glyph: AppGlyphs.locate,
            onPressed: () {
              _proxiesTabKey.currentState?.scrollToGroupSelected();
            },
            tooltip: context.appLocalizations.scrollToSelected,
          ),
      ],
      menuItems: picker ? const [] : _buildMenuItems(context, style),
      title: context.appLocalizations.proxies,
      searchState: AppBarSearchState(onSearch: _onSearch),
      body: !picker && isMobile
          ? Builder(builder: (context) => _ConnectArea(child: content))
          : content,
    );
  }
}

class _ConnectArea extends ConsumerWidget {
  const _ConnectArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isStart = ref.watch(isStartProvider);
    final duration = context.motionDuration(kThemeAnimationDuration);
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final barHeight = _StatsBar.height + safeBottom;
    final fabBottom = isStart
        ? barHeight - _ConnectFab.size / 2
        : _ConnectFab.margin + safeBottom;
    return BottomInsetScope(
      inset:
          BottomInsetScope.of(context) +
          (isStart
              ? _StatsBar.height + _ConnectFab.size / 2 + _ConnectFab.margin
              : _ConnectFab.clearance),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: AnimatedSlide(
              offset: isStart ? Offset.zero : const Offset(0, 1),
              duration: duration,
              curve: Curves.easeOutCubic,
              child: isStart ? const _StatsBar() : const SizedBox.shrink(),
            ),
          ),
          AnimatedPositionedDirectional(
            start: 0,
            end: 0,
            bottom: fabBottom,
            duration: duration,
            curve: Curves.easeOutCubic,
            child: const Center(child: _ConnectFab()),
          ),
        ],
      ),
    );
  }
}

class _StatsBar extends ConsumerWidget {
  const _StatsBar();

  static const height = 96.0;
  static const _shadows = [
    BoxShadow(color: Color(0x33000000), offset: Offset(0, -2), blurRadius: 8),
  ];

  Group? _firstGroup(WidgetRef ref) {
    final groups = ref.watch(currentGroupsStateProvider).value;
    return groups.isEmpty ? null : groups.first;
  }

  void _test(WidgetRef ref, Group group) {
    ref
        .read(proxiesActionProvider.notifier)
        .proxyDelayTest(
          Proxy(name: group.name, type: group.type.name),
          group.testUrl,
        );
  }

  String _status(BuildContext context, WidgetRef ref, Group? group) {
    final appLocalizations = context.appLocalizations;
    if (group == null) {
      return appLocalizations.connected;
    }
    final phase = ref.watch(
      delayTestPhaseProvider(proxyName: group.name, testUrl: group.testUrl),
    );
    if (phase != null) {
      return '${appLocalizations.delayTest}...';
    }
    final delay = ref.watch(
      delayProvider(proxyName: group.name, testUrl: group.testUrl),
    );
    if (delay == null) {
      return appLocalizations.connected;
    }
    return delay > 0
        ? '${appLocalizations.connected}: $delay ms'
        : '${appLocalizations.connected}: ${delayFailureText(delay, appLocalizations)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = context.colorScheme;
    final onPrimary = colorScheme.onPrimary;
    final traffic = ref.watch(
      trafficsProvider.select((state) => state.list.safeLast(const Traffic())),
    );
    final group = _firstGroup(ref);
    final speedStyle = AppTextStyle.footnote
        .of(context)
        .copyWith(color: onPrimary);
    return DecoratedBox(
      decoration: const ShapeDecoration(
        shape: AppShape.none,
        shadows: _shadows,
      ),
      child: PressSurface(
        onPressed: group == null ? null : () => _test(ref, group),
        shape: AppShape.none,
        fill: colorScheme.primary,
        foreground: onPrimary,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '▲  ${traffic.up.shortTraffic.show}/s',
                    style: speedStyle,
                  ),
                  Text(
                    '▼  ${traffic.down.shortTraffic.show}/s',
                    style: speedStyle,
                  ),
                  Text(
                    _status(context, ref, group),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.callout
                        .of(context)
                        .copyWith(color: onPrimary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConnectFab extends ConsumerWidget {
  const _ConnectFab();

  static const size = proxiesConnectFabSize;
  static const margin = _connectFabBottomGap;
  static const clearance = size + margin * 2;
  static const _shadows = [
    BoxShadow(color: Color(0x3D000000), offset: Offset(0, 4), blurRadius: 10),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final hasProfile = ref.watch(
      profilesProvider.select((state) => state.isNotEmpty),
    );
    final isStart = ref.watch(isStartProvider);
    final fill = hasProfile
        ? colorScheme.primary
        : colorScheme.surfaceContainerHighest;
    final foreground = hasProfile
        ? colorScheme.onPrimary
        : colorScheme.onSurfaceVariant;
    return Tooltip(
      message: isStart ? appLocalizations.stop : appLocalizations.start,
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          shape: AppShape.circle,
          shadows: _shadows,
        ),
        child: SizedBox.square(
          dimension: size,
          child: PressSurface(
            onPressed: hasProfile
                ? () => ref.read(commonActionProvider.notifier).toggleRunning()
                : null,
            shape: AppShape.circle,
            fill: fill,
            foreground: foreground,
            child: Center(
              child: AnimatedSwitcher(
                duration: context.motionDuration(kThemeAnimationDuration),
                child: _ServiceIcon(
                  key: ValueKey(isStart),
                  running: isStart,
                  color: foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceIcon extends StatelessWidget {
  const _ServiceIcon({super.key, required this.running, required this.color});

  final bool running;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(24),
      painter: _ServiceIconPainter(running: running, color: color),
    );
  }
}

class _ServiceIconPainter extends CustomPainter {
  _ServiceIconPainter({required this.running, required this.color});

  static final _plane = _parse(
    'M17.68,9l-1.59,7L12.7,14.89l5-5.93M10,10.08l-3.57,3L5,12.55l5-2.47'
    'M21.25,2.28L0,12.8l6.83,2.57,9.76-8.21L9.26,15.89l8.29,2.67,3.7-16.27'
    'h0ZM9.45 17.56 L9.46 22 L12.09 18.41 L9.45 17.56 Z',
  );
  static final _strike = _parse('M19.73 22 L21 20.73 L3.27 3 L2 4.27 Z');
  static final _strikeGap = _parse(
    'M4.54 1.73 L3.27 3 L21 20.73 L22.27 19.46 Z',
  );

  final bool running;
  final Color color;

  static Path _parse(String data) {
    final writer = _PathWriter();
    writeSvgPathDataToPath(data, writer);
    return writer.path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.scale(size.shortestSide / 24);
    if (running) {
      canvas.drawPath(_plane, paint);
      return;
    }
    canvas
      ..save()
      ..clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(const Rect.fromLTWH(0, 0, 24, 24)),
          _strikeGap,
        ),
      )
      ..drawPath(_plane, paint)
      ..restore()
      ..drawPath(_strike, paint);
  }

  @override
  bool shouldRepaint(_ServiceIconPainter oldDelegate) =>
      running != oldDelegate.running || color != oldDelegate.color;
}

class _PathWriter implements PathProxy {
  final path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => path.close();
}

PopupMenuItem _optionsMenuItem<T>({
  required Glyph glyph,
  required String label,
  required List<T> options,
  required T value,
  required String Function(T option) textOf,
  required ValueSetter<T> onSelected,
  PopupMenuSection? section,
}) {
  return PopupMenuItem(
    glyph: glyph,
    label: label,
    section: section,
    subItems: [
      for (final option in options)
        PopupMenuItem(
          label: textOf(option),
          checked: option == value,
          onPressed: () => onSelected(option),
        ),
    ],
  );
}
