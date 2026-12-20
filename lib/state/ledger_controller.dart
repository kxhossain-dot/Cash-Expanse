import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/window_setup.dart';
import '../models/ledger_entry.dart';
import '../services/database_service.dart';
import '../services/pdf_service.dart';

class LedgerController extends ChangeNotifier {
  LedgerController({DatabaseService? db}) : _db = db ?? DatabaseService.instance;

  final DatabaseService _db;

  List<LedgerEntry> _entries = [];
  List<LoanEntry> _loans = [];
  List<CreditCustomer> _customers = [];
  List<SavingsGoal> _savingsGoals = [];
  AppSettings _settings = const AppSettings();
  bool _loading = true;
  String? _errorMessage;

  String _searchQuery = '';
  String _typeFilter = 'all';
  String _categoryFilter = 'all';
  DateTimeRange? _dateRange;

  List<LedgerEntry> get allEntries => List.unmodifiable(_entries);
  List<LoanEntry> get allLoans => List.unmodifiable(_loans);
  List<CreditCustomer> get allCustomers => List.unmodifiable(_customers);
  List<SavingsGoal> get allSavingsGoals => List.unmodifiable(_savingsGoals);
  AppSettings get settings => _settings;
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  String get typeFilter => _typeFilter;
  String get categoryFilter => _categoryFilter;
  DateTimeRange? get dateRange => _dateRange;

  double get totalLentRemaining => _loans
      .where((l) => l.isLent && !l.isSettled)
      .fold(0.0, (sum, l) => sum + l.remaining);

  double get totalBorrowedRemaining => _loans
      .where((l) => !l.isLent && !l.isSettled)
      .fold(0.0, (sum, l) => sum + l.remaining);

  double get totalCustomerDue => _customers
      .where((c) => c.balance > 0)
      .fold(0.0, (sum, c) => sum + c.balance);

  double get totalSavings =>
      _savingsGoals.fold(0.0, (sum, g) => sum + g.currentAmount);

