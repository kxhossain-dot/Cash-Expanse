import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../models/ledger_entry.dart';
import '../state/ledger_controller.dart';
import '../widgets/glass_card.dart';

class LoansScreen extends StatefulWidget {
  final LedgerController controller;

  const LoansScreen({super.key, required this.controller});

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  String _filter = 'all'; // 'all' | 'lent' | 'borrowed' | 'settled'

  Future<void> _showAddLoanDialog(String defaultType) async {
    final formKey = GlobalKey<FormState>();
    String type = defaultType;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime? dueDate;

    final created = await showDialog<LoanEntry>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('নতুন ধার / দেনা যোগ করুন'),
          content: SizedBox(
            width: 390,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'lent', label: Text('পাওনা (দিলাম)')),
                        ButtonSegment(value: 'borrowed', label: Text('দেনা (নিলাম)')),
                      ],
                      selected: {type},
                      onSelectionChanged: (s) => setLocal(() => type = s.first),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'ব্যক্তির নাম', prefixIcon: Icon(Icons.person_rounded)),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'নাম লিখুন' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'মোবাইল (ঐচ্ছিক)', prefixIcon: Icon(Icons.phone_rounded)),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'পরিমাণ (৳)', prefixIcon: Icon(Icons.payments_rounded)),
                      validator: (v) => (v == null || parseLocalizedAmount(v) == null) ? 'সঠিক পরিমাণ লিখুন' : null,
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dueDate ?? DateTime.now().add(const Duration(days: 7)),
                          firstDate: DateTime(2015),
                          lastDate: DateTime.now().add(const Duration(days: 3650)),
                        );
                        if (picked != null) setLocal(() => dueDate = picked);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'পরিশোধের তারিখ (ঐচ্ছিক)',
                          prefixIcon: Icon(Icons.event_rounded),
                        ),
                        child: Text(
                          dueDate == null
                              ? 'তারিখ নির্বাচন করুন'
                              : formatShortDate(dueDate!, useBanglaDigits: widget.controller.settings.useBanglaDigits),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(labelText: 'বিবরণ (ঐচ্ছিক)', prefixIcon: Icon(Icons.notes_rounded)),
                    ),
                  ],
                ),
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
                  LoanEntry(
                    type: type,
                    personName: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    amount: parseLocalizedAmount(amountCtrl.text)!,
                    note: noteCtrl.text.trim(),
                    loanDate: DateTime.now(),
                    dueDate: dueDate,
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
      await widget.controller.addLoan(created);
    }
  }

  Future<void> _showPaymentDialog(LoanEntry loan) async {
    final amtCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final payment = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${loan.personName} — পরিশোধ'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'বাকি আছে: ${formatCurrency(loan.remaining, useBanglaDigits: widget.controller.settings.useBanglaDigits)}',
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'জমা / পরিশোধের পরিমাণ (৳)'),
                validator: (v) => (v == null || parseLocalizedAmount(v) == null) ? 'সঠিক পরিমাণ লিখুন' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, parseLocalizedAmount(amtCtrl.text)!);
            },
            child: const Text('জমা করুন'),
          ),
        ],
      ),
    );
    if (payment != null) {
      await widget.controller.recordLoanPayment(loan, payment);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final useBn = c.settings.useBanglaDigits;
    final theme = Theme.of(context);

    final filtered = c.allLoans.where((l) {
      if (_filter == 'lent') return l.isLent && !l.isSettled;
      if (_filter == 'borrowed') return !l.isLent && !l.isSettled;
      if (_filter == 'settled') return l.isSettled;
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Text('ধার দেনা হিসাব', style: theme.textTheme.headlineSmall),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.icon(
                  onPressed: () => _showAddLoanDialog('lent'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                  icon: const Icon(Icons.arrow_upward_rounded, size: 17),
                  label: const Text('পাওনা যোগ'),
                ),
                FilledButton.icon(
                  onPressed: () => _showAddLoanDialog('borrowed'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
                  icon: const Icon(Icons.arrow_downward_rounded, size: 17),
                  label: const Text('দেনা যোগ'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('মোট পাওনা (পাবো)', style: theme.textTheme.bodySmall),
                    Text(
                      formatCurrency(c.totalLentRemaining, useBanglaDigits: useBn),
                      style: theme.textTheme.titleLarge?.copyWith(color: const Color(0xFF0F766E)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('মোট দেনা (দিবো)', style: theme.textTheme.bodySmall),
                    Text(
                      formatCurrency(c.totalBorrowedRemaining, useBanglaDigits: useBn),
                      style: theme.textTheme.titleLarge?.copyWith(color: const Color(0xFFDC2626)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('সব')),
              ButtonSegment(value: 'lent', label: Text('পাওনা')),
              ButtonSegment(value: 'borrowed', label: Text('দেনা')),
              ButtonSegment(value: 'settled', label: Text('পরিশোধিত')),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(6),
            child: filtered.isEmpty
                ? const Center(child: Text('কোনো ধার দেনার হিসাব নেই।'))
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, idx) {
                      final l = filtered[idx];
                      final color = l.isSettled
                          ? Colors.grey
                          : (l.isLent ? const Color(0xFF0F766E) : const Color(0xFFDC2626));
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 17,
                          backgroundColor: color.withValues(alpha: 0.14),
                          child: Icon(
                            l.isSettled
                                ? Icons.check_circle_rounded
                                : (l.isLent ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded),
                            color: color,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          '${l.personName} (${l.isLent ? 'পাওনা' : 'দেনা'})',
                          style: l.isSettled
                              ? const TextStyle(decoration: TextDecoration.lineThrough)
                              : null,
                        ),
                        subtitle: Text(
                          [
                            'মোট: ${formatCurrency(l.amount, useBanglaDigits: useBn)}',
                            if (!l.isSettled) 'বাকি: ${formatCurrency(l.remaining, useBanglaDigits: useBn)}',
                            if (l.phone.isNotEmpty) l.phone,
                            if (l.dueDate != null) 'তারিখ: ${formatShortDate(l.dueDate!, useBanglaDigits: useBn)}',
                            if (l.note.isNotEmpty) l.note,
                          ].join(' • '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Wrap(
                          spacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (!l.isSettled)
                              IconButton(
                                tooltip: 'আংশিক বা পূর্ণ পরিশোধ',
                                icon: const Icon(Icons.payments_outlined, size: 19),
                                onPressed: () => _showPaymentDialog(l),
                              ),
                            IconButton(
                              tooltip: l.isSettled ? 'আবার সক্রিয় করুন' : 'পরিশোধিত চিহ্নিত করুন',
                              icon: Icon(
                                l.isSettled ? Icons.undo_rounded : Icons.done_all_rounded,
                                size: 19,
                              ),
                              onPressed: () => c.markLoanSettled(l, !l.isSettled),
                            ),
                            IconButton(
                              tooltip: 'মুছে ফেলুন',
                              icon: const Icon(Icons.delete_outline_rounded, size: 19),
                              onPressed: () => l.id != null ? c.removeLoan(l.id!) : null,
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
