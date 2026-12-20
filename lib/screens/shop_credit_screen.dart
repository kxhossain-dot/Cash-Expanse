import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../models/ledger_entry.dart';
import '../state/ledger_controller.dart';
import '../widgets/glass_card.dart';

class ShopCreditScreen extends StatefulWidget {
  final LedgerController controller;

  const ShopCreditScreen({super.key, required this.controller});

  @override
  State<ShopCreditScreen> createState() => _ShopCreditScreenState();
}

class _ShopCreditScreenState extends State<ShopCreditScreen> {
  String _search = '';

  Future<void> _showAddCustomerDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addrCtrl = TextEditingController();

    final created = await showDialog<CreditCustomer>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন কাস্টমার যোগ করুন'),
        content: SizedBox(
          width: 380,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'কাস্টমারের নাম', prefixIcon: Icon(Icons.person_add_rounded)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'নাম লিখুন' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'মোবাইল নম্বর (ঐচ্ছিক)', prefixIcon: Icon(Icons.phone_rounded)),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: addrCtrl,
                  decoration: const InputDecoration(labelText: 'ঠিকানা / নোট (ঐচ্ছিক)', prefixIcon: Icon(Icons.location_on_outlined)),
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
                CreditCustomer(
                  name: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  address: addrCtrl.text.trim(),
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
      await widget.controller.addCustomer(created);
    }
  }

  Future<void> _showAddCreditTxDialog(CreditCustomer customer, String initialType) async {
    final formKey = GlobalKey<FormState>();
    String type = initialType;
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final created = await showDialog<CreditTransaction>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(customer.name),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'due', label: Text('বাকি বিক্রি')),
                      ButtonSegment(value: 'payment', label: Text('জমা / পরিশোধ')),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setLocal(() => type = s.first),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: amtCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'পরিমাণ (৳)', prefixIcon: Icon(Icons.currency_exchange_rounded)),
                    validator: (v) => (v == null || parseLocalizedAmount(v) == null) ? 'সঠিক পরিমাণ লিখুন' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(labelText: 'পণ্যের বিবরণ / নোট', prefixIcon: Icon(Icons.notes_rounded)),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate() || customer.id == null) return;
                Navigator.pop(
                  ctx,
                  CreditTransaction(
                    customerId: customer.id!,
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
      await widget.controller.addCreditTransaction(created);
    }
  }

  Future<void> _showCustomerHistory(CreditCustomer customer) async {
    if (customer.id == null) return;
    final useBn = widget.controller.settings.useBanglaDigits;
    List<CreditTransaction> txs = await widget.controller.loadCustomerHistory(customer.id!);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${customer.name} — হিসাব বিবরণী'),
          content: SizedBox(
            width: 440,
            height: 360,
            child: txs.isEmpty
                ? const Center(child: Text('কোনো লেনদেন নেই।'))
                : ListView.separated(
                    itemCount: txs.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final tx = txs[i];
                      final color = tx.isDue ? const Color(0xFFDC2626) : const Color(0xFF0F766E);
                      return ListTile(
                        title: Text(tx.isDue ? 'বাকি বিক্রি' : 'জমা / পরিশোধ'),
                        subtitle: Text(
                          '${formatShortDate(tx.txDate, useBanglaDigits: useBn)}'
                          '${tx.note.isNotEmpty ? ' • ${tx.note}' : ''}',
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${tx.isDue ? '+' : '-'}${formatCurrency(tx.amount, useBanglaDigits: useBn)}',
                              style: TextStyle(color: color, fontWeight: FontWeight.w600),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              onPressed: () async {
                                if (tx.id == null) return;
                                await widget.controller.removeCreditTransaction(tx.id!);
                                final updated = await widget.controller.loadCustomerHistory(customer.id!);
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
    final q = _search.trim().toLowerCase();
    final customers = c.allCustomers.where((cust) {
      if (q.isEmpty) return true;
      return '${cust.name} ${cust.phone} ${cust.address}'.toLowerCase().contains(q);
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
            Text('দোকান বাকি (কাস্টমার খাতা)', style: theme.textTheme.headlineSmall),
            FilledButton.icon(
              onPressed: _showAddCustomerDialog,
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: const Text('নতুন কাস্টমার'),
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
                    Text('মোট কাস্টমার বাকি', style: theme.textTheme.bodySmall),
                    Text(
                      formatCurrency(c.totalCustomerDue, useBanglaDigits: useBn),
                      style: theme.textTheme.titleLarge?.copyWith(color: const Color(0xFFDC2626)),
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
                    Text('মোট কাস্টমার সংখ্যা', style: theme.textTheme.bodySmall),
                    Text(
                      localizeDigits('${c.allCustomers.length}', useBanglaDigits: useBn),
                      style: theme.textTheme.titleLarge?.copyWith(color: const Color(0xFF2563EB)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          decoration: const InputDecoration(
            hintText: 'কাস্টমার খুঁজুন (নাম / মোবাইল)',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onChanged: (v) => setState(() => _search = v),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(6),
            child: customers.isEmpty
                ? const Center(child: Text('এখনও কোনো কাস্টমার যোগ করা হয়নি।'))
                : ListView.separated(
                    itemCount: customers.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, idx) {
                      final cust = customers[idx];
                      final hasDue = cust.balance > 0;
                      final balColor = hasDue
                          ? const Color(0xFFDC2626)
                          : (cust.balance < 0 ? const Color(0xFF0F766E) : Colors.grey);
                      return ListTile(
                        onTap: () => _showCustomerHistory(cust),
                        leading: CircleAvatar(
                          radius: 17,
                          backgroundColor: balColor.withValues(alpha: 0.14),
                          child: Icon(Icons.storefront_rounded, color: balColor, size: 18),
                        ),
                        title: Text(cust.name),
                        subtitle: Text(
                          [
                            if (cust.phone.isNotEmpty) cust.phone,
                            if (cust.address.isNotEmpty) cust.address,
                            if (cust.phone.isEmpty && cust.address.isEmpty) 'বিস্তারিত দেখতে ট্যাপ করুন',
                          ].join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Wrap(
                          spacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              hasDue
                                  ? 'বাকি ${formatCurrency(cust.balance, useBanglaDigits: useBn)}'
                                  : (cust.balance < 0
                                      ? 'অগ্রিম ${formatCurrency(cust.balance.abs(), useBanglaDigits: useBn)}'
                                      : 'পরিশোধিত'),
                              style: theme.textTheme.labelLarge?.copyWith(color: balColor),
                            ),
                            IconButton(
                              tooltip: 'বাকি যোগ',
                              icon: const Icon(Icons.add_shopping_cart_rounded, size: 18, color: Color(0xFFDC2626)),
                              onPressed: () => _showAddCreditTxDialog(cust, 'due'),
                            ),
                            IconButton(
                              tooltip: 'জমা / পরিশোধ',
                              icon: const Icon(Icons.payments_outlined, size: 18, color: Color(0xFF0F766E)),
                              onPressed: () => _showAddCreditTxDialog(cust, 'payment'),
                            ),
                            IconButton(
                              tooltip: 'মুছে ফেলুন',
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              onPressed: () => cust.id != null ? c.removeCustomer(cust.id!) : null,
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
