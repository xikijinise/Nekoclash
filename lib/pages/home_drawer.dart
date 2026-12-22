part of 'home.dart';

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
    final primary = _pick(_drawerPrimaryOrder);
    final diagnostics = _pick(_drawerDiagnosticOrder);
    final footer = _pick(_drawerFooterOrder);
    const divider = Divider(height: 17);
    return Surface(
      color: SurfaceLevel.card.colorOf(colorScheme),
      shape: AppShape.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                  for (final item in primary)
                    _DrawerRow(
                      glyph: item.glyph,
                      label: item.label.label,
                      selected: item.label == activeLabel,
                      onTap: () => onSelectPage(item.label),
                    ),
                  if (diagnostics.isNotEmpty) ...[
                    divider,
                    for (final item in diagnostics)
                      _DrawerRow(
                        glyph: item.glyph,
                        label: item.label.label,
                        selected: item.label == activeLabel,
                        onTap: () => onSelectPage(item.label),
                      ),
                  ],
                  divider,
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

  static const _height = 56.0;

  final Glyph glyph;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final foreground = selected ? colorScheme.primary : colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Semantics(
        selected: selected,
        button: true,
        child: PressSurface(
          onPressed: onTap,
          shape: AppShape.sm,
          fill: selected
              ? colorScheme.primary.withValues(alpha: 0.12)
              : const Color(0x00000000),
          foreground: foreground,
          textStyle: AppTextStyle.callout
              .of(context)
              .copyWith(color: foreground),
          child: SizedBox(
            height: _height,
            child: Row(
              children: [
                const SizedBox(width: 16),
                GlyphIcon(glyph, color: foreground, fill: selected ? 1 : 0),
                const SizedBox(width: 32),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
