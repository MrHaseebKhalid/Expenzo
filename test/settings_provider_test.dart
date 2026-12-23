import 'dart:io';

import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/provider/settings_provider.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('expenzo_settings_test_');
    Hive.init(tempDir.path);
    await Hive.openBox(HiveService.accountsBox);
    await HiveService.instance.openUserScope('alice');
  });

  tearDown(() async {
    await HiveService.instance.closeUserScope();
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  test('settings persist across provider instances', () async {
    final provider = SettingsProvider()..load();
    expect(provider.currency, AppCurrency.usd);

    await provider.update(
      (s) => s.copyWith(
        currency: AppCurrency.pkr,
        dateFormat: AppDateFormat.yearMonthDay,
        onboardingComplete: true,
        reminderTime: const TimeOfDay(hour: 20, minute: 30),
        reminderLead: ReminderLead.threeDaysBefore,
        budgetAlert: BudgetAlert.exceeded,
      ),
    );

    final reloaded = SettingsProvider()..load();
    expect(reloaded.currency, AppCurrency.pkr);
    expect(reloaded.dateFormat, AppDateFormat.yearMonthDay);
    expect(reloaded.onboardingComplete, isTrue);
    expect(
      reloaded.settings.reminderTime,
      const TimeOfDay(hour: 20, minute: 30),
    );
    expect(reloaded.settings.reminderLead, ReminderLead.threeDaysBefore);
    expect(reloaded.settings.budgetAlert, BudgetAlert.exceeded);
  });

  test('clear restores defaults without deleting stored values', () async {
    final provider = SettingsProvider()..load();
    await provider.update((s) => s.copyWith(currency: AppCurrency.eur));

    provider.clear();
    expect(provider.currency, AppCurrency.usd);

    provider.load();
    expect(provider.currency, AppCurrency.eur);
  });

  group('formatMoneyWith', () {
    test('drops decimals on whole amounts and groups thousands', () {
      expect(
        SettingsProvider.formatMoneyWith(AppCurrency.usd, 1250),
        '\$1,250',
      );
      expect(
        SettingsProvider.formatMoneyWith(AppCurrency.pkr, 99.5),
        'Rs 99.50',
      );
      expect(SettingsProvider.formatMoneyWith(AppCurrency.eur, -12), '-€12');
    });
  });
}
