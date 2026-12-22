import 'dart:async';
import 'dart:math';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';
import 'common.dart';
import 'group_tabs.dart';

class ProxiesTabView extends ConsumerStatefulWidget {
  const ProxiesTabView({super.key, this.picker = false});

  final bool picker;

  static Map<String, PageStorageKey> pageListStoreMap = {};

  @override
  ConsumerState<ProxiesTabView> createState() => ProxiesTabViewState();
}

class ProxiesTabViewState extends ConsumerState<ProxiesTabView>
    with TickerProviderStateMixin {
  TabController? _tabController;
  final Map<String, ScrollController> _scrollControllers = {};
  int _columns = 1;

  @override
  void initState() {
    super.initState();
    ref.listenManual(proxiesTabControllerStateProvider, (prev, next) {
      if (prev == next) {
        return;
      }
      if (!stringListEquality.equals(prev?.groupNames, next.groupNames)) {
        final groupNames = next.groupNames;
        final currentGroupName = next.currentGroupName;
        final index = groupNames.indexWhere((item) => item == currentGroupName);
        _updateTabController(groupNames.length, index);
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _destroyTabController();
    for (final controller in _scrollControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  ScrollController _scrollControllerOf(String groupName) {
    return _scrollControllers.putIfAbsent(
      groupName,
      () => sheetScrollController(context),
    );
  }

  // The page of a dropped group still holds its controller until this frame
  // unmounts it.
  void _pruneScrollControllers(List<Group> groups) {
    final names = {for (final group in groups) group.name};
    final dropped = [
      for (final entry in _scrollControllers.entries)
        if (!names.contains(entry.key)) entry,
    ];
    for (final entry in dropped) {
      _scrollControllers.remove(entry.key);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => entry.value.dispose(),
      );
    }
  }

  void scrollToGroupSelected() {
    final group = currentGroup;
    final controller = _scrollControllers[group?.name];
    if (group == null || controller == null) {
      return;
    }
    final cardType = ref.read(proxiesTabStateProvider).proxyCardType;
    final rowOffset = selectedRowOffset(
      proxies: group.all,
      selectedProxyName: ref.read(selectedProxyNameProvider(group.name)),
      columns: _columns,
      rowExtent: getRowExtent(cardType),
    );
    if (rowOffset == null) {
      return;
    }
    animateScrollTo(controller, rowOffset);
  }

  Future<void> delayTestCurrentGroup() async {
    final group = currentGroup;
    if (group == null) {
      return;
    }
    await ref
        .read(proxiesActionProvider.notifier)
        .delayTestPageGroup(group.name);
  }

  Group? get currentGroup {
    return _getGroup(_tabController?.index);
  }

  Group? _getGroup(int? index) {
    final groups = ref.read(proxiesTabStateProvider).groups;
    if (index == null || index < 0 || index >= groups.length) {
      return null;
    }
    return groups[index];
  }

  void _tabControllerListener([int? index]) {
    final group = _getGroup(index ?? _tabController?.index);
    if (group == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref
          .read(proxiesActionProvider.notifier)
          .updateCurrentGroupName(group.name);
    });
  }

  void _destroyTabController() {
    _tabController?.removeListener(_tabControllerListener);
    _tabController?.dispose();
    _tabController = null;
  }

  // An empty group list keeps the previous controller: the outgoing tab bar
  // still drives it while the empty state animates in.
  void _updateTabController(int length, int index) {
    if (length == 0) {
      return;
    }
    _destroyTabController();
    final realIndex = index == -1 ? 0 : index;
    final controller = TabController(
      length: length,
      initialIndex: realIndex,
      vsync: this,
    );
    _tabController = controller;
    _tabControllerListener(realIndex);
    controller.addListener(_tabControllerListener);
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    ref.watch(themeSettingProvider.select((state) => state.textScale));
    final groups = ref.watch(
      proxiesTabStateProvider.select((state) => state.groups),
    );
    final isMobile = ViewScope.isMobileOf(context);
    final cardType = isMobile
        ? ProxyCardType.compact
        : ref.watch(
            proxiesTabStateProvider.select((state) => state.proxyCardType),
          );
    final proxiesLayout = ref.watch(
      proxiesStyleSettingProvider.select((state) => state.layout),
    );
    final isSearching = ref.watch(
      queryProvider(
        QueryTag.proxies,
      ).select((query) => SearchQuery(query).isNotEmpty),
    );
    _pruneScrollControllers(groups);
    final controller = _tabController;
    return NullStatusSwitcher(
      isEmpty: groups.isEmpty || controller == null,
      isSearching: isSearching,
      nullStatus: NullStatus(
        illustration: NullStatusIllustration.proxies,
        label: appLocalizations.nullTip(appLocalizations.proxies),
      ),
      child: controller == null
          ? const SizedBox.shrink()
          : AppBarClearance(
              child: Column(
                children: [
                  if (isMobile)
                    _MobileGroupTabBar(controller: controller, groups: groups)
                  else
                    Padding(
                      padding: EdgeInsets.only(
                        top: context.contentTopPadding - context.appBarInset,
                        bottom: 16,
                      ),
                      child: GroupTabs(controller: controller, groups: groups),
                    ),
                  Expanded(
                    child: WidthBuilder(
                      builder: (_, width) {
                        final columns = isMobile
                            ? 1
                            : getProxiesColumns(
                                max(width - 32, 0),
                                proxiesLayout,
                              );
                        _columns = columns;
                        return TabBarView(
                          controller: controller,
                          children: [
                            for (final group in groups)
                              ProxyGroupView(
                                key: ValueKey(group.name),
                                controller: _scrollControllerOf(group.name),
                                group: group,
                                columns: columns,
                                cardType: cardType,
                                picker: widget.picker,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _MobileGroupTabBar extends StatefulWidget {
  const _MobileGroupTabBar({required this.controller, required this.groups});

  static const _height = 44.0;
  static const _indicatorHeight = 2.0;
  static const _horizontalPadding = 8.0;
  static const _tabHorizontalPadding = 14.0;

  final TabController controller;
  final List<Group> groups;

  @override
  State<_MobileGroupTabBar> createState() => _MobileGroupTabBarState();
}

class _MobileGroupTabBarState extends State<_MobileGroupTabBar> {
  late final ScrollController _scrollController;
  final _rowKey = GlobalKey();
  late List<GlobalKey> _tabKeys = _makeKeys(widget.groups.length);
  int _lastIndex = 0;

  static List<GlobalKey> _makeKeys(int count) =>
      List.generate(count, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
    _lastIndex = widget.controller.index;
    widget.controller.addListener(_handleIndexChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _reveal(jump: true);
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(_MobileGroupTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleIndexChanged);
      widget.controller.addListener(_handleIndexChanged);
      _lastIndex = widget.controller.index;
    }
    if (oldWidget.groups.length != widget.groups.length) {
      _tabKeys = _makeKeys(widget.groups.length);
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(jump: true));
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleIndexChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleIndexChanged() {
    final index = widget.controller.index;
    if (index == _lastIndex) {
      return;
    }
    _lastIndex = index;
    _reveal();
  }

  ({double left, double width})? _tabSpan(int index) {
    if (index < 0 || index >= _tabKeys.length) {
      return null;
    }
    final rowBox = _rowKey.currentContext?.findRenderObject();
    final tabBox = _tabKeys[index].currentContext?.findRenderObject();
    if (rowBox is! RenderBox || tabBox is! RenderBox || !tabBox.hasSize) {
      return null;
    }
    final offset = tabBox.localToGlobal(Offset.zero, ancestor: rowBox);
    const pad = _MobileGroupTabBar._tabHorizontalPadding;
    return (
      left: offset.dx + pad,
      width: max(0.0, tabBox.size.width - pad * 2),
    );
  }

  void _reveal({bool jump = false}) {
    if (!mounted || !_scrollController.hasClients) {
      return;
    }
    final span = _tabSpan(widget.controller.index);
    if (span == null) {
      return;
    }
    final position = _scrollController.position;
    if (!position.hasContentDimensions) {
      return;
    }
    final center =
        _MobileGroupTabBar._horizontalPadding + span.left + span.width / 2;
    final target = (center - position.viewportDimension / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (jump) {
      position.jumpTo(target);
    } else {
      position.animateTo(
        target,
        duration: commonDuration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final onPrimary = colorScheme.onPrimary;
    final animation = widget.controller.animation!;
    return ColoredBox(
      color: colorScheme.primary,
      child: SizedBox(
        height: _MobileGroupTabBar._height,
        width: double.infinity,
        child: SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: _MobileGroupTabBar._horizontalPadding,
          ),
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final value = animation.value.clamp(
                0.0,
                max(0, widget.groups.length - 1).toDouble(),
              );
              final lower = value.floor();
              final upper = value.ceil();
              final t = value - lower;
              final lowerSpan = _tabSpan(lower);
              final upperSpan = _tabSpan(upper);
              final indicatorLeft = lowerSpan != null && upperSpan != null
                  ? lowerSpan.left + (upperSpan.left - lowerSpan.left) * t
                  : lowerSpan?.left;
              final indicatorWidth = lowerSpan != null && upperSpan != null
                  ? lowerSpan.width + (upperSpan.width - lowerSpan.width) * t
                  : lowerSpan?.width;
              return Stack(
                children: [
                  Row(
                    key: _rowKey,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, group) in widget.groups.indexed)
                        _buildTab(
                          context,
                          index: index,
                          name: group.name,
                          weight: (1 - (value - index).abs()).clamp(0.0, 1.0),
                          onPrimary: onPrimary,
                        ),
                    ],
                  ),
                  if (indicatorLeft != null && indicatorWidth != null)
                    Positioned(
                      left: indicatorLeft,
                      width: indicatorWidth,
                      bottom: 0,
                      height: _MobileGroupTabBar._indicatorHeight,
                      child: ColoredBox(color: onPrimary),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTab(
    BuildContext context, {
    required int index,
    required String name,
    required double weight,
    required Color onPrimary,
  }) {
    final alpha = 0.72 + 0.28 * weight;
    final style = AppTextStyle.subheadline
        .of(context, emphasized: weight >= 0.5)
        .copyWith(color: onPrimary.withValues(alpha: alpha));
    return KeyedSubtree(
      key: _tabKeys[index],
      child: PressSurface(
        onPressed: () => widget.controller.animateTo(index),
        shape: AppShape.none,
        fill: const Color(0x00000000),
        foreground: onPrimary,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _MobileGroupTabBar._tabHorizontalPadding,
          ),
          child: Center(child: EmojiText(name, maxLines: 1, style: style)),
        ),
      ),
    );
  }
}

class ProxyGroupView extends ConsumerWidget {
  final Group group;
  final ScrollController controller;
  final int columns;
  final ProxyCardType cardType;
  final bool picker;

  const ProxyGroupView({
    super.key,
    required this.group,
    required this.controller,
    required this.columns,
    required this.cardType,
    this.picker = false,
  });

  PageStorageKey _getPageStorageKey(WidgetRef ref) {
    final profile = ref.read(currentProfileProvider);
    final key =
        '${profile?.id}_${ScrollPositionCacheKey.proxiesTabList.name}_${group.name}';
    return ProxiesTabView.pageListStoreMap.updateCacheValue(
      key,
      () => PageStorageKey(key),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proxies = group.all;
    final mobile = ViewScope.isMobileOf(context);
    final inset = mobile ? 8.0 : 16.0;
    final busy =
        mobile &&
        ref.watch(
          delayTestingGroupsProvider.select(
            (busy) => busy.contains(group.name),
          ),
        );
    return Scrollbar(
      controller: controller,
      thumbVisibility: true,
      child: ArrivalCacheExtentBuilder(
        builder: (cacheExtent) => RefreshScrollView(
          glyph: AppGlyphs.bolt,
          label: context.appLocalizations.delayTest,
          refreshingLabel: context.appLocalizations.testingDelay,
          refreshing: busy,
          onRefresh: mobile
              ? () {
                  HapticFeedback.selectionClick();
                  return ref
                      .read(proxiesActionProvider.notifier)
                      .delayTestPageGroup(group.name);
                }
              : null,
          semanticChildCount: proxies.length,
          key: _getPageStorageKey(ref),
          controller: controller,
          scrollCacheExtent: cacheExtent,
          padding: mobile
              ? EdgeInsets.only(
                  left: inset,
                  right: inset,
                  top: inset,
                  bottom: 16 + context.bottomInset,
                )
              : context.listInsets.page(bottom: 16 + context.bottomInset),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: proxyGridSpacing,
              crossAxisSpacing: 8,
              mainAxisExtent: getItemHeight(cardType),
            ),
            itemCount: proxies.length,
            addAutomaticKeepAlives: false,
            findChildIndexCallback: proxyIndexFinder(proxies),
            itemBuilder: (_, index) {
              final proxy = proxies[index];
              return MemoBuilder(
                key: ValueKey(proxy.name),
                inputs: [
                  proxy,
                  group.name,
                  group.type,
                  group.testUrl,
                  cardType,
                ],
                builder: (_) => ProxyCard(
                  testUrl: group.testUrl,
                  groupType: group.type,
                  type: cardType,
                  proxy: proxy,
                  groupName: group.name,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
