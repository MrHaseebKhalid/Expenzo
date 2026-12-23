import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/models/reminder_model.dart';
import 'package:expenzo/services/reminder_notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Reminder _reminder(DateTime due, {bool checked = false, double? amount}) =>
    Reminder(
      id: '1',
      title: 'Rent',
      status: ReminderStatus.pending,
      finalDate: due,
      daysLeft: 0,
      category: 'Bills',
      amount: amount,
      isChecked: checked,
    );

void main() {
  const settings = AppSettings(
    reminderTime: TimeOfDay(hour: 9, minute: 30),
    reminderLead: ReminderLead.oneDayBefore,
  );
  final now = DateTime(2026, 12, 10, 12);

  group('fireTimeFor', () {
    test('fires the chosen number of days early at the reminder time', () {
      final when = ReminderNotifications.fireTimeFor(
        _reminder(DateTime(2026, 12, 20)),
        settings,
        now: now,
      );
      expect(when, DateTime(2026, 12, 19, 9, 30));
    });

    test('falls back to the due date once the early slot has passed', () {
      final when = ReminderNotifications.fireTimeFor(
        _reminder(DateTime(2026, 12, 11)),
        settings.copyWith(reminderLead: ReminderLead.threeDaysBefore),
        now: now,
      );
      expect(when, DateTime(2026, 12, 11, 9, 30));
    });

    test('skips completed and past reminders', () {
      expect(
        ReminderNotifications.fireTimeFor(
          _reminder(DateTime(2026, 12, 20), checked: true),
          settings,
          now: now,
        ),
        isNull,
      );
      expect(
        ReminderNotifications.fireTimeFor(
          _reminder(DateTime(2026, 12, 10)),
          settings,
          now: now,
        ),
        isNull,
      );
    });
  });

  test('title and body describe the reminder', () {
    final reminder = _reminder(DateTime(2026, 12, 20), amount: 1200);
    expect(
      ReminderNotifications.titleFor(reminder, DateTime(2026, 12, 19, 9, 30)),
      'Rent is due tomorrow',
    );
    expect(
      ReminderNotifications.bodyFor(
        reminder,
        settings.copyWith(currency: AppCurrency.pkr),
      ),
      'Rs 1,200 · Bills',
    );
  });
}
