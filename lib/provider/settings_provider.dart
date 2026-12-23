import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:expenzo/utils/logger.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Holds the signed-in account's preferences and formats money and dates
/// according to them.
///
/// Values live in the account's `user_settings` Hive box; `UserSession`
/// calls [load] after sign-in and [clear] after sign-out.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({HiveService? hive}) : _hive = hive ?? HiveService.instance;

  final HiveService _hive;
  static const String _storageKey = 'app_settings';

  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

  AppCurrency get currency => _settings.currency;
  AppDateFormat get dateFormat => _settings.dateFormat;
  bool get onboardingComplete => _settings.onboardingComplete;

  /// Reads the signed-in account's stored settings.
  void load() {
    final stored = _hive.settings.get(_storageKey);
    _settings = stored is Map
        ? AppSettings.fromMap(stored)
        : const AppSettings();
    notifyListeners();
  }

  /// Resets to defaults when no account is signed in.
  void clear() {
    _settings = const AppSettings();
    notifyListeners();
  }

  /// Applies [update] to the current settings and persists the result.
  Future<void> update(AppSettings Function(AppSettings current) update) async {
    _settings = update(_settings);
    notifyListeners();
    try {
      await _hive.settings.put(_storageKey, _settings.toMap());
    } catch (e) {
      AppLogger.e('Failed to save settings', e);
      rethrow;
    }
  }

  /// Formats [amount] in the chosen currency, dropping ".00" on whole numbers
  /// and grouping thousands: `$1,250`, `Rs 99.50`, `-€12`.
  String formatMoney(double amount) => formatMoneyWith(currency, amount);

  /// Formats [date] in the chosen date format.
  String formatDate(DateTime date) =>
      DateFormat(dateFormat.pattern).format(date);

  /// Pure formatter, exposed for tests and for places without a provider.
  static String formatMoneyWith(AppCurrency currency, double amount) {
    final isWhole = amount % 1 == 0;
    final number = NumberFormat.decimalPatternDigits(
      decimalDigits: isWhole ? 0 : 2,
    ).format(amount.abs());
    return '${amount < 0 ? '-' : ''}${currency.symbol}$number';
  }
}

/// Shortcuts for build methods: `context.money(12.5)` formats in the chosen
/// currency and rebuilds the widget whenever the preference changes.
extension SettingsFormatting on BuildContext {
  String money(double amount) => watch<SettingsProvider>().formatMoney(amount);

  String date(DateTime date) => watch<SettingsProvider>().formatDate(date);
}
