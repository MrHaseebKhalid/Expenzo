import 'dart:io';

import 'package:expenzo/models/expense_model.dart';
import 'package:expenzo/provider/budget_provider.dart';
import 'package:expenzo/provider/expense_provider.dart';
import 'package:expenzo/provider/reminder_provider.dart';
import 'package:expenzo/provider/settings_provider.dart';
import 'package:expenzo/repositories/cloud_backup_repository.dart';
import 'package:expenzo/services/cloud_sync.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

/// In-memory backup that records what was written.
class FakeBackup implements CloudBackupRepository {
  final CloudRecords stored = {};
  final List<CloudChanges> applied = [];

  /// While true, reads fail like a device with no connection.
  bool offline = false;

  @override
  Future<CloudRecords> fetchAll(String uid) async {
    if (offline) throw StateError('offline');
    return {
      for (final MapEntry(:key, :value) in stored.entries) key: {...value},
    };
  }

  @override
  Future<void> apply(
    String uid, {
    CloudRecords upserts = const {},
    Map<String, Set<String>> deletes = const {},
  }) async {
    applied.add(CloudChanges(upserts: upserts, deletes: deletes));
    for (final MapEntry(key: name, value: docs) in upserts.entries) {
      stored.putIfAbsent(name, () => {}).addAll(docs);
    }
    for (final MapEntry(key: name, value: ids) in deletes.entries) {
      stored[name]?.removeWhere((id, _) => ids.contains(id));
    }
  }

  @override
  Future<void> deleteAll(String uid) async => stored.clear();
}

void main() {
  late Directory tempDir;
  late FakeBackup backup;
  late ExpenseProvider expenses;
  late BudgetProvider budgets;
  late ReminderProvider reminders;
  late SettingsProvider settings;
  late CloudSync sync;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('expenzo_cloud_test_');
    Hive.init(tempDir.path);
    HiveService.registerAdapters();
    await Hive.openBox(HiveService.accountsBox);
    await HiveService.instance.openUserScope('alice');
    backup = FakeBackup();
    expenses = ExpenseProvider()..loadData();
    budgets = BudgetProvider()..loadBudgets();
    reminders = ReminderProvider()..loadReminders();
    settings = SettingsProvider()..load();
    sync = CloudSync(
      repository: backup,
      hive: HiveService.instance,
      expenses: expenses,
      budgets: budgets,
      reminders: reminders,
      settings: settings,
      debounce: Duration.zero,
      restoreRetryEvery: Duration.zero,
    );
  });

  tearDown(() async {
    await sync.detach();
    await HiveService.instance.closeUserScope();
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  Future<void> addLunch() => expenses.addExpense(
    title: 'Lunch',
    category: ExpenseCategory.food,
    amount: 12,
    date: DateTime(2026, 12, 1),
    paymentMethod: 'Cash',
  );

  // Lets the zero-length debounce timer and the upload run.
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  test('uploads only what changed since the last upload', () async {
    await sync.attach('alice');
    await settle();
    backup.applied.clear();

    await addLunch();
    await settle();
    expect(backup.applied, hasLength(1));
    expect(backup.applied.single.upserts.keys, {'expenses', 'transactions'});

    final id = expenses.transactions.single.id;
    await expenses.deleteExpense(id);
    await settle();
    expect(backup.applied.last.deletes, {
      'expenses': {id},
      'transactions': {id},
    });
    expect(backup.stored['expenses'], isEmpty);
  });

  test('a device with no data restores the backup at sign-in', () async {
    await sync.attach('alice');
    await addLunch();
    await sync.detach();
    final uploaded = Map.of(backup.stored);

    // Same account on a fresh install: wipe local data, then sign in again.
    await HiveService.instance.deleteUserScope('alice');
    await HiveService.instance.openUserScope('alice');
    expenses.loadData();
    budgets.loadBudgets();
    reminders.loadReminders();
    settings.load();
    expect(expenses.expenses, isEmpty);

    await sync.attach('alice');
    expect(expenses.expenses.single.amount, 12);
    expect(expenses.transactions.single.title, 'Lunch');
    expect(backup.stored, uploaded);
  });

  /// Wipes this device's copy of the account, like a fresh install.
  Future<void> freshInstall() async {
    await HiveService.instance.deleteUserScope('alice');
    await HiveService.instance.openUserScope('alice');
    expenses.loadData();
    budgets.loadBudgets();
    reminders.loadReminders();
    settings.load();
  }

  Future<void> addCoffee() => expenses.addExpense(
    title: 'Coffee',
    category: ExpenseCategory.food,
    amount: 3,
    date: DateTime(2026, 12, 2),
    paymentMethod: 'Cash',
  );

  Set<String> localTitles() => {for (final t in expenses.transactions) t.title};
  Set<String?> backedUpTitles() => {
    for (final t in backup.stored['transactions']!.values)
      t['title'] as String?,
  };

  test('an offline sign-in restores the backup once back online', () async {
    await sync.attach('alice');
    await addLunch();
    await sync.detach();

    // New phone, no connection at sign-in: nothing can be restored yet, and
    // nothing is uploaded, so the backup isn't overwritten.
    await freshInstall();
    backup.offline = true;
    await sync.attach('alice');
    await addCoffee();
    await settle();
    expect(backedUpTitles(), {'Lunch'});

    // Back online: the next change pulls the backup in and uploads the
    // offline expenses, so both ends hold everything.
    backup.offline = false;
    await expenses.addExpense(
      title: 'Bus',
      category: ExpenseCategory.transport,
      amount: 2,
      date: DateTime(2026, 12, 3),
      paymentMethod: 'Cash',
    );
    await settle();
    await settle();
    expect(localTitles(), {'Lunch', 'Coffee', 'Bus'});
    expect(backedUpTitles(), {'Lunch', 'Coffee', 'Bus'});
  });

  test('a restore that failed is retried on the next start', () async {
    await sync.attach('alice');
    await addLunch();
    await sync.detach();

    await freshInstall();
    backup.offline = true;
    await sync.attach('alice');
    await addCoffee();
    await sync.detach();

    // Next app start, online, with local data now present.
    backup.offline = false;
    await sync.attach('alice');
    await settle();
    expect(localTitles(), {'Lunch', 'Coffee'});
    expect(backedUpTitles(), {'Lunch', 'Coffee'});
  });

  test('signing out never deletes the backup', () async {
    await sync.attach('alice');
    await addLunch();
    await sync.detach();
    expenses.clear();
    budgets.clear();
    reminders.clear();
    settings.clear();
    await settle();

    expect(backup.stored['expenses'], hasLength(1));
  });

  test('diff reports new, changed and removed records', () {
    final baseline = CloudSync.fingerprints({
      'expenses': {
        'a': {'amount': 1},
        'b': {'amount': 2},
      },
    });
    final changes = CloudSync.diff(baseline, {
      'expenses': {
        'a': {'amount': 1},
        'b': {'amount': 3},
        'c': {'amount': 4},
      },
    });
    expect(changes.upserts['expenses']!.keys, {'b', 'c'});
    expect(changes.deletes, isEmpty);

    final removal = CloudSync.diff(baseline, {'expenses': {}});
    expect(removal.deletes, {
      'expenses': {'a', 'b'},
    });
  });
}