  ThemeMode get themeMode {
    switch (_settings.themeMode) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  Future<void> init() async {
    _loading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _reloadAll();
      await applyWindowEffect(
        _settings.windowEffect,
        isDark: _settings.themeMode == 'dark',
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadAll() async {
    _settings = await _db.loadSettings();
    _entries = await _db.getAllEntries();
    _loans = await _db.getAllLoans();
    _customers = await _db.getAllCustomers();
    _savingsGoals = await _db.getAllSavingsGoals();
  }

  List<LedgerEntry> get filteredEntries {
    final q = _searchQuery.trim().toLowerCase();
    return _entries.where((e) {
      if (_typeFilter != 'all' && e.type != _typeFilter) return false;
      if (_categoryFilter != 'all' && e.category != _categoryFilter) return false;
      if (_dateRange != null) {
        final start = DateTime(_dateRange!.start.year, _dateRange!.start.month, _dateRange!.start.day);
        final end = DateTime(_dateRange!.end.year, _dateRange!.end.month, _dateRange!.end.day, 23, 59, 59);
        if (e.entryDate.isBefore(start) || e.entryDate.isAfter(end)) return false;
      }
      if (q.isNotEmpty) {
        final hay = '${e.category} ${e.paymentMethod} ${e.note} ${e.amount}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  LedgerSummary get summary {
    final now = DateTime.now();
    double totalIncome = 0;
    double totalExpense = 0;
    double todayIncome = 0;
    double todayExpense = 0;

    for (final e in _entries) {
      final isToday = e.entryDate.year == now.year &&
          e.entryDate.month == now.month &&
          e.entryDate.day == now.day;
      if (e.isIncome) {
        totalIncome += e.amount;
        if (isToday) todayIncome += e.amount;
      } else {
        totalExpense += e.amount;
        if (isToday) todayExpense += e.amount;
      }
    }

    return LedgerSummary(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      todayExpense: todayExpense,
      todayIncome: todayIncome,
      entryCount: _entries.length,
    );
  }

  Map<String, double> categoryTotals({required String type, List<LedgerEntry>? source}) {
    final totals = <String, double>{};
    for (final e in (source ?? _entries)) {
      if (e.type != type) continue;
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final sorted = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return {for (final kv in sorted) kv.key: kv.value};
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setTypeFilter(String value) {
    _typeFilter = value;
    notifyListeners();
  }

  void setCategoryFilter(String value) {
    _categoryFilter = value;
    notifyListeners();
  }

  void setDateRange(DateTimeRange? range) {
    _dateRange = range;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _typeFilter = 'all';
    _categoryFilter = 'all';
    _dateRange = null;
    notifyListeners();
  }

  // ---- Ledger ----
  Future<void> addEntry(LedgerEntry entry) async {
    await _db.insertEntry(entry);
    _entries = await _db.getAllEntries();
    notifyListeners();
  }

  Future<void> editEntry(LedgerEntry entry) async {
    await _db.updateEntry(entry);
    _entries = await _db.getAllEntries();
    notifyListeners();
  }

  Future<void> removeEntry(int id) async {
    await _db.deleteEntry(id);
    _entries = await _db.getAllEntries();
    notifyListeners();
  }

  // ---- Loans (ধার দেনা) ----
  Future<void> addLoan(LoanEntry loan) async {
    await _db.insertLoan(loan);
    _loans = await _db.getAllLoans();
    notifyListeners();
  }

  Future<void> recordLoanPayment(LoanEntry loan, double payment) async {
    final nextPaid = (loan.paidAmount + payment).clamp(0.0, loan.amount);
    final settled = nextPaid >= loan.amount;
    await _db.updateLoan(loan.copyWith(paidAmount: nextPaid, isSettled: settled));
    _loans = await _db.getAllLoans();
    notifyListeners();
  }

  Future<void> markLoanSettled(LoanEntry loan, bool settled) async {
    await _db.updateLoan(
      loan.copyWith(
        paidAmount: settled ? loan.amount : loan.paidAmount,
        isSettled: settled,
      ),
    );
    _loans = await _db.getAllLoans();
    notifyListeners();
  }

  Future<void> removeLoan(int id) async {
    await _db.deleteLoan(id);
    _loans = await _db.getAllLoans();
    notifyListeners();
  }

  // ---- Shop Credit Customers (দোকান বাকি) ----
  Future<void> addCustomer(CreditCustomer customer) async {
    await _db.insertCustomer(customer);
    _customers = await _db.getAllCustomers();
    notifyListeners();
  }

  Future<void> removeCustomer(int id) async {
    await _db.deleteCustomer(id);
    _customers = await _db.getAllCustomers();
    notifyListeners();
  }

  Future<List<CreditTransaction>> loadCustomerHistory(int customerId) {
    return _db.getCustomerTransactions(customerId);
  }

  Future<void> addCreditTransaction(CreditTransaction tx) async {
    await _db.insertCreditTransaction(tx);
    _customers = await _db.getAllCustomers();
    notifyListeners();
  }

  Future<void> removeCreditTransaction(int id) async {
    await _db.deleteCreditTransaction(id);
    _customers = await _db.getAllCustomers();
    notifyListeners();
  }

  // ---- Savings (সঞ্চয়) ----
  Future<void> addSavingsGoal(SavingsGoal goal) async {
    await _db.insertSavingsGoal(goal);
    _savingsGoals = await _db.getAllSavingsGoals();
    notifyListeners();
  }

  Future<void> removeSavingsGoal(int id) async {
    await _db.deleteSavingsGoal(id);
    _savingsGoals = await _db.getAllSavingsGoals();
    notifyListeners();
  }

  Future<List<SavingsTransaction>> loadSavingsHistory(int goalId) {
    return _db.getSavingsTransactions(goalId);
  }

  Future<void> addSavingsTransaction(SavingsTransaction tx) async {
    await _db.insertSavingsTransaction(tx);
    _savingsGoals = await _db.getAllSavingsGoals();
    notifyListeners();
  }

  Future<void> removeSavingsTransaction(int id) async {
    await _db.deleteSavingsTransaction(id);
    _savingsGoals = await _db.getAllSavingsGoals();
    notifyListeners();
  }

  // ---- Settings / Exports ----
  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    await _db.saveSettings(next);
    await applyWindowEffect(
      next.windowEffect,
      isDark: next.themeMode == 'dark',
    );
    notifyListeners();
  }

  Future<Uri?> exportPdf({
    required List<LedgerEntry> entries,
    required String title,
    String? filterLabel,
  }) async {
    final bytes = await PdfService.instance.buildLedgerPdf(
      entries: entries,
      settings: _settings,
      reportTitle: title,
      filterLabel: filterLabel,
    );
    return FilePicker.saveFile(
      dialogTitle: 'PDF প্রতিবেদন সংরক্ষণ করুন',
      fileName: 'cash_khorocher_khata_report.pdf',
      bytes: bytes,
    );
  }

  Future<void> printPdf({
    required List<LedgerEntry> entries,
    required String title,
    String? filterLabel,
  }) async {
    await PdfService.instance.printOrPreview(
      entries: entries,
      settings: _settings,
      reportTitle: title,
      filterLabel: filterLabel,
    );
  }

  Future<Uri?> exportCsv(List<LedgerEntry> entries) async {
    final csv = _db.buildCsvContent(entries, useBanglaDigits: _settings.useBanglaDigits);
    final bytes = Uint8List.fromList(utf8.encode(csv));
    return FilePicker.saveFile(
      dialogTitle: 'CSV ফাইল সংরক্ষণ করুন',
      fileName: 'cash_khorocher_khata.csv',
      bytes: bytes,
    );
  }

  Future<Uri?> exportBackupJson() async {
    final jsonText = await _db.exportBackupJson();
    final bytes = Uint8List.fromList(utf8.encode(jsonText));
    return FilePicker.saveFile(
      dialogTitle: 'ব্যাকআপ সংরক্ষণ করুন',
      fileName: 'cash_khorocher_khata_backup.json',
      bytes: bytes,
    );
  }

  Future<int?> importBackupJson() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final count = await _db.importBackupJson(utf8.decode(bytes));
    await _reloadAll();
    await applyWindowEffect(
      _settings.windowEffect,
      isDark: _settings.themeMode == 'dark',
    );
    notifyListeners();
    return count;
  }

  Future<void> resetAllData() async {
    await _db.resetAppData();
    _settings = const AppSettings();
    _entries = [];
    _loans = [];
    _customers = [];
    _savingsGoals = [];
    _searchQuery = '';
    _typeFilter = 'all';
    _categoryFilter = 'all';
    _dateRange = null;
    await applyWindowEffect('solid', isDark: false);
    notifyListeners();
  }
}
