import 'dart:async';
import 'dart:ui' as ui;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/manager/app_manager.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasViewSize = ref.watch(
      viewSizeProvider.select((size) => !size.isEmpty),
    );
    // The window is revealed on this frame; under the Windows sidebar
    // material an unpainted body shows black until the next frame lands.
    if (!hasViewSize) {
      return ColoredBox(color: SurfaceLevel.page.colorOf(context.colorScheme));
    }
    return HomeBackScopeContainer(
      child: AppSidebarContainer(
        child: _HomeShell(
          child: Consumer(
            builder: (_, ref, _) {
              final navigationItems = ref.watch(homePagesProvider).value;
              return _HomePageView(
                navigationItems: navigationItems,
                pageBuilder: (_, index) {
                  final navigationItem = navigationItems[index];
                  return _NavigationPage(
                    key: ValueKey(navigationItem.label),
                    item: navigationItem,
                    view: navigationItem.builder(context),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

bool _usesRootNavigator(WidgetRef ref, PageLabel label) {
  final mobile = ref.watch(isMobileViewProvider);
  return ref.watch(
    stackedDestinationsProvider.select(
      (stacked) => mobile && !stacked.contains(label),
    ),
  );
}

const _drawerWidth = 280.0;
const _drawerEdgeDragWidth = 24.0;
const _drawerHeaderPink = Color(0xFFF06292);
const _drawerHeaderForeground = Color(0xFFFFFFFF);
const _drawerPrimaryOrder = [
  PageLabel.proxies,
  PageLabel.profiles,
  PageLabel.dashboard,
];
const _drawerDiagnosticOrder = [
  PageLabel.requests,
  PageLabel.resources,
  PageLabel.usage,
  PageLabel.logs,
  PageLabel.dns,
];
const _drawerFooterOrder = [PageLabel.tools];

class _HomeShell extends ConsumerStatefulWidget {
  const _HomeShell({required this.child});

  final Widget child;

  @override
  ConsumerState<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<_HomeShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drawerController = AnimationController(
    vsync: this,
    duration: commonDuration,
  );
  bool _drawerOpen = false;

  @override
  void dispose() {
    _drawerController.dispose();
    super.dispose();
  }

  void _openDrawer() {
    if (_drawerOpen && _drawerController.value == 1) {
      return;
    }
    setState(() => _drawerOpen = true);
    if (context.disableAnimations) {
      _drawerController.value = 1;
      return;
    }
    unawaited(_drawerController.animateTo(1, curve: Curves.easeOutCubic));
  }

  void _closeDrawer() {
    if (!_drawerOpen && _drawerController.value == 0) {
      return;
    }
    setState(() => _drawerOpen = false);
    if (context.disableAnimations) {
      _drawerController.value = 0;
      return;
    }
    unawaited(_drawerController.animateTo(0, curve: Curves.easeOutCubic));
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final delta = (details.primaryDelta ?? 0) / _drawerWidth;
    final next = (_drawerController.value + (isRtl ? -delta : delta)).clamp(
      0.0,
      1.0,
    );
    _drawerController.value = next;
    final open = next > 0;
    if (open != _drawerOpen) {
      setState(() => _drawerOpen = open);
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final rawVelocity = details.primaryVelocity ?? 0;
    final velocity = isRtl ? -rawVelocity : rawVelocity;
    if (velocity > 300 ||
        (velocity.abs() <= 300 && _drawerController.value >= 0.4)) {
      _openDrawer();
    } else {
      _closeDrawer();
    }
  }

  void _handleToPage(PageLabel pageLabel) {
    _closeDrawer();
    ref.read(currentPageLabelProvider.notifier).toPage(pageLabel);
  }

  void _handleOpenAbout() {
    _closeDrawer();
    BaseNavigator.push(context, const AboutView());
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ref.watch(isMobileViewProvider);
    final activeLabel = ref.watch(shownPageLabelProvider);
    final availableItems = ref.watch(homePagesProvider).value;
    if (!isMobile && _drawerOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _closeDrawer();
        }
      });
    }
    final content = FocusTraversalGroup(
      policy: PageTraversalPolicy(),
      child: BottomInsetScope(
        inset: 0,
        child: _BodyPadding(
          hasBottomBar: false,
          child: MobileDrawerScope(
            onOpenDrawer: isMobile ? _openDrawer : null,
            child: widget.child,
          ),
        ),
      ),
    );
    if (!isMobile) {
      return Surface(
        color: SurfaceLevel.page.colorOf(context.colorScheme),
        child: content,
      );
    }
    return Surface(
      color: SurfaceLevel.page.colorOf(context.colorScheme),
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            content,
            if (!_drawerOpen)
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: _drawerEdgeDragWidth,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: _handleDragUpdate,
                  onHorizontalDragEnd: _handleDragEnd,
                ),
              ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _drawerController,
                builder: (context, child) {
                  final progress = _drawerController.value;
                  if (progress == 0) {
                    return const SizedBox.shrink();
                  }
                  final isRtl = Directionality.of(context) == TextDirection.rtl;
                  final slideOffset = isRtl
                      ? Offset(1 - progress, 0)
                      : Offset(progress - 1, 0);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          onTap: _closeDrawer,
                          onHorizontalDragUpdate: _handleDragUpdate,
                          onHorizontalDragEnd: _handleDragEnd,
                          child: ColoredBox(
                            color: context.colorScheme.modalScrim.withValues(
                              alpha:
                                  context.colorScheme.modalScrim.a * progress,
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        start: 0,
                        top: 0,
                        bottom: 0,
                        width: _drawerWidth,
                        child: FractionalTranslation(
                          translation: slideOffset,
                          child: GestureDetector(
                            onHorizontalDragUpdate: _handleDragUpdate,
                            onHorizontalDragEnd: _handleDragEnd,
                            child: child,
                          ),
                        ),
                      ),
                    ],
                  );
                },
                child: _MobileDrawerPanel(
                  items: availableItems,
                  activeLabel: activeLabel,
                  onSelectPage: _handleToPage,
                  onOpenAbout: _handleOpenAbout,
                ),
              ),
            ),
            if (_drawerOpen)
              BackLayerScope(
                onBack: _closeDrawer,
                child: const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}

class _MobileDrawerPanel extends StatelessWidget {
  const _MobileDrawerPanel({
    required this.items,
    required this.activeLabel,
    required this.onSelectPage,
    required this.onOpenAbout,
  });

  final List<NavigationItem> items;
  final PageLabel activeLabel;
  final ValueChanged<PageLabel> onSelectPage;
  final VoidCallback onOpenAbout;

  List<NavigationItem> _pick(List<PageLabel> order) {
    final byLabel = {for (final item in items) item.label: item};
    return [for (final label in order) ?byLabel[label]];
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final headerBg = isDark
        ? Color.alphaBlend(
            _drawerHeaderPink.withValues(alpha: 0.22),
            colorScheme.surfaceContainerHigh,
          )
        : _drawerHeaderPink;
    final headerFg = isDark ? colorScheme.onSurface : _drawerHeaderForeground;
    final primary = _pick(_drawerPrimaryOrder);
    final diagnostics = _pick(_drawerDiagnosticOrder);
    final footer = _pick(_drawerFooterOrder);
    final shape = AppShape.of(
      const BorderRadiusDirectional.only(
        topEnd: Radius.circular(AppCorner.xxl),
        bottomEnd: Radius.circular(AppCorner.xxl),
      ).resolve(Directionality.of(context)),
    );
    return Surface(
      color: SurfaceLevel.floatingOf(colorScheme).colorOf(colorScheme),
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: headerBg,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                child: Row(
                  spacing: 12,
                  children: [
                    Surface(
                      color: isDark
                          ? _drawerHeaderPink.withValues(alpha: 0.24)
                          : const Color(0x33FFFFFF),
                      shape: AppShape.md,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: GlyphIcon(
                          AppGlyphs.proxies,
                          color: headerFg,
                          size: 22,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'NekoClash',
                        style: AppTextStyle.title3
                            .of(context)
                            .copyWith(color: headerFg),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                children: [
                  for (final item in primary)
                    _DrawerRow(
                      glyph: item.glyph,
                      label: item.label.label,
                      selected: item.label == activeLabel,
                      onTap: () => onSelectPage(item.label),
                    ),
                  if (diagnostics.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Divider(),
                    ),
                    for (final item in diagnostics)
                      _DrawerRow(
                        glyph: item.glyph,
                        label: item.label.label,
                        selected: item.label == activeLabel,
                        onTap: () => onSelectPage(item.label),
                      ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Divider(),
                  ),
                  for (final item in footer)
                    _DrawerRow(
                      glyph: item.glyph,
                      label: item.label.label,
                      selected: item.label == activeLabel,
                      onTap: () => onSelectPage(item.label),
                    ),
                  _DrawerRow(
                    glyph: AppGlyphs.info,
                    label: context.appLocalizations.about,
                    selected: false,
                    onTap: onOpenAbout,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerRow extends StatelessWidget {
  const _DrawerRow({
    required this.glyph,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Glyph glyph;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final selectedBg = isDark
        ? _drawerHeaderPink.withValues(alpha: 0.22)
        : _drawerHeaderPink.withValues(alpha: 0.14);
    final foreground = selected
        ? (isDark ? const Color(0xFFF48FB1) : const Color(0xFFC2185B))
        : colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: PressSurface(
        onPressed: onTap,
        shape: AppShape.md,
        fill: selected ? selectedBg : const Color(0x00000000),
        foreground: foreground,
        iconSize: 22,
        textStyle: AppTextStyle.body.of(context).copyWith(color: foreground),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          spacing: 14,
          children: [
            AnimatedGlyph(glyph: glyph, filled: selected),
            Expanded(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyPadding extends StatelessWidget {
  const _BodyPadding({required this.hasBottomBar, required this.child});

  final bool hasBottomBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      removeTop: false,
      removeBottom: hasBottomBar,
      removeLeft: hasBottomBar,
      removeRight: hasBottomBar,
      context: context,
      child: child,
    );
  }
}

class _DestinationObserver extends NavigatorObserver {
  _DestinationObserver(this.onChanged);

  final ValueChanged<bool> onChanged;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute.settings is! RootPage) {
      onChanged(true);
      return;
    }
    if (previousTopRoute == null) return;
    void release() {
      if (navigator != null && topRoute.isCurrent) onChanged(false);
    }

    if (previousTopRoute is TransitionRoute) {
      unawaited(previousTopRoute.completed.whenComplete(release));
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => release());
    }
  }
}

class _NavigationPage extends ConsumerStatefulWidget {
  const _NavigationPage({super.key, required this.item, required this.view});

  final NavigationItem item;
  final Widget view;

  @override
  ConsumerState<_NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends ConsumerState<_NavigationPage> {
  late final _observer = _DestinationObserver((stacked) {
    ref
        .read(stackedDestinationsProvider.notifier)
        .setStacked(widget.item.label, stacked);
  });

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    // The global key lives here, not on the view: the same view also opens as
    // a pushed page, which may overlap a pop of itself.
    final scopedView = PageFocusScope(
      child: KeyedSubtree(key: GlobalObjectKey(item.label), child: widget.view),
    );
    final keptView = KeepScope(
      key: ValueKey(item.label),
      child: _usesRootNavigator(ref, item.label)
          ? scopedView
          : Navigator(
              key: ValueKey('${item.label.name}_navigator'),
              observers: [_observer],
              pages: [RootPage(child: scopedView)],
              onDidRemovePage: (_) {},
            ),
    );
    return Consumer(
      builder: (_, ref, child) {
        final isActive = ref.watch(
          shownPageLabelProvider.select((label) => label == item.label),
        );
        // A kept-alive page off screen still ticks its animations, and
        // each tick asks for a frame.
        return PageActivityScope(
          isActive: isActive,
          child: TickerMode(
            enabled: isActive,
            child: ExcludeFocus(
              excluding: !isActive,
              child: KeyboardInsetHold(child: child!),
            ),
          ),
        );
      },
      child: keptView,
    );
  }
}

class _HomePageView extends ConsumerStatefulWidget {
  final IndexedWidgetBuilder pageBuilder;
  final List<NavigationItem> navigationItems;

  const _HomePageView({
    required this.pageBuilder,
    required this.navigationItems,
  });

  @override
  ConsumerState createState() => _HomePageViewState();
}

class _HomePageViewState extends ConsumerState<_HomePageView> {
  late PageController _pageController;
  final _switching = ValueNotifier(false);

  List<int>? _order;
  int _slide = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _pageIndex);
    ref.listenManual(currentPageLabelProvider, (prev, next) {
      if (prev != next) {
        _toPage(next);
      }
    });
  }

  @override
  void didUpdateWidget(covariant _HomePageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(
      _labelsOf(oldWidget.navigationItems),
      _labelsOf(widget.navigationItems),
    )) {
      _order = null;
      _updatePageController();
    }
  }

  static List<PageLabel> _labelsOf(List<NavigationItem> items) => [
    for (final item in items) item.label,
  ];

  int get _pageIndex => _indexOf(ref.read(currentPageLabelProvider));

  int _indexOf(PageLabel pageLabel) {
    final shown = shownPageLabelOf(pageLabel, widget.navigationItems);
    return widget.navigationItems.indexWhere((item) => item.label == shown);
  }

  Future<void> _toPage(
    PageLabel pageLabel, [
    bool ignoreAnimateTo = false,
  ]) async {
    if (!mounted) {
      return;
    }
    final index = _indexOf(pageLabel);
    if (index == -1) {
      return;
    }
    final tabAnimation = ref.read(appSettingProvider).tabAnimation;
    final isMobile = ref.read(isMobileViewProvider);
    final slide = ++_slide;
    final page = _pageController.hasClients
        ? _pageController.page?.round() ?? index
        : index;
    final current = _order?[page] ?? page;
    if (_order != null) {
      setState(() => _order = null);
      _pageController.jumpToPage(current);
    }
    if (!isMobile || ignoreAnimateTo) {
      _switching.value = false;
      _pageController.jumpToPage(index);
      return;
    }
    // As TabBarView does, so no page between is built and painted on the way.
    if ((index - current).abs() > 1) {
      final adjacent = index > current ? index - 1 : index + 1;
      setState(() {
        _order = List.generate(widget.navigationItems.length, (item) => item)
          ..[adjacent] = current
          ..[current] = adjacent;
      });
      _pageController.jumpToPage(adjacent);
    }
    final fade = tabAnimation == TabAnimation.fade;
    _switching.value = true;
    await _pageController.animateToPage(
      index,
      duration: fade ? fadeTabDuration : kTabScrollDuration,
      curve: fade ? fadeTabCurve : Curves.easeOut,
    );
    if (!mounted || slide != _slide) {
      return;
    }
    _switching.value = false;
    if (_order != null) {
      setState(() => _order = null);
    }
  }

  void _updatePageController() {
    final pageLabel = ref.read(currentPageLabelProvider);
    _toPage(pageLabel, true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _switching.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = widget.navigationItems.length;
    final fade = ref.watch(
      appSettingProvider.select(
        (state) => state.tabAnimation == TabAnimation.fade,
      ),
    );
    return PageView.builder(
      controller: _pageController,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      findChildIndexCallback: (key) {
        if (key is! ValueKey<PageLabel>) {
          return null;
        }
        final index = widget.navigationItems.indexWhere(
          (item) => item.label == key.value,
        );
        if (index == -1) {
          return null;
        }
        return _order?.indexOf(index) ?? index;
      },
      itemBuilder: (context, index) {
        final page = widget.pageBuilder(context, _order?[index] ?? index);
        return _FadeTabPage(
          key: page.key,
          controller: _pageController,
          switching: _switching,
          position: index,
          enabled: fade,
          child: page,
        );
      },
    );
  }
}

const _restingDelta = 0.001;

/// Cancels the page view's slide so a tab switch cross-fades in place, and
/// wraps every page even when off so switching the setting keeps their state.
/// A page off its resting place is drawn from a snapshot, as a moving route is.
class _FadeTabPage extends StatefulWidget {
  const _FadeTabPage({
    super.key,
    required this.controller,
    required this.switching,
    required this.position,
    required this.enabled,
    required this.child,
  });

  final PageController controller;

  /// While set, the page at rest also draws from its snapshot.
  final ValueListenable<bool> switching;
  final int position;
  final bool enabled;
  final Widget child;

  @override
  State<_FadeTabPage> createState() => _FadeTabPageState();
}

class FadeSnapshotPainter extends SnapshotPainter {
  double _opacity = 1;
  final _layer = LayerHandle<OpacityLayer>();

  double get opacity => _opacity;

  set opacity(double value) {
    if (_opacity == value) {
      return;
    }
    _opacity = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    _layer.layer = null;
    final alpha = ui.Color.getAlphaFromOpacity(_opacity);
    if (alpha == 0) {
      return;
    }
    final src = Rect.fromLTWH(0, 0, sourceSize.width, sourceSize.height);
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = ui.Color.fromARGB(alpha, 0, 0, 0);
    context.canvas.drawImageRect(image, src, offset & size, paint);
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) {
    final alpha = ui.Color.getAlphaFromOpacity(_opacity);
    if (alpha == 0) {
      _layer.layer = null;
      return;
    }
    if (alpha == 255) {
      _layer.layer = null;
      painter(context, offset);
      return;
    }
    _layer.layer = context.pushOpacity(
      offset,
      alpha,
      painter,
      oldLayer: _layer.layer,
    );
  }

  @override
  bool shouldRepaint(FadeSnapshotPainter oldPainter) =>
      oldPainter._opacity != _opacity;
}

class _FadeTabPageState extends State<_FadeTabPage> {
  final _snapshot = SnapshotController();
  final _painter = FadeSnapshotPainter();

  @override
  void dispose() {
    _painter.dispose();
    _snapshot.dispose();
    super.dispose();
  }

  // Not controller.page: it clamps to the extent of the last layout, which a
  // page inserted before the current one outgrows before the next layout.
  double get _delta {
    final controller = widget.controller;
    if (!controller.hasClients) {
      return 0;
    }
    final metrics = controller.position;
    if (!metrics.hasContentDimensions || metrics.viewportDimension == 0) {
      return 0;
    }
    final page = metrics.pixels / metrics.viewportDimension;
    return (widget.position - page).clamp(-1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.controller, widget.switching]),
      builder: (_, child) {
        final offset = _delta;
        _snapshot.allowSnapshotting =
            widget.switching.value || offset.abs() > _restingDelta;
        final delta = widget.enabled ? offset : 0.0;
        _painter.opacity = 1 - delta.abs();
        return FractionalTranslation(
          translation: Offset(-delta, 0),
          child: child,
        );
      },
      child: SnapshotWidget(
        controller: _snapshot,
        painter: _painter,
        mode: SnapshotMode.permissive,
        autoresize: true,
        child: LiquidGlassHost(
          enabled: LiquidGlassScope.of(context),
          child: widget.child,
        ),
      ),
    );
  }
}

class HomeBackScopeContainer extends ConsumerWidget {
  final Widget child;

  const HomeBackScopeContainer({super.key, required this.child});

  @override
  Widget build(BuildContext context, ref) {
    return PopGuard(
      onPop: (context) async {
        final pageLabel = ref.read(shownPageLabelProvider);
        final page = GlobalObjectKey(pageLabel).currentContext;
        final navigator = page == null ? null : Navigator.maybeOf(page);
        if (navigator != null &&
            navigator != Navigator.of(context) &&
            await navigator.maybePop()) {
          return false;
        }
        if (!context.mounted) return false;
        if (system.isTV && pageLabel != PageLabel.dashboard) {
          ref
              .read(currentPageLabelProvider.notifier)
              .toPage(PageLabel.dashboard);
        } else {
          await ref.read(systemActionProvider.notifier).handleClose();
        }
        return false;
      },
      child: child,
    );
  }
}
