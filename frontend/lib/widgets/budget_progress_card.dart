import 'package:flutter/material.dart';

import '../models/budget.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icon_helper.dart';

class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({
    super.key,
    required this.budget,
    required this.currencySymbol,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetModel budget;
  final String currencySymbol;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accentColor = IconHelper.parseColor(budget.categoryColor);
    final ratio = budget.limitAmount > 0 ? (budget.spent / budget.limitAmount) : 0.0;
    final barColor = budget.isExceeded
        ? AppTheme.expenseRed
        : ratio >= 0.8
            ? AppTheme.warningAmber
            : accentColor;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.panelDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(32),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(IconHelper.fromKey(budget.categoryIcon), color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.categoryName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      '${AppFormatters.currency(budget.spent, symbol: currencySymbol)} of ${AppFormatters.currency(budget.limitAmount, symbol: currencySymbol)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
                tooltip: 'Edit budget',
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                tooltip: 'Delete budget',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: ratio.clamp(0.0, 1.0),
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${budget.percentUsed.toStringAsFixed(1)}% used',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: barColor,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Text(
                budget.isExceeded
                    ? 'Exceeded by ${AppFormatters.currency(budget.remaining.abs(), symbol: currencySymbol)}'
                    : '${AppFormatters.currency(budget.remaining, symbol: currencySymbol)} remaining',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: budget.isExceeded ? AppTheme.expenseRed : Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
