import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/expense_tile.dart';
import '../widgets/month_switcher.dart';
import 'add_edit_expense_sheet.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, required this.controller});

  final ExpenseController controller;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(ExpenseModel expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text('Remove "${expense.title}" permanently?'),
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
      await widget.controller.deleteExpense(expense.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final items = ctrl.expenses;
    final availableCategories = ctrl.typeFilter == null
        ? ctrl.categories
        : ctrl.categoriesForType(ctrl.typeFilter!);
    final validCategoryFilterId = availableCategories.any((c) => c.id == ctrl.categoryFilterId)
        ? ctrl.categoryFilterId
        : null;

    return RefreshIndicator(
      onRefresh: ctrl.refreshAll,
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
                        'Transactions',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      MonthSwitcher(
                        selectedMonth: ctrl.selectedMonth,
                        onPrevious: () => ctrl.shiftMonth(-1),
                        onNext: () => ctrl.shiftMonth(1),
                        onResetToToday: () => ctrl.setMonth(DateTime.now()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => ctrl.updateFilters(search: value),
                    decoration: InputDecoration(
                      hintText: 'Search by title, notes, or payment method...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                ctrl.updateFilters(search: '');
                              },
                              icon: const Icon(Icons.clear_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: ctrl.typeFilter == null,
                        onSelected: (_) => ctrl.updateFilters(type: null, categoryId: null),
                      ),
                      ChoiceChip(
                        label: const Text('Expenses'),
                        selected: ctrl.typeFilter == 'expense',
                        onSelected: (_) => ctrl.updateFilters(type: 'expense', categoryId: null),
                      ),
                      ChoiceChip(
                        label: const Text('Income'),
                        selected: ctrl.typeFilter == 'income',
                        onSelected: (_) => ctrl.updateFilters(type: 'income', categoryId: null),
                      ),
                      DropdownButtonHideUnderline(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: AppTheme.panelDecoration(context),
                          child: DropdownButton<int?>(
                            value: validCategoryFilterId,
                            hint: const Text('All categories'),
                            borderRadius: BorderRadius.circular(14),
                            items: [
                              const DropdownMenuItem<int?>(value: null, child: Text('All categories')),
                              ...availableCategories.map(
                                (c) => DropdownMenuItem<int?>(
                                  value: c.id,
                                  child: Text(c.name),
                                ),
                              ),
                            ],
                            onChanged: (value) => ctrl.updateFilters(categoryId: value),
                          ),
                        ),
                      ),
                      DropdownButtonHideUnderline(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: AppTheme.panelDecoration(context),
                          child: DropdownButton<String>(
                            value: ctrl.sortBy,
                            borderRadius: BorderRadius.circular(14),
                            items: const [
                              DropdownMenuItem(value: 'date_desc', child: Text('Newest first')),
                              DropdownMenuItem(value: 'date_asc', child: Text('Oldest first')),
                              DropdownMenuItem(value: 'amount_desc', child: Text('Highest amount')),
                              DropdownMenuItem(value: 'amount_asc', child: Text('Lowest amount')),
                            ],
                            onChanged: (value) {
                              if (value != null) ctrl.updateFilters(sort: value);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    decoration: AppTheme.panelDecoration(context),
                    child: items.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
                            child: Center(
                              child: Column(
                                children: [
                                  const Icon(Icons.receipt_long_rounded, size: 42, color: Colors.grey),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'No matching transactions found.',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                  if (ctrl.searchQuery.isNotEmpty ||
                                      ctrl.typeFilter != null ||
                                      ctrl.categoryFilterId != null) ...[
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        ctrl.clearFilters();
                                      },
                                      child: const Text('Clear filters'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < items.length; i++) ...[
                                ExpenseTile(
                                  expense: items[i],
                                  currencySymbol: ctrl.currencySymbol,
                                  onTap: () => showAddEditExpenseSheet(
                                    context,
                                    controller: ctrl,
                                    existing: items[i],
                                  ),
                                  onDelete: () => _confirmDelete(items[i]),
                                ),
                                if (i < items.length - 1)
                                  const Divider(height: 1, indent: 68, endIndent: 16),
                              ],
                            ],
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
