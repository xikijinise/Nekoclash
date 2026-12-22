part of 'scaffold.dart';

const _mobileToolbarHeight = 56.0;

class MobileDrawerScope extends InheritedWidget {
  const MobileDrawerScope({
    super.key,
    required this.onOpenDrawer,
    required super.child,
  });

  final VoidCallback? onOpenDrawer;

  static VoidCallback? maybeOpenOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<MobileDrawerScope>()
      ?.onOpenDrawer;

  @override
  bool updateShouldNotify(MobileDrawerScope oldWidget) =>
      onOpenDrawer != oldWidget.onOpenDrawer;
}

class _MobilePinkBar extends StatelessWidget implements PreferredSizeWidget {
  const _MobilePinkBar({
    required this.backgroundColor,
    required this.listenable,
    required this.builder,
    required this.loading,
  });

  final Color backgroundColor;
  final Listenable listenable;
  final WidgetBuilder builder;
  final ValueListenable<bool> loading;

  @override
  Size get preferredSize => const Size.fromHeight(_mobileToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        ColoredBox(
          color: backgroundColor,
          child: ListenableBuilder(
            listenable: listenable,
            builder: (context, _) => builder(context),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: -LoadingBar.extent,
          height: LoadingBar.extent,
          child: ValueListenableBuilder(
            valueListenable: loading,
            builder: (_, value, _) => LoadingBar(active: value),
          ),
        ),
      ],
    );
  }
}

extension _ScaffoldAppBar on ScaffoldState {
  Widget _buildAppBarContent(
    BuildContext barContext, {
    required VoidCallback? backAction,
    required _SheetForm form,
    required bool isCompact,
    required bool useMobilePrimaryBar,
    required bool compactTitle,
    required double titleEndInset,
    required ColorScheme pageColorScheme,
    required ColorScheme solidBarScheme,
    required Color barForeground,
    required SystemUiOverlayStyle barOverlayStyle,
    required Animation<double> uncovered,
  }) {
    final searchState = _appBarState.value;
    final leading = _buildLeading(backAction, pop: form.pop);
    final barSearch = searchState != null && !form.hasDockedSearch;
    final covered = barSearch && _searchCovered.value;
    final hidesBar = covered && _searchFillsBar;
    Widget underSearch(Widget child, Animation<double> opacity) => barSearch
        ? _UnderBarSearch(opacity: opacity, searching: _isSearch, child: child)
        : child;
    Widget? underField(Widget? child, Animation<double> opacity) =>
        child == null || !_searchFillsBar ? child : underSearch(child, opacity);
    final searchLeading = barSearch && _searchFillsBar && leading != null
        ? KeyedSubtree(
            key: _searchLeadingKey,
            child: _SearchSwell(
              motion: _searchMotion,
              width: TonalButtonSize.bar.button,
              liftOf: (frame) => frame.glassLift,
              child: leading,
            ),
          )
        : leading;
    final baseTitleStyle = compactTitle
        ? AppTextStyle.headline.of(barContext)
        : AppTextStyle.pageTitle.of(barContext);
    final appBar = AppBar(
      clipBehavior: Clip.none,
      toolbarHeight: isCompact
          ? sheetToolbarHeight
          : useMobilePrimaryBar
          ? _mobileToolbarHeight
          : null,
      centerTitle: isCompact,
      titleTextStyle: useMobilePrimaryBar
          ? baseTitleStyle.copyWith(color: barForeground)
          : baseTitleStyle,
      systemOverlayStyle: useMobilePrimaryBar ? barOverlayStyle : null,
      leading: hidesBar ? null : underField(searchLeading, _leadingUnderSearch),
      titleSpacing: leading == null ? null : 0,
      title: hidesBar
          ? null
          : underField(
              leading == null || isCompact
                  ? _buildTitle(compact: compactTitle)
                  : Padding(
                      padding: EdgeInsetsDirectional.only(end: titleEndInset),
                      child: _buildTitle(compact: compactTitle),
                    ),
              _titleUnderSearch,
            ),
      actions: [
        if (!covered)
          for (final action in _buildActions(
            searchState != null,
            widget.primaryAction,
            form,
            flatBar: useMobilePrimaryBar,
          ))
            _presentAction(
              FadeTransition(
                opacity: uncovered,
                child: underSearch(
                  action,
                  action.key == _searchButtonKey
                      ? _leadUnderSearch
                      : _actionsUnderSearch,
                ),
              ),
              gap: action is SizedBox || action is ActionEdgeGap,
            ),
      ],
    );
    final wrapped = _buildAppBarWrap(
      appBar,
      barSearch: barSearch,
      pageColorScheme: pageColorScheme,
      toolbarHeight: useMobilePrimaryBar
          ? _mobileToolbarHeight
          : pageToolbarHeight,
      flatBar: useMobilePrimaryBar,
    );
    if (!useMobilePrimaryBar) {
      return wrapped;
    }
    return Theme(
      data: Theme.of(barContext).copyWith(colorScheme: solidBarScheme),
      child: wrapped,
    );
  }
}
