import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/services/budget_alerts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const limits = {'': 1000.0, 'Food': 200.0, 'Bills': 0.0};

  test('reports budgets that cross the threshold', () {
    final found = BudgetAlertService.crossings(
      limits: limits,
      before: {'': 500, 'Food': 170},
      after: {'': 530, 'Food': 200},
      threshold: 0.9,
    );
    expect(found.map((c) => c.category), ['Food']);
    expect(found.single.ratio, 1);
  });

  test('stays quiet when spending was already past the threshold', () {
    final found = BudgetAlertService.crossings(
      limits: limits,
      before: {'': 950, 'Food': 190},
      after: {'': 980, 'Food': 220},
      threshold: 0.9,
    );
    expect(found, isEmpty);
  });

  test('ignores categories without a budget', () {
    final found = BudgetAlertService.crossings(
      limits: limits,
      before: {'Bills': 0},
      after: {'Bills': 50},
      threshold: 0.75,
    );
    expect(found, isEmpty);
  });

  test('messages name the budget and the amounts', () {
    const total = BudgetCrossing(category: null, limit: 1000, spent: 905);
    expect(
      BudgetAlertService.titleFor(total),
      "You've used 90% of your monthly budget",
    );
    const food = BudgetCrossing(category: 'Food', limit: 200, spent: 230);
    expect(
      BudgetAlertService.titleFor(food),
      "You've gone over your Food budget",
    );
    expect(
      BudgetAlertService.bodyFor(food, AppCurrency.usd),
      '\$230 of \$200 spent this month.',
    );
  });
}
