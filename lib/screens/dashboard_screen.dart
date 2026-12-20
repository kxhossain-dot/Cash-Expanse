import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../state/ledger_controller.dart';
import '../widgets/glass_card.dart';

class DashboardScreen extends StatelessWidget {
  final LedgerController controller;
  final Future<void> Function(String initialType) onQuickAdd;
  final ValueChanged<int> onOpenPage;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onQuickAdd,
    required this.onOpenPage,
  });

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    final useBn = controller.settings.useBanglaDigits;
    final theme = Theme.of(context);
    final recent = controller.allEntries.take(5).toList();
    final expenseTotals = controller.categoryTotals(type: 'expense');

    return ListView(
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          spacing: 10,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(controller.settings.ledgerName, style: theme.textTheme.headlineMedium),
                Text(
                  controller.settings.ownerName.isNotEmpty
                      ? controller.settings.ownerName
                      : 'দৈনন্দিন জমা, খরচ, ধার ও সঞ্চয়ের হিসাব',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.icon(
                  onPressed: () => onQuickAdd('income'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                  icon: const Icon(Icons.south_west_rounded, size: 16),
                  label: const Text('জমা যোগ'),
                ),
                FilledButton.icon(
                  onPressed: () => onQuickAdd('expense'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
                  icon: const Icon(Icons.north_east_rounded, size: 16),
                  label: const Text('খরচ যোগ'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxis = constraints.maxWidth >= 820 ? 4 : 2;
            const spacing = 10.0;
            final cardWidth = (constraints.maxWidth - spacing * (crossAxis - 1)) / crossAxis;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'মোট জমা',
                    value: formatCurrency(summary.totalIncome, useBanglaDigits: useBn),
                    icon: Icons.south_west_rounded,
                    accent: const Color(0xFF0F766E),
                    onTap: () => onOpenPage(1),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'মোট খরচ',
                    value: formatCurrency(summary.totalExpense, useBanglaDigits: useBn),
                    icon: Icons.north_east_rounded,
                    accent: const Color(0xFFDC2626),
                    onTap: () => onOpenPage(1),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'বর্তমান ব্যালেন্স',
                    value: formatCurrency(summary.balance, useBanglaDigits: useBn),
                    icon: Icons.account_balance_wallet_rounded,
                    accent: summary.balance >= 0 ? const Color(0xFF2563EB) : const Color(0xFFDC2626),
                    onTap: () => onOpenPage(5),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'আজকের খরচ',
                    value: formatCurrency(summary.todayExpense, useBanglaDigits: useBn),
                    icon: Icons.today_rounded,
                    accent: const Color(0xFFD97706),
                    onTap: () => onOpenPage(1),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'ধার পাওনা',
                    value: formatCurrency(controller.totalLentRemaining, useBanglaDigits: useBn),
                    icon: Icons.arrow_upward_rounded,
                    accent: const Color(0xFF0D9488),
                    onTap: () => onOpenPage(2),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'ধার দেনা',
                    value: formatCurrency(controller.totalBorrowedRemaining, useBanglaDigits: useBn),
                    icon: Icons.arrow_downward_rounded,
                    accent: const Color(0xFFB91C1C),
                    onTap: () => onOpenPage(2),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'দোকান বাকি',
                    value: formatCurrency(controller.totalCustomerDue, useBanglaDigits: useBn),
                    icon: Icons.storefront_rounded,
                    accent: const Color(0xFF7C3AED),
                    onTap: () => onOpenPage(3),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'মোট সঞ্চয়',
                    value: formatCurrency(controller.totalSavings, useBanglaDigits: useBn),
                    icon: Icons.savings_rounded,
                    accent: const Color(0xFF059669),
                    onTap: () => onOpenPage(4),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final split = constraints.maxWidth >= 780;
            final recentCard = GlassCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('সাম্প্রতিক লেনদেন', style: theme.textTheme.titleMedium),
                      TextButton(
                        onPressed: () => onOpenPage(1),
                        child: const Text('সব দেখুন'),
                      ),
                    ],
                  ),
                  if (recent.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Center(child: Text('এখনও কোনো লেনদেন যোগ করা হয়নি।')),
                    )
                  else
                    ...recent.map((e) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: (e.isIncome
                                    ? const Color(0xFF0F766E)
                                    : const Color(0xFFDC2626))
                                .withValues(alpha: 0.14),
                            child: Icon(
                              categoryIcon(e.category),
                              size: 17,
                              color: e.isIncome
                                  ? const Color(0xFF0F766E)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                          title: Text(e.category),
                          subtitle: Text(
                            '${formatShortDate(e.entryDate, useBanglaDigits: useBn)} • ${e.paymentMethod}'
                            '${e.note.isNotEmpty ? ' • ${e.note}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text(
                            '${e.isIncome ? '+' : '-'}${formatCurrency(e.amount, useBanglaDigits: useBn)}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: e.isIncome
                                  ? const Color(0xFF0F766E)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                        )),
                ],
              ),
            );

            final categoryCard = GlassCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('খরচের খাতভিত্তিক হিসাব', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (expenseTotals.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Center(child: Text('খরচের তথ্য নেই।')),
                    )
                  else
                    ...expenseTotals.entries.take(5).map((kv) {
                      final ratio = summary.totalExpense > 0
                          ? (kv.value / summary.totalExpense).clamp(0.0, 1.0)
                          : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(child: Text(kv.key, overflow: TextOverflow.ellipsis)),
                                Text(formatCurrency(kv.value, useBanglaDigits: useBn)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 6,
                                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );

            if (split) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: recentCard),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: categoryCard),
                ],
              );
            }
            return Column(
              children: [
                recentCard,
                const SizedBox(height: 12),
                categoryCard,
              ],
            );
          },
        ),
        const SizedBox(height: 54),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: accent, size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    value,
                    style: theme.textTheme.titleMedium?.copyWith(color: accent),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
