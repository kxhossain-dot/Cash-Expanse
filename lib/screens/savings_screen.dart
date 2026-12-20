import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../models/ledger_entry.dart';
import '../state/ledger_controller.dart';
import '../widgets/glass_card.dart';

class SavingsScreen extends StatefulWidget {
  final LedgerController controller;

  const SavingsScreen({super.key, required this.controller});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  Future<void> _showAddGoalDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final created = await showDialog<SavingsGoal>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন সঞ্চয় লক্ষ্য যোগ করুন'),
        content: SizedBox(
          width: 380,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'সঞ্চয়ের নাম / লক্ষ্য', hintText: 'যেমন: জরুরি তহবিল, দোকান পুঁজি'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'নাম লিখুন' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: targetCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'টার্গেট পরিমাণ (৳, ঐচ্ছিক)'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'নোট (ঐচ্ছিক)'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(
                ctx,
                SavingsGoal(
                  title: titleCtrl.text.trim(),
                  targetAmount: parseLocalizedAmountOrZero(targetCtrl.text),
                  note: noteCtrl.text.trim(),
                  createdAt: DateTime.now(),
                ),
              );
            },
            child: const Text('সংরক্ষণ'),
          ),
        ],
      ),
    );

    if (created != null) {
      await widget.controller.addSavingsGoal(created);
    }
  }

  Future<void> _showSavingsTxDialog(SavingsGoal goal, String initialType) async {
    final formKey = GlobalKey<FormState>();
    String type = initialType;
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final created = await showDialog<SavingsTransaction>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(goal.title),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'deposit', label: Text('জমা')),
                      ButtonSegment(value: 'withdraw', label: Text('উত্তোলন')),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setLocal(() => type = s.first),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: amtCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'পরিমাণ (৳)'),
                    validator: (v) => (v == null || parseLocalizedAmount(v) == null) ? 'সঠিক পরিমাণ লিখুন' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(labelText: 'নোট (ঐচ্ছিক)'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate() || goal.id == null) return;
                Navigator.pop(
                  ctx,
                  SavingsTransaction(
                    goalId: goal.id!,
                    type: type,
                    amount: parseLocalizedAmount(amtCtrl.text)!,
                    note: noteCtrl.text.trim(),
                    txDate: DateTime.now(),
                  ),
                );
              },
              child: const Text('সংরক্ষণ'),
            ),
          ],
        ),
      ),
    );

    if (created != null) {
      await widget.controller.addSavingsTransaction(created);
    }
  }

  Future<void> _showGoalHistory(SavingsGoal goal) async {
    if (goal.id == null) return;
    final useBn = widget.controller.settings.useBanglaDigits;
    List<SavingsTransaction> txs = await widget.controller.loadSavingsHistory(goal.id!);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${goal.title} — লেনদেন'),
          content: SizedBox(
            width: 420,
            height: 320,
            child: txs.isEmpty
                ? const Center(child: Text('কোনো সঞ্চয় লেনদেন নেই।'))
                : ListView.separated(
                    itemCount: txs.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final tx = txs[i];
                      final color = tx.isDeposit ? const Color(0xFF0F766E) : const Color(0xFFDC2626);
                      return ListTile(
                        title: Text(tx.isDeposit ? 'জমা' : 'উত্তোলন'),
                        subtitle: Text(
                          '${formatShortDate(tx.txDate, useBanglaDigits: useBn)}'
                          '${tx.note.isNotEmpty ? ' • ${tx.note}' : ''}',
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${tx.isDeposit ? '+' : '-'}${formatCurrency(tx.amount, useBanglaDigits: useBn)}',
                              style: TextStyle(color: color, fontWeight: FontWeight.w600),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              onPressed: () async {
                                if (tx.id == null) return;
                                await widget.controller.removeSavingsTransaction(tx.id!);
                                final updated = await widget.controller.loadSavingsHistory(goal.id!);
                                setLocal(() => txs = updated);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বন্ধ করুন')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final useBn = c.settings.useBanglaDigits;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Text('সঞ্চয় খাতা (Savings)', style: theme.textTheme.headlineSmall),
            FilledButton.icon(
              onPressed: _showAddGoalDialog,
              icon: const Icon(Icons.savings_rounded, size: 18),
              label: const Text('নতুন লক্ষ্য'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.savings_rounded, color: Color(0xFF0F766E)),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('মোট সঞ্চয় জমা', style: theme.textTheme.bodySmall),
                  Text(
                    formatCurrency(c.totalSavings, useBanglaDigits: useBn),
                    style: theme.textTheme.titleLarge?.copyWith(color: const Color(0xFF0F766E)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: c.allSavingsGoals.isEmpty
              ? const GlassCard(child: Center(child: Text('এখনও কোনো সঞ্চয় লক্ষ্য যোগ করা হয়নি।' )))
              : ListView.separated(
                  itemCount: c.allSavingsGoals.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final g = c.allSavingsGoals[idx];
                    final pct = (g.progress * 100).round();
                    return GlassCard(
                      padding: const EdgeInsets.all(12),
                      child: InkWell(
                        onTap: () => _showGoalHistory(g),
                        borderRadius: BorderRadius.circular(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(g.title, style: theme.textTheme.titleMedium),
                                ),
                                Wrap(
                                  spacing: 2,
                                  children: [
                                    IconButton(
                                      tooltip: 'জমা',
                                      icon: const Icon(Icons.add_circle_outline_rounded, size: 19, color: Color(0xFF0F766E)),
                                      onPressed: () => _showSavingsTxDialog(g, 'deposit'),
                                    ),
                                    IconButton(
                                      tooltip: 'উত্তোলন',
                                      icon: const Icon(Icons.remove_circle_outline_rounded, size: 19, color: Color(0xFFD97706)),
                                      onPressed: () => _showSavingsTxDialog(g, 'withdraw'),
                                    ),
                                    IconButton(
                                      tooltip: 'মুছে ফেলুন',
                                      icon: const Icon(Icons.delete_outline_rounded, size: 19),
                                      onPressed: () => g.id != null ? c.removeSavingsGoal(g.id!) : null,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              g.targetAmount > 0
                                  ? '${formatCurrency(g.currentAmount, useBanglaDigits: useBn)} / ${formatCurrency(g.targetAmount, useBanglaDigits: useBn)} (${localizeDigits('$pct', useBanglaDigits: useBn)}%)'
                                  : 'বর্তমান জমা: ${formatCurrency(g.currentAmount, useBanglaDigits: useBn)}',
                              style: theme.textTheme.bodyMedium,
                            ),
                            if (g.targetAmount > 0) ...[
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: g.progress,
                                  minHeight: 7,
                                  backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.14),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
