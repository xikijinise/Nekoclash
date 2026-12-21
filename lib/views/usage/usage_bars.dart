import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/models/usage_period.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

class UsageBars extends StatefulWidget {
  const UsageBars({super.key, required this.range, required this.bars});

  final UsageRange range;
  final List<UsageSum> bars;

  @override
  State<UsageBars> createState() => _UsageBarsState();
}

class _UsageBarsState extends State<UsageBars> {
  int? _selected;

  @override
  void didUpdateWidget(covariant UsageBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.range != widget.range ||
        oldWidget.bars.length != widget.bars.length) {
      _selected = null;
    }
  }

  String _slotLabel(int index) {
    if (widget.range.period == UsagePeriod.day) {
      final h = index.toString().padLeft(2, '0');
      return '$h:00';
    }
    final date = widget.range.dateOfBar(index);
    return '${date.month}/${date.day}';
  }

  void _selectAt(double dx, double width) {
    final count = widget.bars.length;
    if (count == 0 || width <= 0) {
      return;
    }
    final index = (dx / (width / count)).floor().clamp(0, count - 1);
    setState(() {
      _selected = _selected == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    final bars = widget.bars;
    final maxTotal = bars.fold<int>(
      0,
      (best, item) => math.max(best, item.total),
    );
    final selected = _selected != null && _selected! < bars.length
        ? _selected
        : null;
    final selectedSum = selected != null ? bars[selected] : null;
    final tickIndices = _tickIndices(bars.length, widget.range.period);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selected != null && selectedSum != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Text(
                  _slotLabel(selected),
                  style: AppTextStyle.caption1.of(context, emphasized: true),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${appLocalizations.usageProxy} ${selectedSum.proxy.traffic.show} · '
                    '${appLocalizations.usageDirect} ${selectedSum.direct.traffic.show}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppTextStyle.caption1.of(context).toLighter,
                  ),
                ),
              ],
            ),
          ),
        SizedBox(
          height: 120,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) =>
                    _selectAt(details.localPosition.dx, constraints.maxWidth),
                child: CustomPaint(
                  size: Size(constraints.maxWidth, 120),
                  painter: _UsageBarsPainter(
                    bars: bars,
                    maxTotal: maxTotal,
                    selected: selected,
                    proxyColor: colorScheme.primary,
                    directColor: colorScheme.secondary.withValues(alpha: 0.45),
                    emptyColor: colorScheme.onSurface.withValues(alpha: 0.08),
                    dimFactor: 0.35,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final index in tickIndices)
              Text(
                _slotLabel(index),
                style: AppTextStyle.caption2.of(context).toLighter,
              ),
          ],
        ),
      ],
    );
  }
}

List<int> _tickIndices(int count, UsagePeriod period) {
  if (count <= 1) {
    return count == 1 ? const [0] : const [];
  }
  return switch (period) {
    UsagePeriod.day => const [0, 6, 12, 18, 23],
    UsagePeriod.week => [0, count ~/ 2, count - 1],
    UsagePeriod.month => [0, count ~/ 3, (count * 2) ~/ 3, count - 1],
  };
}

class _UsageBarsPainter extends CustomPainter {
  const _UsageBarsPainter({
    required this.bars,
    required this.maxTotal,
    required this.selected,
    required this.proxyColor,
    required this.directColor,
    required this.emptyColor,
    required this.dimFactor,
  });

  final List<UsageSum> bars;
  final int maxTotal;
  final int? selected;
  final Color proxyColor;
  final Color directColor;
  final Color emptyColor;
  final double dimFactor;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }
    final count = bars.length;
    final slotWidth = size.width / count;
    final gap = count > 20 ? 2.0 : 4.0;
    final barWidth = math.max(2.0, slotWidth - gap);
    final radius = Radius.circular(math.min(AppCorner.xs, barWidth / 2));

    for (var i = 0; i < count; i++) {
      final item = bars[i];
      final left = i * slotWidth + (slotWidth - barWidth) / 2;
      final isDimmed = selected != null && selected != i;
      final alphaScale = isDimmed ? dimFactor : 1.0;

      if (maxTotal <= 0 || item.total <= 0) {
        final rect = Rect.fromLTWH(left, size.height - 3, barWidth, 3);
        canvas.drawRSuperellipse(
          RSuperellipse.fromRectAndRadius(rect, radius),
          Paint()..color = emptyColor,
        );
        continue;
      }

      final totalHeight = math.max(4.0, (item.total / maxTotal) * size.height);
      final proxyHeight = item.total > 0
          ? totalHeight * (item.proxy / item.total)
          : 0.0;
      final directHeight = totalHeight - proxyHeight;

      if (directHeight > 0.5) {
        final directRect = Rect.fromLTWH(
          left,
          size.height - totalHeight,
          barWidth,
          totalHeight,
        );
        canvas.drawRSuperellipse(
          RSuperellipse.fromRectAndRadius(directRect, radius),
          Paint()
            ..color = directColor.withValues(alpha: directColor.a * alphaScale),
        );
      }

      if (proxyHeight > 0.5) {
        final proxyRect = Rect.fromLTWH(
          left,
          size.height - proxyHeight,
          barWidth,
          proxyHeight,
        );
        canvas.drawRSuperellipse(
          RSuperellipse.fromRectAndRadius(proxyRect, radius),
          Paint()
            ..color = proxyColor.withValues(alpha: proxyColor.a * alphaScale),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _UsageBarsPainter oldDelegate) =>
      oldDelegate.bars != bars ||
      oldDelegate.maxTotal != maxTotal ||
      oldDelegate.selected != selected ||
      oldDelegate.proxyColor != proxyColor ||
      oldDelegate.directColor != directColor;
}
