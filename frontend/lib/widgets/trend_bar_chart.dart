import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/analytics.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class TrendBarChartCard extends StatelessWidget {
  const TrendBarChartCard({
    super.key,
    required this.points,
    required this.currencySymbol,
  });

  final List<MonthlyTrendItem> points;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final maxVal = points.fold<double>(
      0,
      (curr, e) => math.max(curr, math.max(e.income, e.expense)),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.panelDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Monthly Trend',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Row(
                children: [
                  _LegendDot(color: AppTheme.incomeGreen, label: 'Income'),
                  SizedBox(width: 12),
                  _LegendDot(color: AppTheme.expenseRed, label: 'Expense'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (points.isEmpty || maxVal <= 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'Add income or expenses to see your 6-month trend.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            Column(
              children: [
                SizedBox(
                  height: 150,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: points.map((item) {
                      final incomeRatio = (item.income / maxVal).clamp(0.0, 1.0);
                      final expenseRatio = (item.expense / maxVal).clamp(0.0, 1.0);
                      return Expanded(
                        child: Tooltip(
                          message:
                              '${item.label}\nIncome: ${AppFormatters.currency(item.income, symbol: currencySymbol)}\nExpense: ${AppFormatters.currency(item.expense, symbol: currencySymbol)}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      _Bar(
                                        heightFactor: incomeRatio,
                                        color: AppTheme.incomeGreen,
                                      ),
                                      const SizedBox(width: 4),
                                      _Bar(
                                        heightFactor: expenseRatio,
                                        color: AppTheme.expenseRed,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.label,
                                style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.heightFactor, required this.color});

  final double heightFactor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final visibleFactor = heightFactor <= 0 ? 0.02 : math.max(0.05, heightFactor);
    return FractionallySizedBox(
      heightFactor: visibleFactor,
      child: Container(
        width: 11,
        decoration: BoxDecoration(
          color: heightFactor <= 0 ? color.withAlpha(45) : color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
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
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
