import 'package:expenzo/utils/logger.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/adapters/budget_adapter.dart';
import '../models/adapters/expense_adapter.dart';
import '../models/adapters/reminder_adapter.dart';
import '../models/adapters/transaction_adapter.dart';

/// Owns every Hive box the app uses.
///
/// Data is split into two scopes:
/// * **Device scope** – boxes shared by every account on the device, such as
///   [accountsBox] used by the offline auth backend.
/// * **User scope** – one set of boxes per signed-in account (expenses,
///   budgets, transactions, reminders, settings). Box names are suffixed with
///   the account id, so two accounts on one phone never see each other's
///   data. [openUserScope] / [closeUserScope] switch between accounts.
class HiveService {
  static HiveService? _instance;
  static HiveService get instance => _instance ??= HiveService._();

  HiveService._();

  // Device-scoped box names.
  /// Accounts created by the offline auth backend.
  static const String accountsBox = 'users';

  // User-scoped base names (suffixed with the account id on disk).
  static const String expensesBox = 'expenses';
  static const String budgetsBox = 'budgets';
  static const String transactionsBox = 'transactions';
  static const String remindersBox = 'reminders';
  static const String settingsBox = 'user_settings';

  static const List<String> _userBoxNames = [
    expensesBox,
    budgetsBox,
    transactionsBox,
    remindersBox,
    settingsBox,
  ];

  /// Boxes earlier builds opened but never used; removed during migration.
  static const List<String> _obsoleteBoxNames = ['offline_cache', 'categories'];

  /// Records which account inherited the pre-1.0 single-user boxes.
  static const String _legacyOwnerKey = '__legacy_data_owner__';

  /// Id of the account whose boxes are open, or `null` when signed out.
  String? _scope;
  String? get currentScope => _scope;
  bool get hasUserScope => _scope != null;

  /// Initializes Hive for Flutter, registers adapters and opens device boxes.
  static Future<void> initialize() async {
    await Hive.initFlutter();
    registerAdapters();
    await Hive.openBox(accountsBox);
    AppLogger.d('Hive initialized');
  }

  /// Registers every TypeAdapter. Safe to call more than once (tests).
  static void registerAdapters() {
    void register<T>(TypeAdapter<T> adapter) {
      if (!Hive.isAdapterRegistered(adapter.typeId)) {
        Hive.registerAdapter<T>(adapter);
      }
    }

    register(HiveExpenseAdapter());
    register(HiveBudgetAdapter());
    register(HiveBudgetCategoryAdapter());
    register(HiveTransactionAdapter());
    register(HiveReminderAdapter());
  }

  /// Opens the boxes of the account [uid], closing any previous account's.
  ///
  /// The first account to sign in after upgrading from a single-user build
  /// inherits the data stored in the old unscoped boxes.
  Future<void> openUserScope(String uid) async {
    final scope = _sanitize(uid);
    if (_scope == scope) return;
    await closeUserScope();

    for (final name in _userBoxNames) {
      await Hive.openBox(_scopedName(name, scope));
    }
    _scope = scope;
    await _migrateLegacyData(scope);
    AppLogger.d('Opened data for account $scope');
  }

  /// Closes the signed-in account's boxes. Data stays on disk.
  Future<void> closeUserScope() async {
    final scope = _scope;
    if (scope == null) return;
    _scope = null;
    for (final name in _userBoxNames) {
      final boxName = _scopedName(name, scope);
      if (Hive.isBoxOpen(boxName)) await Hive.box(boxName).close();
    }
  }

  /// Permanently erases the local data of account [uid] (account deletion).
  ///
  /// Works whether or not that account's boxes are currently open, because
  /// the backend may already have signed the account out.
  Future<void> deleteUserScope(String uid) async {
    final scope = _sanitize(uid);
    if (_scope == scope) await closeUserScope();
    for (final name in _userBoxNames) {
      await Hive.deleteBoxFromDisk(_scopedName(name, scope));
    }
  }

  Box get accounts => Hive.box(accountsBox);
  Box get expenses => _userBox(expensesBox);
  Box get budgets => _userBox(budgetsBox);
  Box get transactions => _userBox(transactionsBox);
  Box get reminders => _userBox(remindersBox);
  Box get settings => _userBox(settingsBox);

  /// Empties the signed-in account's boxes (used by tests).
  Future<void> clearUserData() async {
    for (final name in _userBoxNames) {
      await _userBox(name).clear();
    }
  }

  Box _userBox(String name) {
    final scope = _scope;
    if (scope == null) {
      throw StateError('No account is signed in; "$name" is unavailable.');
    }
    return Hive.box(_scopedName(name, scope));
  }

  /// Moves data from the unscoped boxes of earlier builds into [scope], once.
  Future<void> _migrateLegacyData(String scope) async {
    final accounts = this.accounts;
    if (accounts.containsKey(_legacyOwnerKey)) return;

    var migrated = 0;
    for (final name in _userBoxNames) {
      if (!await Hive.boxExists(name)) continue;
      final legacy = await Hive.openBox(name);
      final target = Hive.box(_scopedName(name, scope));
      for (final key in legacy.keys) {
        if (!target.containsKey(key)) {
          await target.put(key, legacy.get(key));
          migrated++;
        }
      }
      await legacy.deleteFromDisk();
    }
    for (final name in _obsoleteBoxNames) {
      if (await Hive.boxExists(name)) await Hive.deleteBoxFromDisk(name);
    }
    await accounts.put(_legacyOwnerKey, scope);
    if (migrated > 0) AppLogger.d('Migrated $migrated legacy records');
  }

  static String _scopedName(String name, String scope) => '${name}_$scope';

  /// Hive box names are case-insensitive and limited to simple characters.
  static String _sanitize(String uid) =>
      uid.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '_');

  /// Closes every open box.
  static Future<void> close() => Hive.close();
}
