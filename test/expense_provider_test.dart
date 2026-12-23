import 'dart:io';

import 'package:expenzo/models/expense_model.dart';
import 'package:expenzo/provider/expense_provider.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;
  late ExpenseProvider provider;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('expenzo_expense_test_');
    Hive.init(tempDir.path);
    HiveService.registerAdapters();
    await Hive.openBox(HiveService.accountsBox);
    await HiveService.instance.openUserScope('alice');
    provider = ExpenseProvider()..loadData();
  });

  tearDown(() async {
    await HiveService.instance.closeUserScope();
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  Future<String> addLunch() async {
    await provider.addExpense(
      title: 'Lunch',
      category: ExpenseCategory.food,
      amount: 12,
      date: DateTime.now(),
      paymentMethod: 'Cash',
      description: 'With team',
    );
    return provider.transactions.single.id;
  }

  test('updateExpense rewrites the expense and its transaction', () async {
    final id = await addLunch();

    await provider.updateExpense(
      id: id,
      title: 'Taxi',
      category: ExpenseCategory.transport,
      amount: 30,
      date: DateTime.now(),
      paymentMethod: 'Card',
    );

    final tx = provider.transactionById(id)!;
    expect(tx.title, 'Taxi');
    expect(tx.category, 'Transport');
    expect(tx.paymentMethod, 'Card');
    expect(tx.description, isNull);
    expect(provider.expenses.single.amount, 30);
    expect(provider.expenses.single.category, ExpenseCategory.transport);
  });

  test('deleteExpense can be undone with restoreExpense', () async {
    final id = await addLunch();

    final removed = await provider.deleteExpense(id);
    expect(provider.expenses, isEmpty);
    expect(provider.transactions, isEmpty);

    await provider.restoreExpense(removed);
    expect(provider.transactionById(id)?.title, 'Lunch');
    expect(provider.expenses.single.id, id);
  });

  test(
    'transactionsForCategory filters by category within the period',
    () async {
      await addLunch();
      await provider.addExpense(
        title: 'Bus',
        category: ExpenseCategory.transport,
        amount: 2,
        date: DateTime.now(),
        paymentMethod: 'Cash',
      );

      final food = provider.transactionsForCategory(
        ExpenseCategory.food,
        'This month',
      );
      expect(food.map((t) => t.title), ['Lunch']);
    },
  );
}
