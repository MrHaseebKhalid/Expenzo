import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/models/expense_model.dart';
import 'package:expenzo/provider/budget_provider.dart';
import 'package:expenzo/provider/expense_provider.dart';
import 'package:expenzo/provider/settings_provider.dart';
import 'package:expenzo/services/notification_service.dart';

/// A monthly budget (total or one category) that an expense pushed past the
/// user's alert threshold.
class BudgetCrossing {
  const BudgetCrossing({
    required this.category,
    required this.limit,
    required this.spent,
  });

  /// Category name, or `null` for the month's total budget.
  final String? category;
  final double limit;
  final double spent;

  double get ratio => spent / limit;
}

/// Warns, with a notification, when adding or editing an expense uses up
/// more of a monthly budget than the threshold chosen in Notifications.
///
/// It compares spending before and after the change, so the alert fires
/// once, at the moment the threshold is crossed, and never for spending
/// that was already over it.
class BudgetAlertService {
  BudgetAlertService({
    required NotificationService notifications,
    required ExpenseProvider expenses,
    required BudgetProvider budgets,
    required SettingsProvider settings,
  }) : _notifications = notifications,
       _expenses = expenses,
       _budgets = budgets,
       _settings = settings;

  final NotificationService _notifications;
  final ExpenseProvider _expenses;
  final BudgetProvider _budgets;
  final SettingsProvider _settings;

  /// Key for the month's total budget in spending and limit maps.
  static const String _totalKey = '';

  /// Runs [change] (saving an expense dated in [month]) and alerts about any
  /// budget it pushed past the threshold. Returns those budgets.
  Future<List<BudgetCrossing>> guard(
    DateTime month,
    Future<void> Function() change,
  ) async {
    final before = _spending(month);
    await change();

    final settings = _settings.settings;
    final threshold = settings.budgetAlert.threshold;
    final budget = _budgets.getBudgetForMonth(
      BudgetProvider.monthKeyFor(month),
    );
    if (!settings.notificationsEnabled || threshold == null || budget == null) {
      return const [];
    }

    final limits = {
      _totalKey: budget.totalBudget,
      for (final category in budget.categories) category.name: category.amount,
    };
    final found = crossings(
      limits: limits,
      before: before,
      after: _spending(month),
      threshold: threshold,
    );
    for (final crossing in found) {
      await _notifications.showNow(
        id: _notificationIdFor(crossing),
        title: titleFor(crossing),
        body: bodyFor(crossing, settings.currency),
      );
    }
    return found;
  }

  /// Budgets whose spending went from below `threshold × limit` to at or
  /// above it. Budgets of zero are treated as "no budget".
  static List<BudgetCrossing> crossings({
    required Map<String, double> limits,
    required Map<String, double> before,
    required Map<String, double> after,
    required double threshold,
  }) {
    return [
      for (final MapEntry(key: name, value: limit) in limits.entries)
        if (limit > 0 &&
            (before[name] ?? 0) < limit * threshold &&
            (after[name] ?? 0) >= limit * threshold)
          BudgetCrossing(
            category: name == _totalKey ? null : name,
            limit: limit,
            spent: after[name] ?? 0,
          ),
    ];
  }

  static String titleFor(BudgetCrossing crossing) {
    final name = crossing.category == null
        ? 'monthly budget'
        : '${crossing.category} budget';
    if (crossing.ratio >= 1) return "You've gone over your $name";
    return "You've used ${(crossing.ratio * 100).floor()}% of your $name";
  }

  static String bodyFor(BudgetCrossing crossing, AppCurrency currency) {
    String money(double amount) =>
        SettingsProvider.formatMoneyWith(currency, amount);
    return '${money(crossing.spent)} of ${money(crossing.limit)} '
        'spent this month.';
  }

  /// Spending in [month], per category name and in total.
  Map<String, double> _spending(DateTime month) {
    final totals = <String, double>{_totalKey: 0};
    for (final Expense expense in _expenses.expenses) {
      if (expense.date.year != month.year ||
          expense.date.month != month.month) {
        continue;
      }
      final name = expense.category.displayName;
      totals[name] = (totals[name] ?? 0) + expense.amount;
      totals[_totalKey] = totals[_totalKey]! + expense.amount;
    }
    return totals;
  }

  // Budget alerts use the upper half of the positive id range, so they never
  // replace a scheduled reminder (see ReminderNotifications).
  static int _notificationIdFor(BudgetCrossing crossing) =>
      0x40000000 | ((crossing.category ?? '').hashCode & 0xffff);
}
