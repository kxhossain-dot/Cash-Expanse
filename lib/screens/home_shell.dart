import 'package:flutter/material.dart';
import '../models/ledger_entry.dart';
import '../state/ledger_controller.dart';
import '../widgets/entry_form_dialog.dart';
import 'dashboard_screen.dart';
import 'loans_screen.dart';
import 'reports_screen.dart';
import 'savings_screen.dart';
import 'settings_screen.dart';
import 'shop_credit_screen.dart';
import 'transactions_screen.dart';

class HomeShell extends StatefulWidget {
  final LedgerController controller;

  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _NavItem(this.label, this.icon, this.selectedIcon);
}

const List<_NavItem> _kNavItems = [
  _NavItem('ড্যাশবোর্ড', Icons.dashboard_outlined, Icons.dashboard_rounded),
  _NavItem('লেনদেন', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
  _NavItem('ধার দেনা', Icons.swap_horiz_rounded, Icons.swap_horizontal_circle_rounded),
  _NavItem('দোকান বাকি', Icons.storefront_outlined, Icons.storefront_rounded),
  _NavItem('সঞ্চয়', Icons.savings_outlined, Icons.savings_rounded),
  _NavItem('প্রতিবেদন', Icons.bar_chart_outlined, Icons.bar_chart_rounded),
  _NavItem('সেটিংস', Icons.settings_outlined, Icons.settings_rounded),
];

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  Future<void> _openAddDialog(String initialType) async {
    final result = await showDialog<LedgerEntry>(
      context: context,
      builder: (_) => EntryFormDialog(
        initialType: initialType,
        useBanglaDigits: widget.controller.settings.useBanglaDigits,
      ),
    );
    if (result != null && mounted) {
      await widget.controller.addEntry(result);
    }
  }

  Widget _appIconBadge({double size = 30}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.asset(
        'assets/icons/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => CircleAvatar(
          radius: size / 2,
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 17),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF132238), Color(0xFF0B1324)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEAF4F4), Color(0xFFF3F6FC), Color(0xFFE6EEF8)],
          );

    final pages = [
      DashboardScreen(
        controller: widget.controller,
        onQuickAdd: _openAddDialog,
        onOpenPage: (idx) => setState(() => _selectedIndex = idx),
      ),
      TransactionsScreen(
        controller: widget.controller,
        onAdd: () => _openAddDialog('expense'),
      ),
      LoansScreen(controller: widget.controller),
      ShopCreditScreen(controller: widget.controller),
      SavingsScreen(controller: widget.controller),
      ReportsScreen(controller: widget.controller),
      SettingsScreen(controller: widget.controller),
    ];

    return Container(
      decoration: BoxDecoration(gradient: bgGradient),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 680;
          final isExtended = constraints.maxWidth >= 980;

          if (widget.controller.loading) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }

          if (isWide) {
            return Scaffold(
              body: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F172A).withValues(alpha: 0.56)
                          : Colors.white.withValues(alpha: 0.58),
                      border: Border(
                        right: BorderSide(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.black.withValues(alpha: 0.06),
                        ),
                      ),
                    ),
                    child: NavigationRail(
                      backgroundColor: Colors.transparent,
                      extended: isExtended,
                      minWidth: 64,
                      minExtendedWidth: 190,
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                      leading: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
                        child: isExtended
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _appIconBadge(size: 30),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      widget.controller.settings.ledgerName,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleSmall,
                                    ),
                                  ),
                                ],
                              )
                            : _appIconBadge(size: 30),
                      ),
                      destinations: _kNavItems
                          .map(
                            (n) => NavigationRailDestination(
                              icon: Icon(n.icon, size: 20),
                              selectedIcon: Icon(n.selectedIcon, size: 20),
                              label: Text(n.label),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  Expanded(
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: pages[_selectedIndex],
                      ),
                    ),
                  ),
                ],
              ),
              floatingActionButton: _selectedIndex < 2
                  ? FloatingActionButton.small(
                      tooltip: 'নতুন হিসাব',
                      onPressed: () => _openAddDialog('expense'),
                      child: const Icon(Icons.add_rounded),
                    )
                  : null,
            );
          }

          // Mobile layout with AppBar + Drawer (all 7 modules) + 4-item bottom NavigationBar
          final bottomIdx = _selectedIndex <= 3 ? _selectedIndex : 0;
          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  _appIconBadge(size: 26),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _kNavItems[_selectedIndex].label,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            drawer: Drawer(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          _appIconBadge(size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.controller.settings.ledgerName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    ...List.generate(_kNavItems.length, (i) {
                      final n = _kNavItems[i];
                      return ListTile(
                        leading: Icon(_selectedIndex == i ? n.selectedIcon : n.icon),
                        title: Text(n.label),
                        selected: _selectedIndex == i,
                        onTap: () {
                          setState(() => _selectedIndex = i);
                          Navigator.pop(context);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: pages[_selectedIndex],
              ),
            ),
            floatingActionButton: _selectedIndex < 2
                ? FloatingActionButton.small(
                    onPressed: () => _openAddDialog('expense'),
                    child: const Icon(Icons.add_rounded),
                  )
                : null,
            bottomNavigationBar: NavigationBar(
              height: 62,
              selectedIndex: bottomIdx,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: _kNavItems
                  .take(4)
                  .map(
                    (n) => NavigationDestination(
                      icon: Icon(n.icon),
                      selectedIcon: Icon(n.selectedIcon),
                      label: n.label,
                    ),
                  )
                  .toList(),
            ),
          );
        },
      ),
    );
  }
}
