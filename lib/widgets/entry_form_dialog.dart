import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../models/ledger_entry.dart';

class EntryFormDialog extends StatefulWidget {
  final String initialType;
  final LedgerEntry? existing;
  final bool useBanglaDigits;

  const EntryFormDialog({
    super.key,
    this.initialType = 'expense',
    this.existing,
    required this.useBanglaDigits,
  });

  @override
  State<EntryFormDialog> createState() => _EntryFormDialogState();
}

class _EntryFormDialogState extends State<EntryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _type;
  late String _category;
  late String _paymentMethod;
  late DateTime _entryDate;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;

  List<String> get _categories =>
      _type == 'income' ? kIncomeCategories : kExpenseCategories;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _category = e?.category ?? _categories.first;
    if (!_categories.contains(_category)) {
      _category = _categories.first;
    }
    _paymentMethod = e?.paymentMethod ?? kPaymentMethods.first;
    _entryDate = e?.entryDate ?? DateTime.now();
    _amountCtrl = TextEditingController(
      text: e != null ? e.amount.toStringAsFixed(e.amount % 1 == 0 ? 0 : 2) : '',
    );
    _noteCtrl = TextEditingController(text: e?.note ?? '');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _entryDate,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _entryDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _entryDate.hour,
          _entryDate.minute,
        );
      });
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final parsedAmount = parseLocalizedAmount(_amountCtrl.text)!;
    final now = DateTime.now();
    final result = LedgerEntry(
      id: widget.existing?.id,
      type: _type,
      amount: parsedAmount,
      category: _category,
      paymentMethod: _paymentMethod,
      note: _noteCtrl.text.trim(),
      entryDate: _entryDate,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(isEdit ? 'লেনদেন সম্পাদনা' : 'নতুন লেনদেন যোগ করুন'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'income', icon: Icon(Icons.south_west_rounded), label: Text('জমা')),
                    ButtonSegment(value: 'expense', icon: Icon(Icons.north_east_rounded), label: Text('খরচ')),
                  ],
                  selected: {_type},
                  onSelectionChanged: (sel) {
                    setState(() {
                      _type = sel.first;
                      if (!_categories.contains(_category)) {
                        _category = _categories.first;
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'পরিমাণ (৳)',
                    hintText: 'যেমন: ৫০০ বা 500',
                    prefixIcon: Icon(Icons.currency_exchange_rounded),
                  ),
                  validator: (val) => (val == null || parseLocalizedAmount(val) == null)
                      ? 'সঠিক পরিমাণ লিখুন (০ এর বেশি)'
                      : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  key: ValueKey('cat_$_type'),
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'ক্যাটাগরি',
                    prefixIcon: Icon(Icons.category_rounded),
                  ),
                  items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _category = val);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'পেমেন্ট মাধ্যম',
                    prefixIcon: Icon(Icons.account_balance_wallet_rounded),
                  ),
                  items: kPaymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _paymentMethod = val);
                  },
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(10),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'তারিখ',
                      prefixIcon: Icon(Icons.calendar_today_rounded),
                    ),
                    child: Text(
                      formatShortDate(_entryDate, useBanglaDigits: widget.useBanglaDigits),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'বিবরণ / নোট (ঐচ্ছিক)',
                    hintText: 'যেমন: কাঁচাবাজার, দোকান ভাড়া',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('বাতিল')),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(isEdit ? 'আপডেট' : 'সংরক্ষণ'),
        ),
      ],
    );
  }
}
