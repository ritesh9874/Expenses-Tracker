import 'package:flutter/material.dart';

import '../models/analytics.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class HeroBalanceCard extends StatelessWidget {
  const HeroBalanceCard({
    super.key,
    required this.summary,
    required this.currencySymbol,
  });

  final AnalyticsSummary summary;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final budgetPct = summary.budgetPercentUsed;
    final hasBudget =
        summary.overallBudget != null && summary.overallBudget! > 0 && budgetPct != null;
    final clampedProgress = hasBudget ? (budgetPct / 100.0).clamp(0.0, 1.0) : 0.0;
    final isOver = hasBudget && summary.totalExpense > summary.overallBudget!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F766E),
            Color(0xFF115E59),
            Color(0xFF0F172A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withAlpha(64),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Net Balance',
                style: TextStyle(
                  color: Color(0xFFCCFBF1),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(32),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${summary.transactionCount} transactions',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppFormatters.currency(summary.netBalance, symbol: currencySymbol, showSign: summary.netBalance > 0),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MiniStatTile(
                  icon: Icons.south_west_rounded,
                  iconColor: const Color(0xFF6EE7B7),
                  label: 'Income',
                  value: AppFormatters.currency(summary.totalIncome, symbol: currencySymbol),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStatTile(
                  icon: Icons.north_east_rounded,
                  iconColor: const Color(0xFFFCA5A5),
                  label: 'Expenses',
                  value: AppFormatters.currency(summary.totalExpense, symbol: currencySymbol),
                ),
              ),
            ],
          ),
          if (hasBudget) ...[
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Monthly Budget (${budgetPct.toStringAsFixed(0)}%)',
                  style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 12),
                ),
                Text(
                  isOver
                      ? 'Over by ${AppFormatters.currency((summary.budgetRemaining ?? 0).abs(), symbol: currencySymbol)}'
                      : '${AppFormatters.currency(summary.budgetRemaining ?? 0, symbol: currencySymbol)} left',
                  style: TextStyle(
                    color: isOver ? const Color(0xFFFCA5A5) : const Color(0xFF6EE7B7),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: clampedProgress,
                backgroundColor: Colors.white.withAlpha(38),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOver
                      ? AppTheme.expenseRed
                      : budgetPct >= 80
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFF34D399),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStatTile extends StatelessWidget {
  const _MiniStatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(24),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(28),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
