import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/models/usage_period.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'usage_bars.dart';
import 'usage_detail.dart';

class UsageView extends ConsumerStatefulWidget {
  const UsageView({super.key});

  @override
  ConsumerState<UsageView> createState() => _UsageViewState();
}

class _UsageViewState extends ConsumerState<UsageView> {
  UsagePeriod _period = UsagePeriod.day;
  int _offset = 0;

  UsageRange get _range => UsageRange(_period, _offset, DateTime.now());

  Future<void> _refresh() async {
    await ref.read(usageRecorderProvider).flush();
    final range = _range;
    ref
      ..invalidate(usageBarsProvider(range))
      ..invalidate(usageRecordedProvider)
      ..invalidate(usageTopProvider(UsageDimension.app, range.from, range.to))
      ..invalidate(
        usageTopProvider(UsageDimension.domain, range.from, range.to),
      )
      ..invalidate(usageTopProvider(UsageDimension.node, range.from, range.to));
  }

  Future<void> _handleClear() async {
    final appLocalizations = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: appLocalizations.usageClear,
      message: TextSpan(text: appLocalizations.usageClearConfirm),
      destructive: true,
      confirmText: appLocalizations.confirm,
    );
    if (confirmed != true) {
      return;
    }
    await ref.read(usageRecorderProvider).clear();
    if (!mounted) {
      return;
    }
    setState(() {
      _offset = 0;
    });
  }

  String _rangeLabel(BuildContext context, UsageRange range) {
    final appLocalizations = context.appLocalizations;
    if (range.period == UsagePeriod.day && range.offset == 0) {
      return appLocalizations.usageToday;
    }
    String fmt(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    if (range.period == UsagePeriod.day) {
      return fmt(range.first);
    }
    return '${fmt(range.first)} ~ ${fmt(range.last)}';
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final recorded = ref.watch(usageRecordedProvider).value ?? false;
    final range = _range;
    final barsAsync = ref.watch(usageBarsProvider(range));

    return CommonScaffold(
      title: appLocalizations.usage,
      iconActions: [
        if (recorded)
          IconButtonData(
            glyph: AppGlyphs.delete,
            onPressed: _handleClear,
            tooltip: appLocalizations.usageClear,
          ),
      ],
      body: Builder(
        builder: (context) => RefreshIndicator(
          color: context.colorScheme.primary,
          edgeOffset: context.contentTopPadding,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: context.contentTopPadding,
              bottom: 24 + BottomInsetScope.of(context),
            ),
            children: [
              _PeriodSelector(
                period: _period,
                onChanged: (next) {
                  if (next == _period) {
                    return;
                  }
                  setState(() {
                    _period = next;
                    _offset = 0;
                  });
                },
              ),
              const SizedBox(height: 12),
              _RangeHeader(
                label: _rangeLabel(context, range),
                canStepForward: _offset < 0,
                onPrevious: () => setState(() => _offset -= 1),
                onNext: () => setState(() => _offset += 1),
              ),
              const SizedBox(height: 12),
              barsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CommonCircleLoading.page()),
                ),
                error: (_, _) => _EmptyCard(label: appLocalizations.usageEmpty),
                data: (bars) {
                  final total = usageSumOf(bars);
                  if (!recorded && total.total == 0) {
                    return _EmptyCard(label: appLocalizations.usageEmpty);
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SummaryCard(range: range, bars: bars, sum: total),
                      const SizedBox(height: 16),
                      _RankingSection(
                        title: appLocalizations.usageApps,
                        dimension: UsageDimension.app,
                        range: range,
                      ),
                      _RankingSection(
                        title: appLocalizations.usageDomains,
                        dimension: UsageDimension.domain,
                        range: range,
                      ),
                      _RankingSection(
                        title: appLocalizations.usageNodes,
                        dimension: UsageDimension.node,
                        range: range,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.period, required this.onChanged});

  final UsagePeriod period;
  final ValueChanged<UsagePeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Material(
      color: SurfaceLevel.card.colorOf(colorScheme),
      shape: AppShape.full,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final item in UsagePeriod.values)
              Expanded(
                child: Material(
                  color: item == period
                      ? colorScheme.primary
                      : Colors.transparent,
                  shape: AppShape.full,
                  child: InkWell(
                    customBorder: AppShape.full,
                    onTap: () => onChanged(item),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        item.label,
                        textAlign: TextAlign.center,
                        style: AppTextStyle.subheadline
                            .of(context, emphasized: item == period)
                            .copyWith(
                              color: item == period
                                  ? colorScheme.onPrimary
                                  : colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RangeHeader extends StatelessWidget {
  const _RangeHeader({
    required this.label,
    required this.canStepForward,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final bool canStepForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return Row(
      children: [
        IconButton(
          tooltip: appLocalizations.back,
          onPressed: onPrevious,
          icon: const GlyphIcon(AppGlyphs.chevronBack),
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyle.subheadline.of(context, emphasized: true),
          ),
        ),
        IconButton(
          tooltip: appLocalizations.usageToday,
          onPressed: canStepForward ? onNext : null,
          icon: const GlyphIcon(AppGlyphs.chevronForward),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.range,
    required this.bars,
    required this.sum,
  });

  final UsageRange range;
  final List<UsageSum> bars;
  final UsageSum sum;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    final proxyRatio = sum.total > 0 ? sum.proxy / sum.total : 0.0;

    return CommonCard(
      radius: AppCorner.xl,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  sum.total.traffic.show,
                  style: AppTextStyle.title2.of(context, emphasized: true),
                ),
                const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GlyphIcon(
                      AppGlyphs.arrowUp,
                      size: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      sum.up.traffic.show,
                      style: AppTextStyle.caption1.of(context).toLighter,
                    ),
                    const SizedBox(width: 10),
                    GlyphIcon(
                      AppGlyphs.arrowDown,
                      size: 14,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      sum.down.traffic.show,
                      style: AppTextStyle.caption1.of(context).toLighter,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRSuperellipse(
              borderRadius: AppRadius.full,
              child: SizedBox(
                height: 6,
                child: Row(
                  children: [
                    if (proxyRatio > 0)
                      Expanded(
                        flex: (proxyRatio * 1000).round().clamp(1, 1000),
                        child: ColoredBox(color: colorScheme.primary),
                      ),
                    if (proxyRatio < 1)
                      Expanded(
                        flex: ((1 - proxyRatio) * 1000).round().clamp(1, 1000),
                        child: ColoredBox(
                          color: colorScheme.secondary.withValues(alpha: 0.45),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _LegendDot(
                  color: colorScheme.primary,
                  label:
                      '${appLocalizations.usageProxy} ${sum.proxy.traffic.show} (${sum.proxyPercent}%)',
                ),
                const Spacer(),
                _LegendDot(
                  color: colorScheme.secondary.withValues(alpha: 0.45),
                  label:
                      '${appLocalizations.usageDirect} ${sum.direct.traffic.show}',
                ),
              ],
            ),
            const SizedBox(height: 16),
            UsageBars(range: range, bars: bars),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: ShapeDecoration(color: color, shape: AppShape.circle),
          child: const SizedBox.square(dimension: 8),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppTextStyle.caption1.of(context).toLighter),
      ],
    );
  }
}

class _RankingSection extends ConsumerWidget {
  const _RankingSection({
    required this.title,
    required this.dimension,
    required this.range,
  });

  final String title;
  final UsageDimension dimension;
  final UsageRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = ref
        .watch(usageTopProvider(dimension, range.from, range.to))
        .value;
    if (top == null || top.rows.isEmpty) {
      return const SizedBox.shrink();
    }
    final maxTotal = top.rows.first.up + top.rows.first.down;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              title,
              style: AppTextStyle.subheadline.of(context, emphasized: true),
            ),
          ),
          CommonCard(
            radius: AppCorner.xl,
            child: Column(
              children: [
                for (final (index, row) in top.rows.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  _RankingRow(
                    dimension: dimension,
                    row: row,
                    maxTotal: maxTotal,
                    onTap: () => BaseNavigator.push(
                      context,
                      UsageDetailView(
                        item: (dimension: dimension, name: row.name),
                        range: range,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RankingRow extends ConsumerWidget {
  const _RankingRow({
    required this.dimension,
    required this.row,
    required this.maxTotal,
    required this.onTap,
  });

  final UsageDimension dimension;
  final UsageRank row;
  final int maxTotal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = context.colorScheme;
    final label = dimension == UsageDimension.app
        ? ref.watch(usageAppLabelProvider(row.name))
        : null;
    final name = usageShownName(
      context.appLocalizations,
      dimension,
      row.name,
      label: label,
    );
    final total = row.up + row.down;
    final fraction = maxTotal > 0 ? (total / maxTotal).clamp(0.0, 1.0) : 0.0;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.body.of(context),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  total.traffic.show,
                  style: AppTextStyle.footnote.of(context, emphasized: true),
                ),
                const SizedBox(width: 4),
                GlyphIcon(
                  AppGlyphs.chevronForward,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRSuperellipse(
              borderRadius: AppRadius.full,
              child: SizedBox(
                height: 4,
                child: LinearProgressIndicator(
                  value: fraction,
                  color: colorScheme.primary,
                  backgroundColor: colorScheme.onSurface.withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      radius: AppCorner.xl,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlyphIcon(
              AppGlyphs.dataUsage,
              size: 40,
              color: context.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTextStyle.body.of(context).toLighter,
            ),
          ],
        ),
      ),
    );
  }
}
