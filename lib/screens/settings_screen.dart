import 'dart:io';
import 'package:flutter/material.dart';
import '../state/ledger_controller.dart';
import '../widgets/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  final LedgerController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _ownerCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.controller.settings.ledgerName);
    _ownerCtrl = TextEditingController(text: widget.controller.settings.ownerName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ownerCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final name = _nameCtrl.text.trim();
    await widget.controller.updateSettings(
      widget.controller.settings.copyWith(
        ledgerName: name.isEmpty ? 'Cash Expense' : name,
        ownerName: _ownerCtrl.text.trim(),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('খাতার তথ্য সংরক্ষিত হয়েছে।')),
      );
    }
  }

  Future<void> _confirmReset() async {
    final step1 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset App Data'),
        content: const Text(
          'সব লেনদেন, ধার দেনা, দোকান বাকি, সঞ্চয় ও সেটিংস স্থায়ীভাবে মুছে যাবে। আপনি কি চালিয়ে যেতে চান?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ, এগিয়ে যান'),
          ),
        ],
      ),
    );
    if (step1 != true || !mounted) return;

    final step2 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('চূড়ান্ত নিশ্চিতকরণ'),
        content: const Text(
          'এই কাজটি আর ফেরত আনা যাবে না। প্রথমে JSON ব্যাকআপ নিয়ে রাখার পরামর্শ দেওয়া হচ্ছে। এখনই সব ডেটা মুছে ফেলবেন?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('স্থায়ীভাবে মুছে ফেলুন'),
          ),
        ],
      ),
    );
    if (step2 != true || !mounted) return;

    try {
      await widget.controller.resetAllData();
      _nameCtrl.text = widget.controller.settings.ledgerName;
      _ownerCtrl.text = '';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('সব অ্যাপ ডেটা সফলভাবে রিসেট করা হয়েছে।')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('রিসেট ব্যর্থ হয়েছে: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.settings;
    final theme = Theme.of(context);

    return ListView(
      children: [
        Text('সেটিংস', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('খাতার তথ্য (ড্যাশবোর্ড ও PDF হেডারে দেখাবে)', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'খাতার নাম')),
              const SizedBox(height: 8),
              TextField(controller: _ownerCtrl, decoration: const InputDecoration(labelText: 'মালিক / প্রতিষ্ঠানের নাম')),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _saveProfile,
                icon: const Icon(Icons.save_rounded, size: 17),
                label: const Text('সংরক্ষণ করুন'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('প্রদর্শন ও উইন্ডো', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('বাংলা সংখ্যা ব্যবহার করুন (০-৯)'),
                subtitle: const Text('বন্ধ করলে ইংরেজি সংখ্যা (0-9) দেখাবে'),
                value: s.useBanglaDigits,
                onChanged: (v) => c.updateSettings(s.copyWith(useBanglaDigits: v)),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey('theme_${s.themeMode}'),
                initialValue: s.themeMode,
                decoration: const InputDecoration(labelText: 'থিম'),
                items: const [
                  DropdownMenuItem(value: 'light', child: Text('লাইট থিম')),
                  DropdownMenuItem(value: 'dark', child: Text('ডার্ক থিম')),
                  DropdownMenuItem(value: 'system', child: Text('সিস্টেম থিম')),
                ],
                onChanged: (v) {
                  if (v != null) c.updateSettings(s.copyWith(themeMode: v));
                },
              ),
              if (Platform.isWindows) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  key: ValueKey('effect_${s.windowEffect}'),
                  initialValue: s.windowEffect,
                  decoration: const InputDecoration(
                    labelText: 'উইন্ডো ব্যাকগ্রাউন্ড ইফেক্ট (Windows)',
                    helperText: 'সমস্যা হলে Solid (নিরাপদ ডিফল্ট) ব্যবহার করুন',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'solid', child: Text('Solid (নিরাপদ ডিফল্ট)')),
                    DropdownMenuItem(value: 'mica', child: Text('Mica (Windows 11)')),
                    DropdownMenuItem(value: 'acrylic', child: Text('Acrylic (Windows 10/11)')),
                  ],
                  onChanged: (v) {
                    if (v != null) c.updateSettings(s.copyWith(windowEffect: v));
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ব্যাকআপ ও রিস্টোর (সব ডেটা)', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      final uri = await c.exportBackupJson();
                      if (uri != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('JSON ব্যাকআপ সংরক্ষিত হয়েছে।')),
                        );
                      }
                    },
                    icon: const Icon(Icons.backup_rounded, size: 17),
                    label: const Text('ব্যাকআপ এক্সপোর্ট (JSON)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final count = await c.importBackupJson();
                        if (count != null && context.mounted) {
                          _nameCtrl.text = c.settings.ledgerName;
                          _ownerCtrl.text = c.settings.ownerName;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$count টি রেকর্ড রিস্টোর হয়েছে।')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('রিস্টোর ব্যর্থ: $e')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.restore_rounded, size: 17),
                    label: const Text('ব্যাকআপ রিস্টোর (JSON)'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          tint: const Color(0xFFDC2626).withValues(alpha: 0.08),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Danger Zone — Reset App Data',
                style: theme.textTheme.titleMedium?.copyWith(color: const Color(0xFFDC2626)),
              ),
              const SizedBox(height: 4),
              const Text('SQLite সংযোগ নিরাপদে বন্ধ করে সব লোকাল ডেটা মুছে নতুন খাতা শুরু করবে।'),
              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
                onPressed: _confirmReset,
                icon: const Icon(Icons.delete_forever_rounded, size: 17),
                label: const Text('Reset App Data'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
