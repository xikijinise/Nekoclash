import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/models/usage_period.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'usage_bars.dart';

class UsageDetailView extends ConsumerWidget {
  const UsageDetailView({super.key, required this.item, required this.range});

  final UsageItem item;
  final UsageRange range;

  String _dimensionTitle(BuildContext context, UsageDimension dimension) {
    final l = context.appLocalizations;
    return switch (dimension) {
      UsageDimension.app => l.usageApps,
      UsageDimension.domain => l.usageDomains,
      UsageDimension.host => l.host,
      UsageDimension.node => l.usageNodes,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final label = item.dimension == UsageDimension.app
        ? ref.watch(usageAppLabelProvider(item.name))
        : null;
    final title = usageShownName(
      appLocalizations,
      item.dimension,
      item.name,
      label: label,
    );
    final detailAsync = ref.watch(usageDetailProvider(item, range));

    return CommonScaffold(
      title: title,
      body: Builder(
        builder: (context) => detailAsync.when(
          loading: () => const Center(child: CommonCircleLoading.page()),
          error: (_, _) => Center(
            child: Text(
              appLocalizations.noData,
              style: AppTextStyle.body.of(context).toLighter,
            ),
          ),
          data: (detail) {
            final sum = detail.sum;
            return ListView(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: context.contentTopPadding,
                bottom: 24 + BottomInsetScope.of(context),
              ),
              children: [
                CommonCard(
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
                              style: AppTextStyle.title2.of(
                                context,
                                emphasized: true,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: ShapeDecoration(
                                color: colorScheme.primary.withValues(
                                  alpha: 0.12,
                                ),
                                shape: AppShape.full,
                              ),
                              child: Text(
                                '${detail.share}%',
                                style: AppTextStyle.caption1
                                    .of(context, emphasized: true)
                                    .copyWith(color: colorScheme.primary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${appLocalizations.upload} ${sum.up.traffic.show} · '
                          '${appLocalizations.download} ${sum.down.traffic.show}',
                          style: AppTextStyle.footnote.of(context).toLighter,
                        ),
                        const SizedBox(height: 16),
                        UsageBars(range: range, bars: detail.bars),
                      ],
                    ),
                  ),
                ),
                for (final (dimension, rows) in detail.parts)
                  if (rows.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Text(
                        _dimensionTitle(context, dimension),
                        style: AppTextStyle.subheadline.of(
                          context,
                          emphasized: true,
                        ),
                      ),
                    ),
                    CommonCard(
                      radius: AppCorner.xl,
                      child: Column(
                        children: [
                          for (final (index, row) in rows.indexed) ...[
                            if (index > 0)
                              const Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                              ),
                            _DetailRankRow(
                              dimension: dimension,
                              row: row,
                              maxTotal: rows.first.up + rows.first.down,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DetailRankRow extends ConsumerWidget {
  const _DetailRankRow({
    required this.dimension,
    required this.row,
    required this.maxTotal,
  });

  final UsageDimension dimension;
  final UsageRank row;
  final int maxTotal;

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
    return Padding(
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
                backgroundColor: colorScheme.onSurface.withValues(alpha: 0.08),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
