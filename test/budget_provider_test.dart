import 'dart:io';

import 'package:expenzo/models/budget_model.dart';
import 'package:expenzo/provider/budget_provider.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;
  late BudgetProvider budgets;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('expenzo_budget_test_');
    Hive.init(tempDir.path);
    HiveService.registerAdapters();
    await Hive.openBox(HiveService.accountsBox);
    await HiveService.instance.openUserScope('alice');
    budgets = BudgetProvider()..loadBudgets();
  });

  tearDown(() async {
    await HiveService.instance.closeUserScope();
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  const food = BudgetCategory(
    name: 'Food',
    amount: 300,
    color: 0xff0000ff,
    icon: 'food.svg',
  );

  test('a new month starts with the latest earlier budget', () async {
    await budgets.saveBudget(
      monthKey: '2026-11',
      totalBudget: 1000,
      categories: const [],
    );
    await budgets.saveBudget(
      monthKey: '2026-12',
      totalBudget: 1500,
      categories: const [food],
    );

    await budgets.carryOverToCurrentMonth(now: DateTime(2027, 1, 1));

    final january = budgets.getBudgetForMonth('2027-01');
    expect(january?.totalBudget, 1500);
    expect(january?.categories.single.amount, 300);
    // Stored, so it survives a restart and is backed up like any budget.
    expect(
      (BudgetProvider()..loadBudgets()).getBudgetForMonth('2027-01'),
      isNotNull,
    );
  });

  test('a month that already has a budget keeps it', () async {
    await budgets.saveBudget(
      monthKey: '2026-12',
      totalBudget: 1500,
      categories: const [],
    );
    await budgets.saveBudget(
      monthKey: '2027-01',
      totalBudget: 900,
      categories: const [],
    );

    await budgets.carryOverToCurrentMonth(now: DateTime(2027, 1, 15));

    expect(budgets.getBudgetForMonth('2027-01')?.totalBudget, 900);
  });

  test('with no earlier budget nothing is created', () async {
    await budgets.carryOverToCurrentMonth(now: DateTime(2027, 1, 1));
    expect(budgets.budgets, isEmpty);
  });
}
