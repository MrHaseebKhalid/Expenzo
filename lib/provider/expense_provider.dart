import 'package:expenzo/models/expense_model.dart';
import 'package:expenzo/models/transaction_model.dart';
import 'package:expenzo/resources/resources.dart';
import 'package:expenzo/screens/main_app/home/widgets/donut_chart/donut_segment.dart';
import 'package:expenzo/services/expense_service.dart';
import 'package:expenzo/services/transaction_service.dart';
import 'package:expenzo/widgets/selection_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Manages expenses and transactions backed by Hive local storage.
class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider({
    ExpenseService? expenseService,
    TransactionService? transactionService,
  }) : _expenseService = expenseService ?? ExpenseService.instance,
       _transactionService = transactionService ?? TransactionService.instance;

  final ExpenseService _expenseService;
  final TransactionService _transactionService;

  List<Expense> _expenses = [];
  List<Transaction> _transactions = [];

  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  /// Loads persisted expenses and transactions from Hive sorted newest-first.
  void loadData() {
    _expenses = _expenseService.getAllExpenses()
      ..sort((a, b) => b.date.compareTo(a.date));
    _transactions = _transactionService.getAllTransactions()
      ..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
  }

  /// Forgets the signed-out account's data without touching storage.
  void clear() {
    _expenses = [];
    _transactions = [];
    notifyListeners();
  }

  /// Parses a category label (e.g., "Food") into [ExpenseCategory].
  static ExpenseCategory categoryFromName(String name) {
    final normalized = name.trim().toLowerCase();
    return ExpenseCategory.values.firstWhere(
      (c) =>
          c.name.toLowerCase() == normalized ||
          c.displayName.toLowerCase() == normalized,
      orElse: () => ExpenseCategory.others,
    );
  }

  /// Returns the theme color associated with an [ExpenseCategory].
  static Color colorForCategory(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.food:
        return R.colors.foodColor;
      case ExpenseCategory.transport:
        return R.colors.transportColor;
      case ExpenseCategory.bills:
        return R.colors.billsColor;
      case ExpenseCategory.shopping:
        return R.colors.shoppingColor;
      case ExpenseCategory.health:
        return R.colors.healthColor;
      case ExpenseCategory.entertainment:
        return R.colors.entertainmentColor;
      case ExpenseCategory.others:
        return R.colors.othersColor;
    }
  }

  /// Returns the SVG icon asset for an [ExpenseCategory].
  static String iconForCategory(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.food:
        return R.icons.foodIcon;
      case ExpenseCategory.transport:
        return R.icons.transportIcon;
      case ExpenseCategory.bills:
        return R.icons.billsIcon;
      case ExpenseCategory.shopping:
        return R.icons.shoppingIcon;
      case ExpenseCategory.health:
        return R.icons.healthIcon;
      case ExpenseCategory.entertainment:
        return R.icons.entertainmentIcon;
      case ExpenseCategory.others:
        return R.icons.othersIcon;
    }
  }

  /// Adds an expense and records a corresponding transaction in Hive.
  Future<void> addExpense({
    required String title,
    required ExpenseCategory category,
    required double amount,
    required DateTime date,
    required String paymentMethod,
    String? description,
  }) async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final trimmedTitle = title.trim();
    final trimmedDesc = description?.trim();
    final storedDescription = trimmedDesc != null && trimmedDesc.isNotEmpty
        ? '$trimmedTitle — $trimmedDesc'
        : trimmedTitle;

    final expense = Expense(
      id: id,
      category: category,
      amount: amount,
      date: date,
      description: storedDescription,
    );

    final transaction = Transaction(
      id: id,
      title: trimmedTitle,
      category: category.displayName,
      date: date,
      amount: amount,
      paymentMethod: paymentMethod,
      description: trimmedDesc?.isNotEmpty == true ? trimmedDesc : null,
      status: TransactionStatus.completed,
    );

    await _expenseService.addExpense(expense);
    await _transactionService.addTransaction(transaction);
    loadData();
  }

  /// Updates an expense and its transaction in place (same id).
  Future<void> updateExpense({
    required String id,
    required String title,
    required ExpenseCategory category,
    required double amount,
    required DateTime date,
    required String paymentMethod,
    String? description,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedDesc = description?.trim();
    final hasDescription = trimmedDesc != null && trimmedDesc.isNotEmpty;
    final existing = transactionById(id);

    await _expenseService.updateExpense(
      Expense(
        id: id,
        category: category,
        amount: amount,
        date: date,
        description: hasDescription
            ? '$trimmedTitle — $trimmedDesc'
            : trimmedTitle,
      ),
    );
    await _transactionService.updateTransaction(
      Transaction(
        id: id,
        title: trimmedTitle,
        category: category.displayName,
        date: date,
        amount: amount,
        paymentMethod: paymentMethod,
        description: hasDescription ? trimmedDesc : null,
        status: existing?.status ?? TransactionStatus.completed,
      ),
    );
    loadData();
  }

  /// Deletes an expense and its matching transaction.
  ///
  /// Returns what was removed so the caller can offer "Undo" through
  /// [restoreExpense].
  Future<DeletedExpense> deleteExpense(String id) async {
    final removed = DeletedExpense(
      expense: _expenses.where((e) => e.id == id).firstOrNull,
      transaction: transactionById(id),
    );
    await _expenseService.deleteExpense(id);
    await _transactionService.deleteTransaction(id);
    loadData();
    return removed;
  }

  /// Puts back records returned by [deleteExpense].
  Future<void> restoreExpense(DeletedExpense removed) async {
    if (removed.expense != null) {
      await _expenseService.addExpense(removed.expense!);
    }
    if (removed.transaction != null) {
      await _transactionService.addTransaction(removed.transaction!);
    }
    loadData();
  }

  /// The transaction with [id], or `null` if it no longer exists.
  Transaction? transactionById(String id) =>
      _transactions.where((t) => t.id == id).firstOrNull;

  /// Transactions in [category] within [period], newest first.
  List<Transaction> transactionsForCategory(
    ExpenseCategory category,
    String period, {
    DateTime? now,
  }) {
    return transactionsForPeriod(
      period,
      now: now,
    ).where((t) => categoryFromName(t.category) == category).toList();
  }

  /// Standard overview/dashboard period options for picker sheets.
  static const List<SelectionOption<String>> periodOptions = [
    SelectionOption(
      value: 'This month',
      label: 'This month',
      subtitle: 'Current billing cycle up to today',
      icon: Icons.calendar_today_outlined,
    ),
    SelectionOption(
      value: 'Last month',
      label: 'Last month',
      subtitle: 'Previous full calendar month',
      icon: Icons.history_outlined,
    ),
    SelectionOption(
      value: 'Last 3 months',
      label: 'Last 3 months',
      subtitle: '90-day rolling spending summary',
      icon: Icons.date_range_outlined,
    ),
  ];

  /// Formats a human-readable date range label for [period].
  static String formatPeriodRange(String period, {DateTime? now}) {
    final current = now ?? DateTime.now();
    switch (period) {
      case 'Last month':
        final lastMonth = DateTime(current.year, current.month - 1, 1);
        return DateFormat('MMMM yyyy').format(lastMonth);
      case 'Last 3 months':
        final threeMonthsAgo = DateTime(current.year, current.month - 2, 1);
        return '${DateFormat('MMM').format(threeMonthsAgo)} – ${DateFormat('MMM yyyy').format(current)}';
      case 'This month':
      default:
        return 'Till today — ${DateFormat('dd/MM/yy').format(current)}';
    }
  }

  /// Formats a dollar amount cleanly without trailing .00 for whole numbers.
  static String formatCurrency(double amount) {
    final absVal = amount.abs();
    final formatted = absVal % 1 == 0
        ? absVal.toStringAsFixed(0)
        : absVal.toStringAsFixed(2);
    return amount < 0 ? '-\$$formatted' : '\$$formatted';
  }

  /// Computes inclusive start and exclusive end dates for named UI periods.
  static (DateTime start, DateTime end) dateRangeForPeriod(
    String period, {
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    switch (period) {
      case 'Last month':
        final start = DateTime(current.year, current.month - 1, 1);
        final end = DateTime(current.year, current.month, 1);
        return (start, end);
      case 'Last 3 months':
        final start = DateTime(current.year, current.month - 2, 1);
        final end = DateTime(current.year, current.month + 1, 1);
        return (start, end);
      case 'This month':
      default:
        final start = DateTime(current.year, current.month, 1);
        final end = DateTime(current.year, current.month + 1, 1);
        return (start, end);
    }
  }

  /// Returns expenses falling within [period].
  List<Expense> expensesForPeriod(String period, {DateTime? now}) {
    final (start, end) = dateRangeForPeriod(period, now: now);
    return _expenses
        .where((e) => !e.date.isBefore(start) && e.date.isBefore(end))
        .toList();
  }

  /// Returns transactions falling within [period].
  List<Transaction> transactionsForPeriod(String period, {DateTime? now}) {
    final (start, end) = dateRangeForPeriod(period, now: now);
    return _transactions
        .where((t) => !t.date.isBefore(start) && t.date.isBefore(end))
        .toList();
  }

  /// Returns total expenses amount for [period].
  double totalExpensesForPeriod(String period, {DateTime? now}) {
    return expensesForPeriod(
      period,
      now: now,
    ).fold(0.0, (sum, expense) => sum + expense.amount);
  }

  /// Aggregates spending per category for [period].
  Map<ExpenseCategory, double> categoryTotalsForPeriod(
    String period, {
    DateTime? now,
  }) {
    final totals = <ExpenseCategory, double>{
      for (final category in ExpenseCategory.values) category: 0.0,
    };
    for (final expense in expensesForPeriod(period, now: now)) {
      totals[expense.category] =
          (totals[expense.category] ?? 0.0) + expense.amount;
    }
    return totals;
  }

  /// Builds donut chart segments for non-zero categories in [period].
  List<DonutSegment> donutSegmentsForPeriod(String period, {DateTime? now}) {
    final totals = categoryTotalsForPeriod(period, now: now);
    return ExpenseCategory.values
        .where((category) => (totals[category] ?? 0.0) > 0)
        .map(
          (category) => DonutSegment(
            label: category.displayName,
            value: totals[category]!,
            color: colorForCategory(category),
            emoji: category.icon,
          ),
        )
        .toList();
  }
}

/// Records removed by [ExpenseProvider.deleteExpense], kept for undo.
class DeletedExpense {
  final Expense? expense;
  final Transaction? transaction;

  const DeletedExpense({this.expense, this.transaction});
}
