import 'package:expenzo/models/budget_model.dart';
import 'package:expenzo/models/expense_model.dart';
import 'package:expenzo/models/spending_insights.dart';
import 'package:flutter_test/flutter_test.dart';

Expense _expense(String id, double amount, DateTime date, ExpenseCategory c) =>
    Expense(id: id, category: c, amount: amount, date: date);

void main() {
  final expenses = [
    _expense('a', 40, DateTime(2026, 12, 3), ExpenseCategory.food),
    _expense('b', 60, DateTime(2026, 12, 3), ExpenseCategory.bills),
    _expense('c', 25, DateTime(2026, 12, 10), ExpenseCategory.food),
    _expense('d', 100, DateTime(2026, 11, 5), ExpenseCategory.shopping),
  ];
  const budgets = [
    Budget(
      id: '2026-12',
      month: '2026-12',
      totalBudget: 500,
      totalExpenses: 0,
      categories: [],
    ),
  ];

  test('summarizes a month against its budget and the previous month', () {
    final insights = SpendingInsights.forMonth(
      month: DateTime(2026, 12),
      expenses: expenses,
      budgets: budgets,
    );

    expect(insights.totalSpent, 125);
    expect(insights.transactionCount, 3);
    expect(insights.highestDay, DateTime(2026, 12, 3));
    expect(insights.highestDayAmount, 100);
    expect(insights.topCategory, ExpenseCategory.food);
    expect(insights.changeFromPreviousMonth, closeTo(0.25, 1e-9));
    expect(insights.budgetUsed, closeTo(0.25, 1e-9));
    expect(insights.savingsRatio, closeTo(0.75, 1e-9));
    expect(insights.isOnTrack, isTrue);
  });

  test('handles a month without expenses or budget', () {
    final insights = SpendingInsights.forMonth(
      month: DateTime(2026, 10),
      expenses: expenses,
      budgets: budgets,
    );
    expect(insights.totalSpent, 0);
    expect(insights.topCategory, isNull);
    expect(insights.changeFromPreviousMonth, isNull);
    expect(insights.budgetUsed, isNull);
  });

  test('monthlySeries lists months oldest first with budgets', () {
    final series = SpendingInsights.monthlySeries(
      expenses: expenses,
      budgets: budgets,
      lastMonth: DateTime(2026, 12),
      count: 3,
    );
    expect(series.map((m) => m.month.month), [10, 11, 12]);
    expect(series.map((m) => m.spent), [0, 100, 125]);
    expect(series.last.budget, 500);
  });

  test('cumulativeDaily stops at today for the current month', () {
    final daily = SpendingInsights.cumulativeDaily(
      expenses: expenses,
      month: DateTime(2026, 12),
      now: DateTime(2026, 12, 11),
    );
    expect(daily.length, 11);
    expect(daily[2], 100);
    expect(daily.last, 125);
  });
}
