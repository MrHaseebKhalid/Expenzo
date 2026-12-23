import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/provider/settings_provider.dart';
import 'package:expenzo/widgets/selection_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Bottom-sheet pickers for the preferences shared by onboarding and
/// Settings. Each one saves the choice through [SettingsProvider].

Future<void> pickCurrency(BuildContext context) async {
  final settings = context.read<SettingsProvider>();
  final picked = await showSelectionBottomSheet<AppCurrency>(
    context: context,
    title: 'Select Currency',
    selectedValue: settings.currency,
    options: [
      for (final currency in AppCurrency.values)
        SelectionOption(
          value: currency,
          label: currency.displayName,
          subtitle: currency.label,
          icon: Icons.payments_outlined,
        ),
    ],
  );
  if (picked != null) {
    await settings.update((s) => s.copyWith(currency: picked));
  }
}

Future<void> pickDateFormat(BuildContext context) async {
  final settings = context.read<SettingsProvider>();
  final example = DateTime(DateTime.now().year, 1, 28);
  final picked = await showSelectionBottomSheet<AppDateFormat>(
    context: context,
    title: 'Select Date Format',
    selectedValue: settings.dateFormat,
    options: [
      for (final format in AppDateFormat.values)
        SelectionOption(
          value: format,
          label: format.label,
          subtitle: 'e.g., ${DateFormat(format.pattern).format(example)}',
          icon: Icons.calendar_month_outlined,
        ),
    ],
  );
  if (picked != null) {
    await settings.update((s) => s.copyWith(dateFormat: picked));
  }
}
