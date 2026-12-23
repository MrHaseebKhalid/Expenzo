import 'package:expenzo/models/budget_model.dart';
import 'package:expenzo/models/expense_model.dart';

/// Spending and budget for one calendar month (a chart bar or point).
class MonthlySpending {
  final DateTime month;
  final double spent;
  final double budget;

  const MonthlySpending({
    required this.month,
    required this.spent,
    required this.budget,
  });
}

/// Figures shown on the Analytics screen for one month, computed from raw
/// expenses and budgets so the logic stays pure and unit-testable.
class SpendingInsights {
  final DateTime month;
  final double totalSpent;
  final double budget;
  final int transactionCount;

  /// Day with the highest total spending, and that total.
  final DateTime? highestDay;
  final double highestDayAmount;

  final ExpenseCategory? topCategory;

  /// Change in spending against the previous month (0.25 = 25% more), or
  /// `null` when the previous month has no spending to compare with.
  final double? changeFromPreviousMonth;

  const SpendingInsights({
    required this.month,
    required this.totalSpent,
    required this.budget,
    required this.transactionCount,
    required this.highestDay,
    required this.highestDayAmount,
    required this.topCategory,
    required this.changeFromPreviousMonth,
  });

  /// Share of the budget already spent (1.0 = all of it), or `null` without
  /// a budget.
  double? get budgetUsed => budget > 0 ? totalSpent / budget : null;

  /// Share of the budget left over (can be negative when overspent).
  double? get savingsRatio =>
      budget > 0 ? (budget - totalSpent) / budget : null;

  /// Positive when spending stays within budget.
  bool get isOnTrack => budget <= 0 || totalSpent <= budget;

  factory SpendingInsights.forMonth({
    required DateTime month,
    required List<Expense> expenses,
    required List<Budget> budgets,
  }) {
    final current = _inMonth(expenses, month);
    final previous = _inMonth(expenses, DateTime(month.year, month.month - 1));

    // Totals per day and per category in a single pass.
    final byDay = <DateTime, double>{};
    final byCategory = <ExpenseCategory, double>{};
    var total = 0.0;
    for (final expense in current) {
      final day = DateTime(
        expense.date.year,
        expense.date.month,
        expense.date.day,
      );
      byDay[day] = (byDay[day] ?? 0) + expense.amount;
      byCategory[expense.category] =
          (byCategory[expense.category] ?? 0) + expense.amount;
      total += expense.amount;
    }

    final busiestDay = byDay.entries.isEmpty
        ? null
        : byDay.entries.reduce((a, b) => b.value > a.value ? b : a);
    final topCategory = byCategory.entries.isEmpty
        ? null
        : byCategory.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    final previousTotal = previous.fold(0.0, (sum, e) => sum + e.amount);

    return SpendingInsights(
      month: DateTime(month.year, month.month),
      totalSpent: total,
      budget: budgetFor(budgets, month),
      transactionCount: current.length,
      highestDay: busiestDay?.key,
      highestDayAmount: busiestDay?.value ?? 0,
      topCategory: topCategory,
      changeFromPreviousMonth: previousTotal > 0
          ? (total - previousTotal) / previousTotal
          : null,
    );
  }

  /// The [count] months ending with [lastMonth], oldest first.
  static List<MonthlySpending> monthlySeries({
    required List<Expense> expenses,
    required List<Budget> budgets,
    required DateTime lastMonth,
    int count = 6,
  }) {
    return [
      for (var i = count - 1; i >= 0; i--)
        () {
          final month = DateTime(lastMonth.year, lastMonth.month - i);
          return MonthlySpending(
            month: month,
            spent: _inMonth(expenses, month).fold(0.0, (s, e) => s + e.amount),
            budget: budgetFor(budgets, month),
          );
        }(),
    ];
  }

  /// Running total of spending for each day of [month] up to today.
  static List<double> cumulativeDaily({
    required List<Expense> expenses,
    required DateTime month,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final isCurrentMonth =
        month.year == today.year && month.month == today.month;
    final lastDay = isCurrentMonth ? today.day : daysInMonth;

    final perDay = List<double>.filled(daysInMonth, 0);
    for (final expense in _inMonth(expenses, month)) {
      perDay[expense.date.day - 1] += expense.amount;
    }
    var running = 0.0;
    return [for (var day = 0; day < lastDay; day++) running += perDay[day]];
  }

  /// Total budget saved for [month] (`YYYY-MM`), or 0 when none was set.
  static double budgetFor(List<Budget> budgets, DateTime month) {
    final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    for (final budget in budgets) {
      if (budget.month == key) return budget.totalBudget;
    }
    return 0;
  }

  static List<Expense> _inMonth(List<Expense> expenses, DateTime month) {
    return expenses
        .where((e) => e.date.year == month.year && e.date.month == month.month)
        .toList();
  }
}
