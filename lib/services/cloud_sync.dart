import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/models/budget_model.dart';
import 'package:expenzo/models/expense_model.dart';
import 'package:expenzo/models/reminder_model.dart';
import 'package:expenzo/models/transaction_model.dart';
import 'package:expenzo/provider/budget_provider.dart';
import 'package:expenzo/provider/expense_provider.dart';
import 'package:expenzo/provider/reminder_provider.dart';
import 'package:expenzo/provider/settings_provider.dart';
import 'package:expenzo/repositories/cloud_backup_repository.dart';
import 'package:expenzo/services/budget_service.dart';
import 'package:expenzo/services/expense_service.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:expenzo/services/reminder_service.dart';
import 'package:expenzo/services/transaction_service.dart';
import 'package:expenzo/utils/logger.dart';
import 'package:flutter/foundation.dart';

/// Mirrors the signed-in account's data to a [CloudBackupRepository].
///
/// - On sign-in, a device with no local data restores the account's backup,
///   so a reinstall or a new phone picks up where the user left off.
/// - Afterwards every change is diffed against what was last uploaded and
///   only the changed records are written, a few seconds after the change.
///
/// The fingerprints of uploaded records are kept in the account's settings
/// box, so changes made while the app was closed or offline are uploaded on
/// the next start.
///
/// If the backup can't be read at sign-in (no connection), uploads wait and
/// the restore is retried on the next change and on every start until it
/// succeeds. It then merges: records only in the backup are added, and the
/// device's own records are uploaded, so nothing from either side is lost.
class CloudSync {
  CloudSync({
    required CloudBackupRepository repository,
    required HiveService hive,
    required ExpenseProvider expenses,
    required BudgetProvider budgets,
    required ReminderProvider reminders,
    required SettingsProvider settings,
    this.debounce = const Duration(seconds: 3),
    this.restoreTimeout = const Duration(seconds: 10),
    this.restoreRetryEvery = const Duration(seconds: 15),
  }) : _repository = repository,
       _hive = hive,
       _expenses = expenses,
       _budgets = budgets,
       _reminders = reminders,
       _settings = settings;

  final CloudBackupRepository _repository;
  final HiveService _hive;
  final ExpenseProvider _expenses;
  final BudgetProvider _budgets;
  final ReminderProvider _reminders;
  final SettingsProvider _settings;

  /// How long to wait after the last change before uploading.
  final Duration debounce;

  /// How long sign-in may wait for a backup before carrying on without it.
  final Duration restoreTimeout;

  /// Minimum gap between retries of a restore that failed.
  final Duration restoreRetryEvery;

  static const String expensesCollection = 'expenses';
  static const String transactionsCollection = 'transactions';
  static const String budgetsCollection = 'budgets';
  static const String remindersCollection = 'reminders';
  static const String settingsCollection = 'settings';

  /// Every collection in a backup, for restore and deletion.
  static const List<String> collections = [
    expensesCollection,
    transactionsCollection,
    budgetsCollection,
    remindersCollection,
    settingsCollection,
  ];

  /// Settings are one record in their own collection.
  static const String _settingsDocId = 'app';
  static const String _baselineKey = 'cloud_sync_baseline';

  /// Set while a restore is owed, so it is retried after an app restart.
  static const String _restorePendingKey = 'cloud_sync_restore_pending';

  String? _uid;
  Timer? _timer;

  /// Set when the backup couldn't be checked at sign-in (offline). Uploading
  /// then could overwrite the backup's settings with this device's defaults,
  /// so changes wait for the next start, which tries again.
  bool _uploadsPaused = false;
  DateTime? _lastRestoreAttempt;
  Future<void> _lastUpload = Future.value();

  /// Fingerprints of what the cloud holds: collection → id → hash.
  Map<String, Map<String, String>> _baseline = {};

