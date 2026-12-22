import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/manager/app_manager.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasViewSize = ref.watch(
      viewSizeProvider.select((size) => !size.isEmpty),
    );
    if (!hasViewSize) {
      return const SizedBox.shrink();
    }
    return HomeBackScopeContainer(
      child: AppSidebarContainer(
        child: _HomeShell(
          child: Consumer(
            builder: (_, ref, _) {
              final navigationItems = ref
                  .watch(currentNavigationItemsStateProvider)
                  .value;
              final isMobile = ref.watch(isMobileViewProvider);
              return _HomePageView(
                navigationItems: navigationItems,
                pageBuilder: (_, index) {
                  final navigationItem = navigationItems[index];
                  return _NavigationPage(
                    key: ValueKey(navigationItem.label),
                    item: navigationItem,
                    isMobile: isMobile,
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

class _HomeShell extends ConsumerWidget {
  const _HomeShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = ref.watch(
      navigationStateProvider.select(
        (state) => state.viewMode == ViewMode.mobile,
      ),
    );
    final isProxiesPage = ref.watch(
      shownPageLabelProvider.select((label) => label == PageLabel.proxies),
    );
    return Scaffold(
      backgroundColor: SurfaceLevel.page.colorOf(context.colorScheme),
      // Each page's own scaffold makes room for the keyboard.
      resizeToAvoidBottomInset: false,
      drawer: isMobile ? const _HomeDrawer() : null,
      body: Builder(
        builder: (context) {
          final openDrawer = Scaffold.of(context).openDrawer;
          final body = FocusTraversalGroup(
            policy: PageTraversalPolicy(),
            child: _BodyPadding(isMobile: isMobile, child: child),
          );
          return DrawerScope(
            open: isMobile ? openDrawer : null,
            child: isMobile
                ? _MobileDrawerGestureHost(
                    isProxiesPage: isProxiesPage,
                    openDrawer: openDrawer,
                    child: body,
                  )
                : body,
          );
        },
      ),
    );
  }
}

class _MobileDrawerGestureHost extends StatefulWidget {
  const _MobileDrawerGestureHost({
    required this.isProxiesPage,
    required this.openDrawer,
    required this.child,
  });

  final bool isProxiesPage;
  final VoidCallback openDrawer;
  final Widget child;

  @override
  State<_MobileDrawerGestureHost> createState() =>
      _MobileDrawerGestureHostState();
}

class _MobileDrawerGestureHostState extends State<_MobileDrawerGestureHost> {
  static const _overscrollThreshold = 36.0;
  static const _swipeDistanceThreshold = 48.0;
  static const _swipeVelocityThreshold = 400.0;

  double _overscroll = 0;
  double _dragDistance = 0;
  bool _opened = false;

  bool _handleScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.horizontal) {
      return false;
    }
    if (notification is ScrollStartNotification ||
        notification is ScrollEndNotification) {
      _overscroll = 0;
      _opened = false;
      return false;
    }
    if (notification is OverscrollNotification &&
        notification.overscroll < 0 &&
        notification.metrics.pixels <= notification.metrics.minScrollExtent) {
      _overscroll += -notification.overscroll;
      if (!_opened && _overscroll >= _overscrollThreshold) {
        _opened = true;
        widget.openDrawer();
      }
    } else if (notification is ScrollUpdateNotification &&
        notification.metrics.pixels > notification.metrics.minScrollExtent) {
      _overscroll = 0;
    }
    return false;
  }

  void _handleDragStart(DragStartDetails details) {
    _dragDistance = 0;
    _opened = false;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    final dx = details.primaryDelta ?? 0;
    if (dx > 0) {
      _dragDistance += dx;
      if (!_opened && _dragDistance >= _swipeDistanceThreshold) {
        _opened = true;
        widget.openDrawer();
      }
    } else if (dx < 0) {
      _dragDistance = 0;
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (!_opened && velocity >= _swipeVelocityThreshold) {
      _opened = true;
      widget.openDrawer();
    }
    _dragDistance = 0;
  }

  @override
  Widget build(BuildContext context) {
    final child = NotificationListener<ScrollNotification>(
      onNotification: _handleScroll,
      child: widget.child,
    );
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: widget.isProxiesPage ? null : _handleDragStart,
      onHorizontalDragUpdate: widget.isProxiesPage ? null : _handleDragUpdate,
      onHorizontalDragEnd: widget.isProxiesPage ? null : _handleDragEnd,
      child: child,
    );
  }
}

class _HomeDrawer extends ConsumerWidget {
  const _HomeDrawer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(navigationStateProvider);
    final moreItems = ref.watch(moreToolsSelectorStateProvider).navigationItems;
    final colorScheme = context.colorScheme;
    void toPage(PageLabel label) {
      Scaffold.of(context).closeDrawer();
      ref.read(currentPageLabelProvider.notifier).toPage(label);
    }

    void open(Widget page) {
      Scaffold.of(context).closeDrawer();
      BaseNavigator.push(context, page);
    }

    final pages = [
      for (final (index, item) in state.navigationItems.indexed)
        (index: index, item: item),
    ];
    Widget pageItem(({int index, NavigationItem item}) page) => _DrawerItem(
      glyph: page.item.glyph,
      label: page.item.label.label,
      selected: page.index == state.currentIndex,
      onTap: () => toPage(page.item.label),
    );
    const divider = Divider(height: 17);
    return Drawer(
      backgroundColor: SurfaceLevel.card.colorOf(colorScheme),
      shape: AppShape.none,
      child: Column(
        children: [
          // The status bar keeps the bar's fill over the drawer, as NekoBox's
          // DrawerLayout leaves it.
          ColoredBox(
            color: colorScheme.primary,
            child: SizedBox(
              height: MediaQuery.paddingOf(context).top,
              width: double.infinity,
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final page in pages)
                    if (page.item.label != PageLabel.tools) pageItem(page),
                  if (moreItems.isNotEmpty) ...[
                    divider,
                    for (final item in moreItems)
                      _DrawerItem(
                        glyph: item.glyph,
                        label: item.label.label,
                        selected: false,
                        onTap: () => open(item.builder(context)),
                      ),
                  ],
                  divider,
                  for (final page in pages)
                    if (page.item.label == PageLabel.tools) pageItem(page),
                  _DrawerItem(
                    glyph: AppGlyphs.info,
                    label: context.appLocalizations.about,
                    selected: false,
                    onTap: () => open(const AboutView()),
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

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.glyph,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const _height = 56.0;

  final Glyph glyph;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final color = selected ? colorScheme.primary : colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected
              ? colorScheme.primary.withValues(alpha: 0.12)
              : Colors.transparent,
          shape: AppShape.sm,
          child: InkWell(
            customBorder: AppShape.sm,
            onTap: onTap,
            child: SizedBox(
              height: _height,
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  GlyphIcon(glyph, color: color, fill: selected ? 1 : 0),
                  const SizedBox(width: 32),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.callout
                          .of(context)
                          .copyWith(color: color),
                    ),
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

class _BodyPadding extends StatelessWidget {
  const _BodyPadding({required this.isMobile, required this.child});

  final bool isMobile;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      removeTop: false,
      removeBottom: false,
      removeLeft: isMobile,
      removeRight: isMobile,
      context: context,
      child: child,
    );
  }
}

class _NavigationPage extends StatelessWidget {
  const _NavigationPage({
    super.key,
    required this.item,
    required this.isMobile,
    required this.view,
  });

  final NavigationItem item;
  final bool isMobile;
  final Widget view;

  @override
  Widget build(BuildContext context) {
    final scopedView = PageFocusScope(child: view);
    final keptView = KeepScope(
      key: ValueKey(item.label),
      child: isMobile
          ? scopedView
          : Navigator(
              key: ValueKey('${item.label.name}_navigator'),
              pages: [MaterialPage(child: scopedView)],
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
    await _pageController.animateToPage(
      index,
      duration: fade ? fadeTabDuration : kTabScrollDuration,
      curve: fade ? fadeTabCurve : Curves.easeOut,
    );
    if (mounted && slide == _slide && _order != null) {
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = ref.watch(
      currentNavigationItemsStateProvider.select((state) => state.value.length),
    );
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
          position: index,
          enabled: fade,
          child: page,
        );
      },
    );
  }
}

/// Cancels the page view's slide so a tab switch cross-fades in place, and
/// wraps every page even when off so switching the setting keeps their state.
class _FadeTabPage extends StatelessWidget {
  const _FadeTabPage({
    super.key,
    required this.controller,
    required this.position,
    required this.enabled,
    required this.child,
  });

  final PageController controller;
  final int position;
  final bool enabled;
  final Widget child;

  double get _delta {
    if (!controller.hasClients || !controller.position.hasContentDimensions) {
      return 0;
    }
    final page = controller.page ?? position.toDouble();
    return (position - page).clamp(-1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, child) {
        final offset = _delta;
        final delta = enabled ? offset : 0.0;
        return FractionalTranslation(
          translation: Offset(-delta, 0),
          child: Opacity(opacity: 1 - delta.abs(), child: child),
        );
      },
      child: child,
    );
  }
}

class HomeBackScopeContainer extends ConsumerWidget {
  final Widget child;

  const HomeBackScopeContainer({super.key, required this.child});

  @override
  Widget build(BuildContext context, ref) {
    return CommonPopScope(
      onPop: (context) async {
        final pageLabel = ref.read(shownPageLabelProvider);
        final realContext =
            GlobalObjectKey(pageLabel).currentContext ?? context;
        final canPop = Navigator.canPop(realContext);
        if (canPop) {
          Navigator.of(realContext).pop();
        } else if (system.isTV && pageLabel != PageLabel.dashboard) {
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
