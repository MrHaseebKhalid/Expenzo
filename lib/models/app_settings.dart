import 'package:flutter/material.dart';

/// Currencies the user can pick in onboarding and Settings.
enum AppCurrency {
  usd('USD', '\$', 'US Dollar'),
  eur('EUR', '€', 'Euro'),
  gbp('GBP', '£', 'British Pound'),
  pkr('PKR', 'Rs ', 'Pakistani Rupee'),
  inr('INR', '₹', 'Indian Rupee'),
  aed('AED', 'AED ', 'UAE Dirham');

  const AppCurrency(this.code, this.symbol, this.displayName);

  /// ISO 4217 code, also the persisted value.
  final String code;

  /// Prefix shown before amounts (includes a space for letter symbols).
  final String symbol;
  final String displayName;

  /// Short label for pickers, e.g. "PKR (Rs)".
  String get label => '$code (${symbol.trim()})';

  static AppCurrency fromCode(String? code) =>
      values.firstWhere((c) => c.code == code, orElse: () => AppCurrency.usd);
}

/// Date formats the user can pick; [pattern] is an `intl` DateFormat pattern.
enum AppDateFormat {
  dayMonthYear('DD/MM/YYYY', 'dd/MM/yyyy'),
  monthDayYear('MM/DD/YYYY', 'MM/dd/yyyy'),
  yearMonthDay('YYYY-MM-DD', 'yyyy-MM-dd');

  const AppDateFormat(this.label, this.pattern);

  /// Human-readable label, also the persisted value.
  final String label;
  final String pattern;

  static AppDateFormat fromLabel(String? label) => values.firstWhere(
    (f) => f.label == label,
    orElse: () => AppDateFormat.dayMonthYear,
  );
}

/// How long before a reminder's due date its notification fires.
enum ReminderLead {
  onDueDate(0, 'On the due date'),
  oneDayBefore(1, '1 day before'),
  threeDaysBefore(3, '3 days before');

  const ReminderLead(this.days, this.label);

  final int days;
  final String label;

  static ReminderLead fromDays(int? days) => values.firstWhere(
    (l) => l.days == days,
    orElse: () => ReminderLead.oneDayBefore,
  );
}

/// When adding an expense should warn that a monthly budget is running out.
enum BudgetAlert {
  off(null, 'Off'),
  at75(0.75, 'When 75% is used'),
  at90(0.9, 'When 90% is used'),
  exceeded(1.0, 'When exceeded');

  const BudgetAlert(this.threshold, this.label);

  /// Share of the budget (0–1) that triggers the alert; `null` when off.
  final double? threshold;
  final String label;

  static BudgetAlert fromName(String? name) =>
      values.firstWhere((a) => a.name == name, orElse: () => BudgetAlert.at90);
}

/// Every per-account preference, persisted by `SettingsProvider`.
@immutable
class AppSettings {
  final AppCurrency currency;
  final AppDateFormat dateFormat;

  /// True once the account finished the first-run preferences/budget flow.
  final bool onboardingComplete;

  /// Master switch for every notification the app schedules.
  final bool notificationsEnabled;

  /// Time of day reminder notifications are delivered.
  final TimeOfDay reminderTime;
  final ReminderLead reminderLead;
  final BudgetAlert budgetAlert;

  const AppSettings({
    this.currency = AppCurrency.usd,
    this.dateFormat = AppDateFormat.dayMonthYear,
    this.onboardingComplete = false,
    this.notificationsEnabled = true,
    this.reminderTime = const TimeOfDay(hour: 11, minute: 0),
    this.reminderLead = ReminderLead.oneDayBefore,
    this.budgetAlert = BudgetAlert.at90,
  });

  AppSettings copyWith({
    AppCurrency? currency,
    AppDateFormat? dateFormat,
    bool? onboardingComplete,
    bool? notificationsEnabled,
    TimeOfDay? reminderTime,
    ReminderLead? reminderLead,
    BudgetAlert? budgetAlert,
  }) {
    return AppSettings(
      currency: currency ?? this.currency,
      dateFormat: dateFormat ?? this.dateFormat,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderLead: reminderLead ?? this.reminderLead,
      budgetAlert: budgetAlert ?? this.budgetAlert,
    );
  }

  /// Flat map of primitives, so the Hive box needs no TypeAdapter.
  Map<String, Object> toMap() => {
    'currency': currency.code,
    'dateFormat': dateFormat.label,
    'onboardingComplete': onboardingComplete,
    'notificationsEnabled': notificationsEnabled,
    'reminderMinutes': reminderTime.hour * 60 + reminderTime.minute,
    'reminderLeadDays': reminderLead.days,
    'budgetAlert': budgetAlert.name,
  };

  /// Reads a stored map; missing or malformed keys fall back to defaults.
  factory AppSettings.fromMap(Map<dynamic, dynamic> map) {
    const defaults = AppSettings();
    T read<T>(String key, T fallback) {
      final value = map[key];
      return value is T ? value : fallback;
    }

    final minutes = read<int>(
      'reminderMinutes',
      defaults.reminderTime.hour * 60 + defaults.reminderTime.minute,
    );
    return AppSettings(
      currency: AppCurrency.fromCode(map['currency'] as String?),
      dateFormat: AppDateFormat.fromLabel(map['dateFormat'] as String?),
      onboardingComplete: read('onboardingComplete', false),
      notificationsEnabled: read('notificationsEnabled', true),
      reminderTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      reminderLead: ReminderLead.fromDays(read<int?>('reminderLeadDays', null)),
      budgetAlert: BudgetAlert.fromName(read<String?>('budgetAlert', null)),
    );
  }
}
