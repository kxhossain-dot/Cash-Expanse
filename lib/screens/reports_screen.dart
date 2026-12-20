import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../state/ledger_controller.dart';
import '../widgets/glass_card.dart';

class ReportsScreen extends StatefulWidget {
  final LedgerController controller;

  const ReportsScreen({super.key, required this.controller});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _busy = false;

  Future<void> _runAction(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ত্রুটি ঘটেছে: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final useBn = c.settings.useBanglaDigits;
    final theme = Theme.of(context);

    final monthEntries = c.allEntries.where((e) {
      return e.entryDate.year == _selectedMonth.year &&
          e.entryDate.month == _selectedMonth.month;
    }).toList();

    double income = 0;
    double expense = 0;
    for (final e in monthEntries) {
      if (e.isIncome) {
        income += e.amount;
      } else {
        expense += e.amount;
      }
    }
    final monthLabel = formatMonthYear(_selectedMonth, useBanglaDigits: useBn);
    final expenseCats = c.categoryTotals(type: 'expense', source: monthEntries);
    final incomeCats = c.categoryTotals(type: 'income', source: monthEntries);

    return ListView(
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Text('মাসিক প্রতিবেদন ও PDF', style: theme.textTheme.headlineSmall),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => setState(() {
                    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
                  }),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(monthLabel, style: theme.textTheme.titleMedium),
                IconButton(
                  onPressed: () => setState(() {
                    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
                  }),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Wrap(
            spacing: 20,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('জমা: ${formatCurrency(income, useBanglaDigits: useBn)}',
                      style: theme.textTheme.titleMedium?.copyWith(color: const Color(0xFF0F766E))),
                  Text('খরচ: ${formatCurrency(expense, useBanglaDigits: useBn)}',
                      style: theme.textTheme.titleMedium?.copyWith(color: const Color(0xFFDC2626))),
                  Text('নিট ব্যালেন্স: ${formatCurrency(income - expense, useBanglaDigits: useBn)}',
                      style: theme.textTheme.titleLarge),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _runAction(() async {
                              final uri = await c.exportPdf(
                                entries: monthEntries,
                                title: 'মাসিক হিসাব প্রতিবেদন ($monthLabel)',
                              );
                              if (uri != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('PDF প্রতিবেদন সংরক্ষিত হয়েছে।')),
                                );
                              }
                            }),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                    label: const Text('মাসিক PDF'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _runAction(() async {
                              await c.printPdf(
                                entries: monthEntries,
                                title: 'মাসিক হিসাব প্রতিবেদন ($monthLabel)',
                              );
                            }),
                    icon: const Icon(Icons.print_rounded, size: 17),
                    label: const Text('প্রিন্ট'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _runAction(() async {
                              final uri = await c.exportCsv(monthEntries);
                              if (uri != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('CSV সংরক্ষিত হয়েছে।')),
                                );
                              }
                            }),
                    icon: const Icon(Icons.download_rounded, size: 17),
                    label: const Text('CSV'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('খাতভিত্তিক খরচ ($monthLabel)', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (expenseCats.isEmpty)
                const Text('এই মাসে কোনো খরচ নেই।')
              else
                ...expenseCats.entries.map((kv) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [Text(kv.key), Text(formatCurrency(kv.value, useBanglaDigits: useBn))],
                      ),
                    )),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('খাতভিত্তিক জমা ($monthLabel)', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (incomeCats.isEmpty)
                const Text('এই মাসে কোনো জমা নেই।')
              else
                ...incomeCats.entries.map((kv) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [Text(kv.key), Text(formatCurrency(kv.value, useBanglaDigits: useBn))],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }
}
