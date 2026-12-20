class LedgerEntry {
  final int? id;
  final String type; // 'income' or 'expense'
  final double amount;
  final String category;
  final String paymentMethod;
  final String note;
  final DateTime entryDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LedgerEntry({
    this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.paymentMethod,
    required this.note,
    required this.entryDate,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isIncome => type == 'income';

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'type': type,
        'amount': amount,
        'category': category,
        'payment_method': paymentMethod,
        'note': note,
        'entry_date': entryDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory LedgerEntry.fromMap(Map<String, Object?> map) => LedgerEntry(
        id: map['id'] as int?,
        type: (map['type'] as String?) ?? 'expense',
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        category: (map['category'] as String?) ?? 'অন্যান্য',
        paymentMethod: (map['payment_method'] as String?) ?? 'ক্যাশ',
        note: (map['note'] as String?) ?? '',
        entryDate: DateTime.tryParse((map['entry_date'] as String?) ?? '') ?? DateTime.now(),
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'type': type,
        'amount': amount,
        'category': category,
        'payment_method': paymentMethod,
        'note': note,
        'entry_date': entryDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory LedgerEntry.fromJson(Map<String, dynamic> json) => LedgerEntry(
        type: (json['type'] as String?) == 'income' ? 'income' : 'expense',
        amount: ((json['amount'] as num?) ?? 0).toDouble(),
        category: (json['category'] as String?) ?? 'অন্যান্য',
        paymentMethod: (json['payment_method'] as String?) ?? 'ক্যাশ',
        note: (json['note'] as String?) ?? '',
        entryDate: DateTime.tryParse((json['entry_date'] as String?) ?? '') ?? DateTime.now(),
        createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class LoanEntry {
  final int? id;
  final String type; // 'lent' (পাওনা) | 'borrowed' (দেনা)
  final String personName;
  final String phone;
  final double amount;
  final double paidAmount;
  final String note;
  final DateTime loanDate;
  final DateTime? dueDate;
  final bool isSettled;

  const LoanEntry({
    this.id,
    required this.type,
    required this.personName,
    this.phone = '',
    required this.amount,
    this.paidAmount = 0,
    this.note = '',
    required this.loanDate,
    this.dueDate,
    this.isSettled = false,
  });

  bool get isLent => type == 'lent';
  double get remaining => (amount - paidAmount).clamp(0, amount);

  LoanEntry copyWith({
    int? id,
    String? type,
    String? personName,
    String? phone,
    double? amount,
    double? paidAmount,
    String? note,
    DateTime? loanDate,
    DateTime? dueDate,
    bool? isSettled,
  }) =>
      LoanEntry(
        id: id ?? this.id,
        type: type ?? this.type,
        personName: personName ?? this.personName,
        phone: phone ?? this.phone,
        amount: amount ?? this.amount,
        paidAmount: paidAmount ?? this.paidAmount,
        note: note ?? this.note,
        loanDate: loanDate ?? this.loanDate,
        dueDate: dueDate ?? this.dueDate,
        isSettled: isSettled ?? this.isSettled,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'type': type,
        'person_name': personName,
        'phone': phone,
        'amount': amount,
        'paid_amount': paidAmount,
        'note': note,
        'loan_date': loanDate.toIso8601String(),
        'due_date': dueDate?.toIso8601String(),
        'is_settled': isSettled ? 1 : 0,
      };

  factory LoanEntry.fromMap(Map<String, Object?> map) => LoanEntry(
        id: map['id'] as int?,
        type: (map['type'] as String?) ?? 'lent',
        personName: (map['person_name'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        paidAmount: ((map['paid_amount'] as num?) ?? 0).toDouble(),
        note: (map['note'] as String?) ?? '',
        loanDate: DateTime.tryParse((map['loan_date'] as String?) ?? '') ?? DateTime.now(),
        dueDate: (map['due_date'] as String?) != null
            ? DateTime.tryParse(map['due_date'] as String)
            : null,
        isSettled: ((map['is_settled'] as int?) ?? 0) == 1,
      );

  Map<String, dynamic> toJson() => {
        'type': type,
        'person_name': personName,
        'phone': phone,
        'amount': amount,
        'paid_amount': paidAmount,
        'note': note,
        'loan_date': loanDate.toIso8601String(),
        'due_date': dueDate?.toIso8601String(),
        'is_settled': isSettled,
      };

  factory LoanEntry.fromJson(Map<String, dynamic> json) => LoanEntry(
        type: (json['type'] as String?) == 'borrowed' ? 'borrowed' : 'lent',
        personName: (json['person_name'] as String?) ?? '',
        phone: (json['phone'] as String?) ?? '',
        amount: ((json['amount'] as num?) ?? 0).toDouble(),
        paidAmount: ((json['paid_amount'] as num?) ?? 0).toDouble(),
        note: (json['note'] as String?) ?? '',
        loanDate: DateTime.tryParse((json['loan_date'] as String?) ?? '') ?? DateTime.now(),
        dueDate: (json['due_date'] as String?) != null
            ? DateTime.tryParse(json['due_date'] as String)
            : null,
        isSettled: (json['is_settled'] as bool?) ?? false,
      );
}

class CreditCustomer {
  final int? id;
  final String name;
  final String phone;
  final String address;
  final double balance; // positive = customer owes shop
  final DateTime createdAt;

  const CreditCustomer({
    this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.balance = 0,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'created_at': createdAt.toIso8601String(),
      };

  factory CreditCustomer.fromMap(Map<String, Object?> map, {double balance = 0}) =>
      CreditCustomer(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        address: (map['address'] as String?) ?? '',
        balance: balance,
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'old_id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'created_at': createdAt.toIso8601String(),
      };
}

class CreditTransaction {
  final int? id;
  final int customerId;
  final String type; // 'due' (বাকি বিক্রি) | 'payment' (পরিশোধ)
  final double amount;
  final String note;
  final DateTime txDate;

  const CreditTransaction({
    this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    this.note = '',
    required this.txDate,
  });

  bool get isDue => type == 'due';

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'customer_id': customerId,
        'type': type,
        'amount': amount,
        'note': note,
        'tx_date': txDate.toIso8601String(),
      };

  factory CreditTransaction.fromMap(Map<String, Object?> map) => CreditTransaction(
        id: map['id'] as int?,
        customerId: (map['customer_id'] as int?) ?? 0,
        type: (map['type'] as String?) ?? 'due',
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        note: (map['note'] as String?) ?? '',
        txDate: DateTime.tryParse((map['tx_date'] as String?) ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'customer_id': customerId,
        'type': type,
        'amount': amount,
        'note': note,
        'tx_date': txDate.toIso8601String(),
      };
}

class SavingsGoal {
  final int? id;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final String note;
  final DateTime createdAt;

  const SavingsGoal({
    this.id,
    required this.title,
    required this.targetAmount,
    this.currentAmount = 0,
    this.note = '',
    required this.createdAt,
  });

  double get progress =>
      targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0.0;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'target_amount': targetAmount,
        'note': note,
        'created_at': createdAt.toIso8601String(),
      };

  factory SavingsGoal.fromMap(Map<String, Object?> map, {double currentAmount = 0}) =>
      SavingsGoal(
        id: map['id'] as int?,
        title: (map['title'] as String?) ?? '',
        targetAmount: ((map['target_amount'] as num?) ?? 0).toDouble(),
        currentAmount: currentAmount,
        note: (map['note'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'old_id': id,
        'title': title,
        'target_amount': targetAmount,
        'note': note,
        'created_at': createdAt.toIso8601String(),
      };
}

class SavingsTransaction {
  final int? id;
  final int goalId;
  final String type; // 'deposit' (জমা) | 'withdraw' (উত্তোলন)
  final double amount;
  final String note;
  final DateTime txDate;

  const SavingsTransaction({
    this.id,
    required this.goalId,
    required this.type,
    required this.amount,
    this.note = '',
    required this.txDate,
  });

  bool get isDeposit => type == 'deposit';

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'goal_id': goalId,
        'type': type,
        'amount': amount,
        'note': note,
        'tx_date': txDate.toIso8601String(),
      };

  factory SavingsTransaction.fromMap(Map<String, Object?> map) => SavingsTransaction(
        id: map['id'] as int?,
        goalId: (map['goal_id'] as int?) ?? 0,
        type: (map['type'] as String?) ?? 'deposit',
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        note: (map['note'] as String?) ?? '',
        txDate: DateTime.tryParse((map['tx_date'] as String?) ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'goal_id': goalId,
        'type': type,
        'amount': amount,
        'note': note,
        'tx_date': txDate.toIso8601String(),
      };
}

class LedgerSummary {
  final double totalIncome;
  final double totalExpense;
  final double todayExpense;
  final double todayIncome;
  final int entryCount;

  const LedgerSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.todayExpense,
    required this.todayIncome,
    required this.entryCount,
  });

  double get balance => totalIncome - totalExpense;
}

class AppSettings {
  final String ledgerName;
  final String ownerName;
  final bool useBanglaDigits;
  final String themeMode; // 'light' | 'dark' | 'system'
  final String windowEffect; // 'solid' | 'mica' | 'acrylic'

  const AppSettings({
    this.ledgerName = 'Cash Expense',
    this.ownerName = '',
    this.useBanglaDigits = true,
    this.themeMode = 'light',
    this.windowEffect = 'solid',
  });

  AppSettings copyWith({
    String? ledgerName,
    String? ownerName,
    bool? useBanglaDigits,
    String? themeMode,
    String? windowEffect,
  }) =>
      AppSettings(
        ledgerName: ledgerName ?? this.ledgerName,
        ownerName: ownerName ?? this.ownerName,
        useBanglaDigits: useBanglaDigits ?? this.useBanglaDigits,
        themeMode: themeMode ?? this.themeMode,
        windowEffect: windowEffect ?? this.windowEffect,
      );
}
