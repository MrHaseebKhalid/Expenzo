import 'package:expenzo/models/budget_model.dart';
import 'package:expenzo/services/budget_service.dart';
import 'package:flutter/material.dart';

/// Manages monthly and category budgets backed by Hive local storage.
class BudgetProvider extends ChangeNotifier {
  BudgetProvider({BudgetService? budgetService})
    : _budgetService = budgetService ?? BudgetService.instance;

  final BudgetService _budgetService;

  List<Budget> _budgets = [];

  List<Budget> get budgets => List.unmodifiable(_budgets);

  /// Formats a [DateTime] into a `YYYY-MM` budget key.
  static String monthKeyFor(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  String get currentMonthKey => monthKeyFor(DateTime.now());

  /// Loads all saved budgets from Hive.
  void loadBudgets() {
    _budgets = _budgetService.getAllBudgets();
    notifyListeners();
  }

  /// Forgets the signed-out account's budgets without touching storage.
  void clear() {
    _budgets = [];
    notifyListeners();
  }

  /// Returns the budget for [monthKey], or null if none has been saved.
  Budget? getBudgetForMonth(String monthKey) {
    for (final budget in _budgets) {
      if (budget.month == monthKey) return budget;
    }
    return null;
  }

  /// Returns the budget for the current calendar month, if set.
  Budget? get currentMonthBudget => getBudgetForMonth(currentMonthKey);

  /// Returns the total budget across the selected period (1x for month, 3x fallback).
  double totalBudgetForPeriod(String period, {DateTime? now}) {
    final current = now ?? DateTime.now();
    switch (period) {
      case 'Last month':
        final lastMonth = DateTime(current.year, current.month - 1, 1);
        return getBudgetForMonth(monthKeyFor(lastMonth))?.totalBudget ?? 0.0;
      case 'Last 3 months':
        var sum = 0.0;
        for (var i = 0; i < 3; i++) {
          final target = DateTime(current.year, current.month - i, 1);
          sum += getBudgetForMonth(monthKeyFor(target))?.totalBudget ?? 0.0;
        }
        return sum;
      case 'This month':
      default:
        return getBudgetForMonth(monthKeyFor(current))?.totalBudget ?? 0.0;
    }
  }

  /// Returns the budgeted amount for [categoryName] in [monthKey].
  double categoryLimit(String monthKey, String categoryName) {
    final budget = getBudgetForMonth(monthKey);
    if (budget == null) return 0.0;
    for (final cat in budget.categories) {
      if (cat.name.toLowerCase() == categoryName.trim().toLowerCase()) {
        return cat.amount;
      }
    }
    return 0.0;
  }

  /// Budgets repeat: when the current month has none yet, copies the most
  /// recent earlier month's, so a new month starts with the same plan
  /// instead of "No budget set". The copy is saved like any budget, so it
  /// can be edited and is backed up. [now] is for tests.
  Future<void> carryOverToCurrentMonth({DateTime? now}) async {
    final key = monthKeyFor(now ?? DateTime.now());
    if (getBudgetForMonth(key) != null) return;
    // Keys are YYYY-MM, so string order is date order.
    final earlier = _budgets.where((b) => b.month.compareTo(key) < 0).toList()
      ..sort((a, b) => b.month.compareTo(a.month));
    if (earlier.isEmpty) return;
    final latest = earlier.first;
    await saveBudget(
      monthKey: key,
      totalBudget: latest.totalBudget,
      categories: latest.categories,
    );
  }

  /// Creates or updates a monthly budget with category allocations.
  Future<void> saveBudget({
    required String monthKey,
    required double totalBudget,
    required List<BudgetCategory> categories,
    double totalExpenses = 0.0,
  }) async {
    final existing = getBudgetForMonth(monthKey);
    final budget = Budget(
      id: existing?.id ?? monthKey,
      month: monthKey,
      totalBudget: totalBudget,
      totalExpenses: existing?.totalExpenses ?? totalExpenses,
      categories: categories,
    );
    await _budgetService.updateBudget(budget);
    loadBudgets();
  }
}
