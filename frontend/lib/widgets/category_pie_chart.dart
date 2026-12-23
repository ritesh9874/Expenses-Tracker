import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/analytics.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icon_helper.dart';

class CategoryPieChartCard extends StatelessWidget {
  const CategoryPieChartCard({
    super.key,
    required this.items,
    required this.totalExpense,
    required this.currencySymbol,
  });

  final List<CategoryBreakdownItem> items;
  final double totalExpense;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.panelDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Spending by Category',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty || totalExpense <= 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No expenses recorded for this month.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 420;
                final donut = SizedBox(
                  width: 156,
                  height: 156,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(156, 156),
                        painter: _DonutChartPainter(
                          items: items,
                          trackColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Total',
                            style: textTheme.labelSmall?.copyWith(color: Colors.grey),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppFormatters.compactCurrency(totalExpense, symbol: currencySymbol),
                            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                );

                final legend = Column(
                  children: items.take(6).map((item) {
                    final color = IconHelper.parseColor(item.color);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                            ),
                          ),
                          Text(
                            '${item.percentage.toStringAsFixed(0)}%',
                            style: textTheme.bodySmall?.copyWith(color: Colors.grey),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppFormatters.currency(item.amount, symbol: currencySymbol),
                            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );

                if (isWide) {
                  return Row(
                    children: [
                      donut,
                      const SizedBox(width: 24),
                      Expanded(child: legend),
                    ],
                  );
                }
                return Column(
                  children: [
                    Center(child: donut),
                    const SizedBox(height: 16),
                    legend,
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  _DonutChartPainter({required this.items, required this.trackColor});

  final List<CategoryBreakdownItem> items;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 12;
    const strokeWidth = 22.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final total = items.fold<double>(0, (sum, e) => sum + e.amount);
    if (total <= 0) return;

    var startAngle = -math.pi / 2;
    const gap = 0.03;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (final item in items) {
      final fraction = item.amount / total;
      final sweep = math.max(0.0, (fraction * 2 * math.pi) - (items.length > 1 ? gap : 0));
      final paint = Paint()
        ..color = IconHelper.parseColor(item.color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += fraction * 2 * math.pi;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.items != items || oldDelegate.trackColor != trackColor;
}
