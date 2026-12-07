import 'dart:io';

import 'package:expenzo/models/adapters/budget_adapter.dart';
import 'package:expenzo/models/adapters/expense_adapter.dart';
import 'package:expenzo/models/adapters/reminder_adapter.dart';
import 'package:expenzo/models/adapters/transaction_adapter.dart';
import 'package:expenzo/models/budget_model.dart';
import 'package:expenzo/models/expense_model.dart';
import 'package:expenzo/models/reminder_model.dart';
import 'package:expenzo/provider/budget_provider.dart';
import 'package:expenzo/provider/expense_provider.dart';
import 'package:expenzo/provider/reminder_provider.dart';
import 'package:expenzo/services/budget_service.dart';
import 'package:expenzo/services/expense_service.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:expenzo/services/reminder_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = Directory.systemTemp.createTempSync('expenzo_hive_test_');
    Hive.init(tempDir.path);
    Hive.registerAdapter(HiveExpenseAdapter());
    Hive.registerAdapter(HiveBudgetAdapter());
    Hive.registerAdapter(HiveBudgetCategoryAdapter());
    Hive.registerAdapter(HiveTransactionAdapter());
    Hive.registerAdapter(HiveReminderAdapter());

    await Hive.openBox(HiveService.expensesBox);
    await Hive.openBox(HiveService.budgetsBox);
    await Hive.openBox(HiveService.userSettingsBox);
    await Hive.openBox(HiveService.offlineCacheBox);
    await Hive.openBox(HiveService.transactionsBox);
    await Hive.openBox(HiveService.categoriesBox);
    await Hive.openBox(HiveService.remindersBox);
    await Hive.openBox(HiveService.usersBox);
  });

  setUp(() async {
    await HiveService.instance.clearAllBoxes();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('ExpenseService & ExpenseProvider', () {
    test('includes expenses at exact start of month boundary', () async {
      final firstOfMonth = DateTime(2026, 12, 1, 0, 0, 0);
      await ExpenseService.instance.addExpense(
        Expense(
          id: 'exp-1',
          category: ExpenseCategory.food,
          amount: 42.5,
          date: firstOfMonth,
          description: 'Groceries',
        ),
      );

      final results = ExpenseService.instance.getExpensesByMonth(2026, 12);
      expect(results.length, 1);
      expect(results.first.amount, 42.5);
    });

    test('addExpense persists Expense + matching Transaction and updates totals', () async {
      final provider = ExpenseProvider()..loadData();
      final now = DateTime.now();

      await provider.addExpense(
        title: 'Electricity Bill',
        category: ExpenseCategory.bills,
        amount: 120.0,
        date: now,
        paymentMethod: 'Card',
        description: 'December bill',
      );

      expect(provider.expenses.length, 1);
      expect(provider.transactions.length, 1);
      expect(provider.transactions.first.title, 'Electricity Bill');
      expect(provider.totalExpensesForPeriod('This month', now: now), 120.0);
      expect(provider.donutSegmentsForPeriod('This month', now: now).length, 1);

      await provider.deleteExpense(provider.expenses.first.id);
      expect(provider.expenses, isEmpty);
      expect(provider.transactions, isEmpty);
    });
  });

  group('BudgetService & BudgetProvider', () {
    test('getBudgetByMonth returns null when requested month has no budget', () async {
      await BudgetService.instance.addBudget(
        const Budget(
          id: '2026-11',
          month: '2026-11',
          totalBudget: 2500,
          totalExpenses: 0,
          categories: [],
        ),
      );

      expect(BudgetService.instance.getBudgetByMonth('2026-12'), isNull);
      expect(BudgetService.instance.getBudgetByMonth('2026-11')?.totalBudget, 2500);
    });

    test('saveBudget persists monthly total and category limits', () async {
      final provider = BudgetProvider()..loadBudgets();
      await provider.saveBudget(
        monthKey: '2026-12',
        totalBudget: 3000,
        categories: const [
          BudgetCategory(name: 'Food', amount: 600, color: 0xFF0F66EF, icon: ''),
        ],
      );

      expect(provider.getBudgetForMonth('2026-12')?.totalBudget, 3000);
      expect(provider.categoryLimit('2026-12', 'Food'), 600);
      expect(provider.categoryLimit('2026-12', 'Bills'), 0);
    });
  });

  group('ReminderProvider', () {
    test('adds, toggles completion, and deletes reminders in Hive', () async {
      final provider = ReminderProvider()..loadReminders();
      final tomorrow = DateTime.now().add(const Duration(days: 1));

      await provider.addReminder(
        title: 'Internet Bill',
        finalDate: tomorrow,
        category: 'Bills',
        amount: 60,
      );

      expect(provider.reminders.length, 1);
      final saved = provider.reminders.first;
      expect(saved.status, ReminderStatus.pending);
      expect(saved.isChecked, isFalse);

      await provider.toggleReminder(saved.id);
      expect(provider.reminders.first.isChecked, isTrue);
      expect(provider.reminders.first.status, ReminderStatus.completed);

      await provider.deleteReminder(saved.id);
      expect(provider.reminders, isEmpty);
      expect(ReminderService.instance.getAllReminders(), isEmpty);
    });
  });
}
