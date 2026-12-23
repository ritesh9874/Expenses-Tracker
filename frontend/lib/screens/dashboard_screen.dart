import 'package:flutter/material.dart';

import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/category_pie_chart.dart';
import '../widgets/expense_tile.dart';
import '../widgets/month_switcher.dart';
import '../widgets/summary_card.dart';
import '../widgets/trend_bar_chart.dart';
import 'add_edit_expense_sheet.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onSeeAllTransactions,
  });

  final ExpenseController controller;
  final VoidCallback onSeeAllTransactions;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    final symbol = controller.currencySymbol;
    final recent = controller.expenses.take(5).toList();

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
                    runSpacing: 10,
                    spacing: 12,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Overview',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          Text(
                            'Track your spending, income, and monthly savings',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.grey,
                                ),
                          ),
                        ],
                      ),
                      MonthSwitcher(
                        selectedMonth: controller.selectedMonth,
                        onPrevious: () => controller.shiftMonth(-1),
                        onNext: () => controller.shiftMonth(1),
                        onResetToToday: () => controller.setMonth(DateTime.now()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (controller.errorMessage != null)
                    _ErrorBanner(
                      message: controller.errorMessage!,
                      onRetry: controller.refreshAll,
                    )
                  else if (controller.isLoading && summary == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (summary != null) ...[
                    HeroBalanceCard(summary: summary, currencySymbol: symbol),
                    const SizedBox(height: 18),
                    if (summary.transactionCount == 0 && controller.expenses.isEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 18),
                        padding: const EdgeInsets.all(18),
                        decoration: AppTheme.panelDecoration(context),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'No transactions this month yet',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Add a transaction or load sample data to explore charts.',
                                  style: TextStyle(color: Colors.grey, fontSize: 13),
                                ),
                              ],
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                try {
                                  final msg = await controller.loadDemoData();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(content: Text(msg)));
                                  }
                                } catch (err) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(content: Text(err.toString())));
                                  }
                                }
                              },
                              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                              label: const Text('Load Demo Data'),
                            ),
                          ],
                        ),
                      ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final sideBySide = constraints.maxWidth >= 780;
                        final pieCard = CategoryPieChartCard(
                          items: summary.categoryBreakdown,
                          totalExpense: summary.totalExpense,
                          currencySymbol: symbol,
                        );
                        final trendCard = TrendBarChartCard(
                          points: summary.monthlyTrend,
                          currencySymbol: symbol,
                        );
                        if (sideBySide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: pieCard),
                              const SizedBox(width: 16),
                              Expanded(child: trendCard),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            pieCard,
                            const SizedBox(height: 16),
                            trendCard,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppTheme.panelDecoration(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Recent Transactions',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                TextButton(
                                  onPressed: onSeeAllTransactions,
                                  child: const Text('See all'),
                                ),
                              ],
                            ),
                          ),
                          if (recent.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: Text(
                                  'Tap + to record your first expense or income.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ),
                            )
                          else
                            ...recent.map(
                              (tx) => ExpenseTile(
                                expense: tx,
                                currencySymbol: symbol,
                                onTap: () => showAddEditExpenseSheet(
                                  context,
                                  controller: controller,
                                  existing: tx,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.expenseRed.withAlpha(24),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.expenseRed.withAlpha(90)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cloud_off_rounded, color: AppTheme.expenseRed),
              SizedBox(width: 8),
              Text(
                'Backend Unavailable',
                style: TextStyle(
                  color: AppTheme.expenseRed,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(message),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