  /// Starts mirroring account [uid], whose local data is already loaded.
  Future<void> attach(String uid) async {
    await detach();
    _uid = uid;
    _uploadsPaused = false;

    final restoreOwed = _hive.settings.get(_restorePendingKey) == true;
    if (_localIsEmpty || restoreOwed) {
      await _restore(uid);
    } else {
      _baseline = _readBaseline();
    }

    for (final source in _sources) {
      source.addListener(_scheduleUpload);
    }
    // Upload anything changed while the app was closed or offline.
    _scheduleUpload();
  }

  /// Uploads pending changes and stops mirroring (sign-out). Must run while
  /// the providers still hold the account's data, or the diff would read
  /// the cleared providers as "everything was deleted".
  Future<void> detach() async {
    if (_uid == null) return;
    for (final source in _sources) {
      source.removeListener(_scheduleUpload);
    }
    if (_timer?.isActive ?? false) {
      _timer!.cancel();
      await _upload();
    }
    await _lastUpload;
    _timer = null;
    _uid = null;
    _baseline = {};
  }

  /// Stops mirroring and erases [uid]'s backup (account deletion).
  Future<void> deleteBackup(String uid) async {
    if (_uid == uid) {
      for (final source in _sources) {
        source.removeListener(_scheduleUpload);
      }
      _timer?.cancel();
      _uid = null;
      _baseline = {};
    }
    await _repository.deleteAll(uid);
  }

  List<Listenable> get _sources => [_expenses, _budgets, _reminders, _settings];

  bool get _localIsEmpty =>
      _expenses.expenses.isEmpty &&
      _expenses.transactions.isEmpty &&
      _budgets.budgets.isEmpty &&
      _reminders.reminders.isEmpty;

  void _scheduleUpload() {
    _timer?.cancel();
    _timer = Timer(debounce, () {
      _lastUpload = _lastUpload.then((_) => _upload());
    });
  }

  Future<void> _upload() async {
    final uid = _uid;
    if (uid == null) return;
    if (_uploadsPaused) {
      // The backup hasn't been read yet; try again, at most so often.
      final last = _lastRestoreAttempt;
      if (last != null && DateTime.now().difference(last) < restoreRetryEvery) {
        return;
      }
      await _restore(uid);
      if (_uploadsPaused || _uid != uid) return;
    }
    try {
      final current = localRecords();
      final changes = diff(_baseline, current);
      if (changes.isEmpty) return;
      await _repository.apply(
        uid,
        upserts: changes.upserts,
        deletes: changes.deletes,
      );
      _baseline = fingerprints(current);
      await _hive.settings.put(_baselineKey, _baseline);
      AppLogger.d('Cloud backup: ${changes.count} change(s) uploaded');
    } catch (error, stack) {
      // The baseline is unchanged, so the next change retries these too.
      AppLogger.e('Cloud backup upload failed', error, stack);
    }
  }

  /// Pulls in the backup of [uid]. Records the device already has are kept
  /// (they're uploaded afterwards); everything else is added. On failure,
  /// uploads pause and the restore is marked as owed.
  Future<void> _restore(String uid) async {
    _lastRestoreAttempt = DateTime.now();
    try {
      final remote = await _repository.fetchAll(uid).timeout(restoreTimeout);
      if (_uid != uid) return; // signed out meanwhile

      final local = localRecords();
      bool isNew(String collection, String id) =>
          !(local[collection]?.containsKey(id) ?? false);
      Iterable<MapEntry<String, Map<String, dynamic>>> incoming(
        String collection,
      ) => (remote[collection] ?? const <String, Map<String, dynamic>>{})
          .entries
          .where((entry) => isNew(collection, entry.key));

      for (final entry in incoming(expensesCollection)) {
        await ExpenseService.instance.addExpense(Expense.fromJson(entry.value));
      }
      for (final entry in incoming(transactionsCollection)) {
        await TransactionService.instance.addTransaction(
          Transaction.fromJson(entry.value),
        );
      }
      for (final entry in incoming(budgetsCollection)) {
        await BudgetService.instance.addBudget(Budget.fromJson(entry.value));
      }
      for (final entry in incoming(remindersCollection)) {
        await ReminderService.instance.addReminder(
          Reminder.fromJson(entry.value),
        );
      }
      // The account's settings follow it to every device.
      final settings = remote[settingsCollection]?[_settingsDocId];
      if (settings != null) {
        await _settings.update((_) => AppSettings.fromMap(settings));
      }

      _expenses.loadData();
      _budgets.loadBudgets();
      _reminders.loadReminders();
      // The cloud holds exactly `remote`; the next diff uploads whatever
      // this device has on top of it.
      _baseline = fingerprints(remote);
      await _hive.settings.put(_baselineKey, _baseline);
      await _hive.settings.delete(_restorePendingKey);
      _uploadsPaused = false;
      AppLogger.d('Cloud backup restored');
    } catch (error, stack) {
      AppLogger.e('Cloud backup restore skipped', error, stack);
      _baseline = {};
      _uploadsPaused = true;
      await _hive.settings.put(_restorePendingKey, true);
    }
  }

