import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../models/ledger_entry.dart';
import '../state/ledger_controller.dart';
import '../widgets/entry_form_dialog.dart';
import '../widgets/glass_card.dart';

class TransactionsScreen extends StatelessWidget {
  final LedgerController controller;
  final Future<void> Function() onAdd;

  const TransactionsScreen({
    super.key,
    required this.controller,
    required this.onAdd,
  });

  Future<void> _edit(BuildContext context, LedgerEntry entry) async {
    final updated = await showDialog<LedgerEntry>(
      context: context,
      builder: (_) => EntryFormDialog(
        existing: entry,
        useBanglaDigits: controller.settings.useBanglaDigits,
      ),
    );
    if (updated != null) {
      await controller.editEntry(updated);
    }
  }

  Future<void> _confirmDelete(BuildContext context, LedgerEntry entry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লেনদেন মুছে ফেলবেন?'),
        content: Text('“${entry.category}” এন্ট্রিটি স্থায়ীভাবে মুছে যাবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('মুছে ফেলুন'),
          ),
        ],
      ),
    );
    if (ok == true && entry.id != null) {
      await controller.removeEntry(entry.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = controller.filteredEntries;
    final useBn = controller.settings.useBanglaDigits;
    final theme = Theme.of(context);
    final categories = ['all', ...{...kExpenseCategories, ...kIncomeCategories}];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Text('সব লেনদেন', style: theme.textTheme.headlineSmall),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final uri = await controller.exportPdf(entries: items, title: 'লেনদেন তালিকা প্রতিবেদন');
                    if (uri != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('PDF সফলভাবে সংরক্ষিত হয়েছে।')),
                      );
                    }
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                  label: const Text('PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final uri = await controller.exportCsv(items);
                    if (uri != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('CSV সফলভাবে সংরক্ষিত হয়েছে।')),
                      );
                    }
                  },
                  icon: const Icon(Icons.table_view_rounded, size: 16),
                  label: const Text('CSV'),
                ),
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('নতুন'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 210,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'খুঁজুন (ক্যাটাগরি / বিবরণ)',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                  ),
                  onChanged: controller.setSearchQuery,
                ),
              ),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'all', label: Text('সব')),
                  ButtonSegment(value: 'income', label: Text('জমা')),
                  ButtonSegment(value: 'expense', label: Text('খরচ')),
                ],
                selected: {controller.typeFilter},
                onSelectionChanged: (sel) => controller.setTypeFilter(sel.first),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  key: ValueKey('filter_cat_${controller.categoryFilter}'),
                  initialValue: controller.categoryFilter,
                  decoration: const InputDecoration(isDense: true, labelText: 'ক্যাটাগরি'),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c == 'all' ? 'সব ক্যাটাগরি' : c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) controller.setCategoryFilter(v);
                  },
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2015),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDateRange: controller.dateRange,
                  );
                  controller.setDateRange(picked);
                },
                icon: const Icon(Icons.date_range_rounded, size: 16),
                label: Text(
                  controller.dateRange == null
                      ? 'তারিখ'
                      : '${formatShortDate(controller.dateRange!.start, useBanglaDigits: useBn)} - '
                          '${formatShortDate(controller.dateRange!.end, useBanglaDigits: useBn)}',
                ),
              ),
              if (controller.searchQuery.isNotEmpty ||
                  controller.typeFilter != 'all' ||
                  controller.categoryFilter != 'all' ||
                  controller.dateRange != null)
                TextButton(
                  onPressed: controller.clearFilters,
                  child: const Text('রিসেট ফিল্টার'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(6),
            child: items.isEmpty
                ? const Center(child: Text('কোনো লেনদেন পাওয়া যায়নি।'))
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final e = items[index];
                      final color = e.isIncome ? const Color(0xFF0F766E) : const Color(0xFFDC2626);
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor: color.withValues(alpha: 0.12),
                          child: Icon(categoryIcon(e.category), color: color, size: 18),
                        ),
                        title: Text(e.category),
                        subtitle: Text(
                          '${formatShortDate(e.entryDate, useBanglaDigits: useBn)} • '
                          '${e.isIncome ? 'জমা' : 'খরচ'} • ${e.paymentMethod}'
                          '${e.note.isNotEmpty ? ' • ${e.note}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Wrap(
                          spacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${e.isIncome ? '+' : '-'}${formatCurrency(e.amount, useBanglaDigits: useBn)}',
                              style: theme.textTheme.titleSmall?.copyWith(color: color),
                            ),
                            IconButton(
                              tooltip: 'সম্পাদনা',
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () => _edit(context, e),
                            ),
                            IconButton(
                              tooltip: 'মুছে ফেলুন',
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              onPressed: () => _confirmDelete(context, e),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
