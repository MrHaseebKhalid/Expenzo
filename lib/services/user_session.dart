import 'package:expenzo/models/app_user.dart';
import 'package:expenzo/provider/budget_provider.dart';
import 'package:expenzo/provider/expense_provider.dart';
import 'package:expenzo/provider/reminder_provider.dart';
import 'package:expenzo/provider/settings_provider.dart';
import 'package:expenzo/services/cloud_sync.dart';
import 'package:expenzo/services/hive_service.dart';

/// Connects the signed-in account to its local data.
///
/// [AuthProvider] calls [switchTo] whenever the account changes. Signing in
/// opens that account's Hive boxes and reloads every data provider; signing
/// out clears the providers and closes the boxes, so no screen can show the
/// previous account's records.
class UserSession {
  UserSession({
    required HiveService hive,
    required ExpenseProvider expenses,
    required BudgetProvider budgets,
    required ReminderProvider reminders,
    required SettingsProvider settings,
    CloudSync? cloudSync,
  }) : _hive = hive,
       _cloudSync = cloudSync,
       _expenses = expenses,
       _budgets = budgets,
       _reminders = reminders,
       _settings = settings;

  final HiveService _hive;
  final ExpenseProvider _expenses;
  final BudgetProvider _budgets;
  final ReminderProvider _reminders;
  final SettingsProvider _settings;

  /// Mirrors the account to the cloud; `null` without Firebase.
  final CloudSync? _cloudSync;

  /// Erases account [uid]'s cloud backup, just before the account itself
  /// is deleted (afterwards the security rules no longer allow it).
  Future<void> deleteCloudData(String uid) async {
    await _cloudSync?.deleteBackup(uid);
  }

  /// Erases account [uid]'s local data once the backend deleted it.
  Future<void> deleteAccountData(String uid) async {
    _expenses.clear();
    _budgets.clear();
    _reminders.clear();
    _settings.clear();
    await _hive.deleteUserScope(uid);
  }

  /// Loads [user]'s data, or unloads everything when [user] is `null`.
  Future<void> switchTo(AppUser? user) async {
    if (user == null) {
      // Flush pending uploads while the providers still hold the data.
      await _cloudSync?.detach();
      _expenses.clear();
      _budgets.clear();
      _reminders.clear();
      _settings.clear();
      await _hive.closeUserScope();
      return;
    }

    await _hive.openUserScope(user.uid);
    _expenses.loadData();
    _budgets.loadBudgets();
    _reminders.loadReminders();
    _settings.load();
    // Restores a backup when this device has no data for the account yet.
    await _cloudSync?.attach(user.uid);
    // After the restore, so a new phone in a new month also starts with
    // last month's budget.
    await _budgets.carryOverToCurrentMonth();
  }
}