  /// The account's local data in backup form.
  @visibleForTesting
  CloudRecords localRecords() => {
    expensesCollection: {for (final e in _expenses.expenses) e.id: e.toJson()},
    transactionsCollection: {
      for (final t in _expenses.transactions) t.id: t.toJson(),
    },
    budgetsCollection: {for (final b in _budgets.budgets) b.id: b.toJson()},
    remindersCollection: {
      for (final r in _reminders.reminders) r.id: r.toJson(),
    },
    settingsCollection: {_settingsDocId: _settings.settings.toMap()},
  };

  Map<String, Map<String, String>> _readBaseline() {
    final stored = _hive.settings.get(_baselineKey);
    if (stored is! Map) return {};
    return {
      for (final MapEntry(:key, :value) in stored.entries)
        if (value is Map)
          key as String: {
            for (final MapEntry(key: id, value: hash) in value.entries)
              id as String: hash as String,
          },
    };
  }

  /// Fingerprint of every record, to spot changes without keeping copies.
  static Map<String, Map<String, String>> fingerprints(CloudRecords records) =>
      {
        for (final MapEntry(key: name, value: docs) in records.entries)
          name: {
            for (final MapEntry(key: id, value: data) in docs.entries)
              id: sha1.convert(utf8.encode(jsonEncode(data))).toString(),
          },
      };

  /// What must be written for the cloud to match [current], given that it
  /// currently holds the records fingerprinted in [baseline].
  static CloudChanges diff(
    Map<String, Map<String, String>> baseline,
    CloudRecords current,
  ) {
    final now = fingerprints(current);
    final upserts = <String, Map<String, Map<String, dynamic>>>{};
    final deletes = <String, Set<String>>{};

    for (final MapEntry(key: name, value: docs) in current.entries) {
      final known = baseline[name] ?? const {};
      final changed = {
        for (final MapEntry(key: id, value: data) in docs.entries)
          if (known[id] != now[name]![id]) id: data,
      };
      if (changed.isNotEmpty) upserts[name] = changed;
    }
    for (final MapEntry(key: name, value: known) in baseline.entries) {
      final present = current[name] ?? const {};
      final removed = known.keys.where((id) => !present.containsKey(id));
      if (removed.isNotEmpty) deletes[name] = removed.toSet();
    }
    return CloudChanges(upserts: upserts, deletes: deletes);
  }
}

/// Records to write and delete to bring the cloud copy up to date.
class CloudChanges {
  const CloudChanges({required this.upserts, required this.deletes});

  final CloudRecords upserts;
  final Map<String, Set<String>> deletes;

  int get count =>
      upserts.values.fold(0, (n, docs) => n + docs.length) +
      deletes.values.fold(0, (n, ids) => n + ids.length);

  bool get isEmpty => count == 0;
}
