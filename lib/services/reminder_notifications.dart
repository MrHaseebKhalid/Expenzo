import 'dart:async';

import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/models/reminder_model.dart';
import 'package:expenzo/provider/reminder_provider.dart';
import 'package:expenzo/provider/settings_provider.dart';
import 'package:expenzo/services/notification_service.dart';
import 'package:expenzo/utils/logger.dart';

/// Keeps the scheduled reminder notifications in step with the signed-in
/// account's reminders and notification preferences.
///
/// Every change re-plans the whole set (a few dozen reminders at most), which
/// is simpler and more robust than tracking individual edits: deleted,
/// completed and rescheduled reminders, a new reminder time or a sign-out
/// are all handled the same way.
class ReminderNotifications {
  ReminderNotifications({
    required NotificationService notifications,
    required ReminderProvider reminders,
    required SettingsProvider settings,
  }) : _notifications = notifications,
       _reminders = reminders,
       _settings = settings;

  final NotificationService _notifications;
  final ReminderProvider _reminders;
  final SettingsProvider _settings;

  bool _syncQueued = false;
  Future<void> _lastSync = Future.value();

  /// Starts listening; call once at app start.
  void start() {
    _reminders.addListener(_queueSync);
    _settings.addListener(_queueSync);
    _queueSync();
  }

  void dispose() {
    _reminders.removeListener(_queueSync);
    _settings.removeListener(_queueSync);
  }

  // Several notifications often fire together (load, settings, reminders);
  // coalesce them into one re-plan per microtask.
  void _queueSync() {
    if (_syncQueued) return;
    _syncQueued = true;
    scheduleMicrotask(() {
      _syncQueued = false;
      _lastSync = _lastSync.then((_) => _sync()).catchError((
        Object error,
        StackTrace stack,
      ) {
        AppLogger.e('Could not schedule reminder notifications', error, stack);
      });
    });
  }

  Future<void> _sync() async {
    await _notifications.cancelScheduled();
    final settings = _settings.settings;
    if (!settings.notificationsEnabled) return;

    final now = DateTime.now();
    for (final reminder in _reminders.reminders) {
      final when = fireTimeFor(reminder, settings, now: now);
      if (when == null) continue;
      await _notifications.schedule(
        id: notificationIdFor(reminder),
        when: when,
        title: titleFor(reminder, when),
        body: bodyFor(reminder, settings),
      );
    }
  }

  /// When [reminder]'s notification should fire, or `null` if it shouldn't.
  ///
  /// Fires [AppSettings.reminderLead] days before the due date at the
  /// chosen reminder time. If that moment has passed but the due date's
  /// reminder time hasn't, fires on the due date instead.
  static DateTime? fireTimeFor(
    Reminder reminder,
    AppSettings settings, {
    required DateTime now,
  }) {
    if (reminder.isChecked) return null;
    final due = reminder.finalDate;
    final time = settings.reminderTime;
    DateTime at(int daysBefore) => DateTime(
      due.year,
      due.month,
      due.day - daysBefore,
      time.hour,
      time.minute,
    );

    final early = at(settings.reminderLead.days);
    if (early.isAfter(now)) return early;
    final onDueDate = at(0);
    return onDueDate.isAfter(now) ? onDueDate : null;
  }

  /// Reminder notification ids use the lower half of the positive int range;
  /// budget alerts use the upper half.
  static int notificationIdFor(Reminder reminder) =>
      reminder.id.hashCode & 0x3fffffff;

  static String titleFor(Reminder reminder, DateTime when) {
    final due = reminder.finalDate;
    final days = DateTime(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime(when.year, when.month, when.day)).inDays;
    final dueText = switch (days) {
      0 => 'is due today',
      1 => 'is due tomorrow',
      _ => 'is due in $days days',
    };
    return '${reminder.title} $dueText';
  }

  static String bodyFor(Reminder reminder, AppSettings settings) {
    final amount = reminder.amount;
    final parts = [
      if (amount != null)
        SettingsProvider.formatMoneyWith(settings.currency, amount),
      reminder.category,
    ];
    return parts.where((p) => p.isNotEmpty).join(' · ');
  }
}
