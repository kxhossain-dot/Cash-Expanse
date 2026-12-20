import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../core/bangla_utils.dart';
import '../models/ledger_entry.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  static const String _dbFileName = 'cash_khorocher_khata.db';
  static const int _dbVersion = 2;

  Database? _database;

  bool get _isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _open();
    return _database!;
  }

  Future<Directory> getSupportDirectory() async {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _createExtraTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS loans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK(type IN ('lent', 'borrowed')),
        person_name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        amount REAL NOT NULL CHECK(amount > 0),
        paid_amount REAL NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        loan_date TEXT NOT NULL,
        due_date TEXT,
        is_settled INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS credit_customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS credit_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('due', 'payment')),
        amount REAL NOT NULL CHECK(amount > 0),
        note TEXT NOT NULL DEFAULT '',
        tx_date TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES credit_customers(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        target_amount REAL NOT NULL CHECK(target_amount >= 0),
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('deposit', 'withdraw')),
        amount REAL NOT NULL CHECK(amount > 0),
        note TEXT NOT NULL DEFAULT '',
        tx_date TEXT NOT NULL,
        FOREIGN KEY (goal_id) REFERENCES savings_goals(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<Database> _open() async {
    final dir = await getSupportDirectory();
    final dbPath = p.join(dir.path, _dbFileName);

    final options = OpenDatabaseOptions(
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            amount REAL NOT NULL CHECK(amount > 0),
            category TEXT NOT NULL,
            payment_method TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            entry_date TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_entries_date ON entries(entry_date DESC)');
        await db.execute('CREATE INDEX idx_entries_type ON entries(type)');
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await _createExtraTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createExtraTables(db);
        }
      },
    );

    if (_isDesktop) {
      return databaseFactoryFfi.openDatabase(dbPath, options: options);
    }
    return sqflite.openDatabase(dbPath,
        version: options.version,
        onConfigure: options.onConfigure,
        onCreate: options.onCreate,
        onUpgrade: options.onUpgrade);
  }

  Future<void> closeDatabase() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  Future<void> resetAppData() async {
    await closeDatabase();

    final supportDir = await getApplicationSupportDirectory();
    if (await supportDir.exists()) {
      for (final entity in supportDir.listSync()) {
        try {
          await entity.delete(recursive: true);
        } on FileSystemException catch (e) {
          _database = await _open();
          throw FileSystemException(
            'Close any open backup or export files and retry: ${e.message}',
            entity.path,
          );
        }
      }
    } else {
      await supportDir.create(recursive: true);
    }

    _database = await _open();
  }

  // ---- Ledger entries ----
  Future<int> insertEntry(LedgerEntry entry) async {
    final db = await database;
    return db.insert('entries', entry.toMap());
  }

  Future<int> updateEntry(LedgerEntry entry) async {
    final db = await database;
    return db.update('entries', entry.toMap(), where: 'id = ?', whereArgs: [entry.id]);
  }

  Future<int> deleteEntry(int id) async {
    final db = await database;
    return db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<LedgerEntry>> getAllEntries() async {
    final db = await database;
    final rows = await db.query('entries', orderBy: 'entry_date DESC, id DESC');
    return rows.map(LedgerEntry.fromMap).toList();
  }

  // ---- Loans (ধার দেনা) ----
  Future<List<LoanEntry>> getAllLoans() async {
    final db = await database;
    final rows = await db.query('loans', orderBy: 'is_settled ASC, loan_date DESC, id DESC');
    return rows.map(LoanEntry.fromMap).toList();
  }

  Future<int> insertLoan(LoanEntry loan) async {
    final db = await database;
    return db.insert('loans', loan.toMap());
  }

  Future<int> updateLoan(LoanEntry loan) async {
    final db = await database;
    return db.update('loans', loan.toMap(), where: 'id = ?', whereArgs: [loan.id]);
  }

  Future<int> deleteLoan(int id) async {
    final db = await database;
    return db.delete('loans', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Shop Credit Customers (দোকান বাকি) ----
  Future<List<CreditCustomer>> getAllCustomers() async {
    final db = await database;
    final custRows = await db.query('credit_customers', orderBy: 'name ASC, id DESC');
    final txRows = await db.query('credit_transactions');

    final balances = <int, double>{};
    for (final tx in txRows) {
      final cid = tx['customer_id'] as int;
      final amt = ((tx['amount'] as num?) ?? 0).toDouble();
      final isDue = (tx['type'] as String?) == 'due';
      balances[cid] = (balances[cid] ?? 0) + (isDue ? amt : -amt);
    }

    return custRows.map((row) {
      final id = row['id'] as int;
      return CreditCustomer.fromMap(row, balance: balances[id] ?? 0);
    }).toList();
  }

  Future<int> insertCustomer(CreditCustomer customer) async {
    final db = await database;
    return db.insert('credit_customers', customer.toMap());
  }

  Future<int> deleteCustomer(int id) async {
    final db = await database;
    return db.delete('credit_customers', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<CreditTransaction>> getCustomerTransactions(int customerId) async {
    final db = await database;
    final rows = await db.query(
      'credit_transactions',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'tx_date DESC, id DESC',
    );
    return rows.map(CreditTransaction.fromMap).toList();
  }

  Future<int> insertCreditTransaction(CreditTransaction tx) async {
    final db = await database;
    return db.insert('credit_transactions', tx.toMap());
  }

  Future<int> deleteCreditTransaction(int id) async {
    final db = await database;
    return db.delete('credit_transactions', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Savings (সঞ্চয়) ----
  Future<List<SavingsGoal>> getAllSavingsGoals() async {
    final db = await database;
    final goalRows = await db.query('savings_goals', orderBy: 'created_at DESC, id DESC');
    final txRows = await db.query('savings_transactions');

    final totals = <int, double>{};
    for (final tx in txRows) {
      final gid = tx['goal_id'] as int;
      final amt = ((tx['amount'] as num?) ?? 0).toDouble();
      final isDep = (tx['type'] as String?) == 'deposit';
      totals[gid] = (totals[gid] ?? 0) + (isDep ? amt : -amt);
    }

    return goalRows.map((row) {
      final id = row['id'] as int;
      final bal = (totals[id] ?? 0);
      return SavingsGoal.fromMap(row, currentAmount: bal < 0 ? 0 : bal);
    }).toList();
  }

  Future<int> insertSavingsGoal(SavingsGoal goal) async {
    final db = await database;
    return db.insert('savings_goals', goal.toMap());
  }

  Future<int> deleteSavingsGoal(int id) async {
    final db = await database;
    return db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SavingsTransaction>> getSavingsTransactions(int goalId) async {
    final db = await database;
    final rows = await db.query(
      'savings_transactions',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'tx_date DESC, id DESC',
    );
    return rows.map(SavingsTransaction.fromMap).toList();
  }

  Future<int> insertSavingsTransaction(SavingsTransaction tx) async {
    final db = await database;
    return db.insert('savings_transactions', tx.toMap());
  }

  Future<int> deleteSavingsTransaction(int id) async {
    final db = await database;
    return db.delete('savings_transactions', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Settings ----
  Future<AppSettings> loadSettings() async {
    final db = await database;
    final rows = await db.query('settings');
    final map = <String, String>{
      for (final row in rows) row['key'] as String: row['value'] as String,
    };

    return AppSettings(
      ledgerName: map['ledger_name'] ?? 'Cash Expense',
      ownerName: map['owner_name'] ?? '',
      useBanglaDigits: (map['use_bangla_digits'] ?? 'true') == 'true',
      themeMode: map['theme_mode'] ?? 'light',
      windowEffect: map['window_effect'] ?? 'solid',
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final db = await database;
    final pairs = {
      'ledger_name': settings.ledgerName,
      'owner_name': settings.ownerName,
      'use_bangla_digits': settings.useBanglaDigits.toString(),
      'theme_mode': settings.themeMode,
      'window_effect': settings.windowEffect,
    };

    final batch = db.batch();
    for (final entry in pairs.entries) {
      batch.insert(
        'settings',
        {'key': entry.key, 'value': entry.value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // ---- Backup / Restore (v2 full export) ----
  Future<String> exportBackupJson() async {
    final db = await database;
    final entries = await getAllEntries();
    final settings = await loadSettings();
    final loans = await getAllLoans();
    final customers = await getAllCustomers();
    final creditTxs = (await db.query('credit_transactions')).map(CreditTransaction.fromMap).toList();
    final goals = await getAllSavingsGoals();
    final savingsTxs = (await db.query('savings_transactions')).map(SavingsTransaction.fromMap).toList();

    final payload = {
      'app': 'cash_khorocher_khata',
      'schema_version': _dbVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'settings': {
        'ledger_name': settings.ledgerName,
        'owner_name': settings.ownerName,
        'use_bangla_digits': settings.useBanglaDigits,
        'theme_mode': settings.themeMode,
        'window_effect': settings.windowEffect,
      },
      'entries': entries.map((e) => e.toJson()).toList(),
      'loans': loans.map((e) => e.toJson()).toList(),
      'credit_customers': customers.map((e) => e.toJson()).toList(),
      'credit_transactions': creditTxs.map((e) => e.toJson()).toList(),
      'savings_goals': goals.map((e) => e.toJson()).toList(),
      'savings_transactions': savingsTxs.map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<int> importBackupJson(String jsonContent) async {
    final decoded = jsonDecode(jsonContent);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup JSON structure.');
    }

    final db = await database;
    int importedCount = 0;

    await db.transaction((txn) async {
      final rawSettings = decoded['settings'];
      if (rawSettings is Map<String, dynamic>) {
        final mapping = {
          'ledger_name': (rawSettings['ledger_name'] ?? 'Cash Expense').toString(),
          'owner_name': (rawSettings['owner_name'] ?? '').toString(),
          'use_bangla_digits': ((rawSettings['use_bangla_digits'] ?? true) == true).toString(),
          'theme_mode': (rawSettings['theme_mode'] ?? 'light').toString(),
          'window_effect': (rawSettings['window_effect'] ?? 'solid').toString(),
        };
        for (final kv in mapping.entries) {
          await txn.insert(
            'settings',
            {'key': kv.key, 'value': kv.value},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      if (decoded['entries'] is List) {
        for (final item in decoded['entries']) {
          if (item is Map<String, dynamic>) {
            final parsed = LedgerEntry.fromJson(item);
            if (parsed.amount > 0) {
              await txn.insert('entries', parsed.toMap());
              importedCount++;
            }
          }
        }
      }

      if (decoded['loans'] is List) {
        for (final item in decoded['loans']) {
          if (item is Map<String, dynamic>) {
            final parsed = LoanEntry.fromJson(item);
            if (parsed.amount > 0) {
              await txn.insert('loans', parsed.toMap());
              importedCount++;
            }
          }
        }
      }

      final custIdMap = <int, int>{};
      if (decoded['credit_customers'] is List) {
        for (final item in decoded['credit_customers']) {
          if (item is Map<String, dynamic>) {
            final oldId = item['old_id'] as int?;
            final newId = await txn.insert('credit_customers', {
              'name': (item['name'] ?? '').toString(),
              'phone': (item['phone'] ?? '').toString(),
              'address': (item['address'] ?? '').toString(),
              'created_at': (item['created_at'] ?? DateTime.now().toIso8601String()).toString(),
            });
            if (oldId != null) custIdMap[oldId] = newId;
          }
        }
      }

      if (decoded['credit_transactions'] is List) {
        for (final item in decoded['credit_transactions']) {
          if (item is Map<String, dynamic>) {
            final oldCid = item['customer_id'] as int?;
            final newCid = oldCid != null ? custIdMap[oldCid] : null;
            final amt = ((item['amount'] as num?) ?? 0).toDouble();
            if (newCid != null && amt > 0) {
              await txn.insert('credit_transactions', {
                'customer_id': newCid,
                'type': (item['type'] == 'payment') ? 'payment' : 'due',
                'amount': amt,
                'note': (item['note'] ?? '').toString(),
                'tx_date': (item['tx_date'] ?? DateTime.now().toIso8601String()).toString(),
              });
              importedCount++;
            }
          }
        }
      }

      final goalIdMap = <int, int>{};
      if (decoded['savings_goals'] is List) {
        for (final item in decoded['savings_goals']) {
          if (item is Map<String, dynamic>) {
            final oldId = item['old_id'] as int?;
            final newId = await txn.insert('savings_goals', {
              'title': (item['title'] ?? '').toString(),
              'target_amount': ((item['target_amount'] as num?) ?? 0).toDouble(),
              'note': (item['note'] ?? '').toString(),
              'created_at': (item['created_at'] ?? DateTime.now().toIso8601String()).toString(),
            });
            if (oldId != null) goalIdMap[oldId] = newId;
          }
        }
      }

      if (decoded['savings_transactions'] is List) {
        for (final item in decoded['savings_transactions']) {
          if (item is Map<String, dynamic>) {
            final oldGid = item['goal_id'] as int?;
            final newGid = oldGid != null ? goalIdMap[oldGid] : null;
            final amt = ((item['amount'] as num?) ?? 0).toDouble();
            if (newGid != null && amt > 0) {
              await txn.insert('savings_transactions', {
                'goal_id': newGid,
                'type': (item['type'] == 'withdraw') ? 'withdraw' : 'deposit',
                'amount': amt,
                'note': (item['note'] ?? '').toString(),
                'tx_date': (item['tx_date'] ?? DateTime.now().toIso8601String()).toString(),
              });
              importedCount++;
            }
          }
        }
      }
    });

    return importedCount;
  }

  String buildCsvContent(
    List<LedgerEntry> entries, {
    required bool useBanglaDigits,
  }) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln('তারিখ,ধরন,ক্যাটাগরি,মাধ্যম,বিবরণ,পরিমাণ (৳)');
    for (final e in entries) {
      final date = formatShortDate(e.entryDate, useBanglaDigits: useBanglaDigits);
      final type = e.isIncome ? 'জমা' : 'খরচ';
      final amount = formatCurrency(
        e.amount,
        useBanglaDigits: false,
        includeSymbol: false,
        showDecimals: true,
      );
      buffer.writeln([
        escapeCsvField(date),
        escapeCsvField(type),
        escapeCsvField(e.category),
        escapeCsvField(e.paymentMethod),
        escapeCsvField(e.note),
        escapeCsvField(amount),
      ].join(','));
    }
    return buffer.toString();
  }
}
