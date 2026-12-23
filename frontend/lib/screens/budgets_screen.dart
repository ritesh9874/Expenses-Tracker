import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/budget.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/month_switcher.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key, required this.controller});

  final ExpenseController controller;

  Future<void> _showBudgetDialog(BuildContext context, {BudgetModel? existing}) async {
    final amountController = TextEditingController(
      text: existing != null ? existing.limitAmount.toStringAsFixed(2) : '',
    );
    int? selectedCategoryId = existing?.categoryId;
    final isEditing = existing != null;
    final expenseCategories = controller.categoriesForType('expense');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(isEditing ? 'Edit Budget' : 'Set Monthly Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isEditing)
                DropdownButtonFormField<int?>(
                  value: selectedCategoryId,
                  decoration: const InputDecoration(labelText: 'Scope'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Overall Monthly Budget'),
                    ),
                    ...expenseCategories.map(
                      (cat) => DropdownMenuItem<int?>(
                        value: cat.id,
                        child: Text(cat.name),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => selectedCategoryId = value),
                )
              else
                Text(
                  existing.categoryName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 14),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: InputDecoration(
                  labelText: 'Monthly Limit',
                  prefixText: '${controller.currencySymbol} ',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final limit = double.tryParse(amountController.text.trim());
                if (limit == null || limit <= 0) return;
                try {
                  await controller.saveBudget(
                    categoryId: isEditing ? existing.categoryId : selectedCategoryId,
                    limitAmount: limit,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } catch (err) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(err.toString())));
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    amountController.dispose();
  }

  Future<void> _confirmDeleteBudget(BuildContext context, BudgetModel budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete budget?'),
        content: Text('Remove the budget for "${budget.categoryName}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.expenseRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteBudget(budget.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgets = controller.budgets;
    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      Text(
                        'Budgets',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      MonthSwitcher(
                        selectedMonth: controller.selectedMonth,
                        onPrevious: () => controller.shiftMonth(-1),
                        onNext: () => controller.shiftMonth(1),
                        onResetToToday: () => controller.setMonth(DateTime.now()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: () => _showBudgetDialog(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Set Budget'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryTeal,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (budgets.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                      decoration: AppTheme.panelDecoration(context),
                      child: const Column(
                        children: [
                          Icon(Icons.savings_outlined, size: 44, color: Colors.grey),
                          SizedBox(height: 10),
                          Text(
                            'No budgets set for this month yet.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Add an overall limit or per-category caps to stay on track.',
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  else
                    ...budgets.map(
                      (budget) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: BudgetProgressCard(
                          budget: budget,
                          currencySymbol: controller.currencySymbol,
                          onEdit: () => _showBudgetDialog(context, existing: budget),
                          onDelete: () => _confirmDeleteBudget(context, budget),
                        ),
                      ),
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
