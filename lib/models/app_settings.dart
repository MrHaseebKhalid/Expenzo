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

/// Every per-account preference, persisted by `SettingsProvider`.
@immutable
class AppSettings {
  final AppCurrency currency;
  final AppDateFormat dateFormat;

  /// True once the account finished the first-run preferences/budget flow.
  final bool onboardingComplete;

  // Notification preferences.
  final bool notificationsEnabled;
  final bool inAppNotificationsEnabled;
  final bool productUpdatesEnabled;
  final TimeOfDay reminderTime;
  final String reminderFrequency;
  final String budgetAlert;
  final String expenseAlert;

  const AppSettings({
    this.currency = AppCurrency.usd,
    this.dateFormat = AppDateFormat.dayMonthYear,
    this.onboardingComplete = false,
    this.notificationsEnabled = true,
    this.inAppNotificationsEnabled = true,
    this.productUpdatesEnabled = false,
    this.reminderTime = const TimeOfDay(hour: 11, minute: 0),
    this.reminderFrequency = 'Daily (Default)',
    this.budgetAlert = 'When 90% Full',
    this.expenseAlert = 'When near exceeding',
  });

  AppSettings copyWith({
    AppCurrency? currency,
    AppDateFormat? dateFormat,
    bool? onboardingComplete,
    bool? notificationsEnabled,
    bool? inAppNotificationsEnabled,
    bool? productUpdatesEnabled,
    TimeOfDay? reminderTime,
    String? reminderFrequency,
    String? budgetAlert,
    String? expenseAlert,
  }) {
    return AppSettings(
      currency: currency ?? this.currency,
      dateFormat: dateFormat ?? this.dateFormat,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      inAppNotificationsEnabled:
          inAppNotificationsEnabled ?? this.inAppNotificationsEnabled,
      productUpdatesEnabled:
          productUpdatesEnabled ?? this.productUpdatesEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderFrequency: reminderFrequency ?? this.reminderFrequency,
      budgetAlert: budgetAlert ?? this.budgetAlert,
      expenseAlert: expenseAlert ?? this.expenseAlert,
    );
  }

  /// Flat map of primitives, so the Hive box needs no TypeAdapter.
  Map<String, Object> toMap() => {
    'currency': currency.code,
    'dateFormat': dateFormat.label,
    'onboardingComplete': onboardingComplete,
    'notificationsEnabled': notificationsEnabled,
    'inAppNotificationsEnabled': inAppNotificationsEnabled,
    'productUpdatesEnabled': productUpdatesEnabled,
    'reminderMinutes': reminderTime.hour * 60 + reminderTime.minute,
    'reminderFrequency': reminderFrequency,
    'budgetAlert': budgetAlert,
    'expenseAlert': expenseAlert,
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
      inAppNotificationsEnabled: read('inAppNotificationsEnabled', true),
      productUpdatesEnabled: read('productUpdatesEnabled', false),
      reminderTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      reminderFrequency: read('reminderFrequency', defaults.reminderFrequency),
      budgetAlert: read('budgetAlert', defaults.budgetAlert),
      expenseAlert: read('expenseAlert', defaults.expenseAlert),
    );
  }
}
