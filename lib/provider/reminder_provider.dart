import 'package:expenzo/models/reminder_model.dart';
import 'package:expenzo/services/reminder_service.dart';
import 'package:flutter/material.dart';

/// Manages bill/expense reminders backed by Hive local storage.
class ReminderProvider extends ChangeNotifier {
  ReminderProvider({ReminderService? reminderService})
    : _reminderService = reminderService ?? ReminderService.instance;

  final ReminderService _reminderService;

  List<Reminder> _reminders = [];

  List<Reminder> get reminders => List.unmodifiable(_reminders);

  /// Loads persisted reminders from Hive sorted by due date ascending.
  void loadReminders() {
    _reminders = _reminderService.getAllReminders()
      ..sort((a, b) => a.finalDate.compareTo(b.finalDate));
    notifyListeners();
  }

  /// Forgets the signed-out account's reminders without touching storage.
  void clear() {
    _reminders = [];
    notifyListeners();
  }

  /// Computes whole-day difference from today to [finalDate].
  static int calculateDaysLeft(DateTime finalDate, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final due = DateTime(finalDate.year, finalDate.month, finalDate.day);
    return due.difference(today).inDays;
  }

  /// Resolves the live [ReminderStatus] for a reminder.
  static ReminderStatus resolveStatus(Reminder reminder, {DateTime? now}) {
    if (reminder.isChecked) return ReminderStatus.completed;
    return calculateDaysLeft(reminder.finalDate, now: now) < 0
        ? ReminderStatus.overdue
        : ReminderStatus.pending;
  }

  /// Formats a human-friendly days-left label.
  static String daysLeftLabel(Reminder reminder, {DateTime? now}) {
    if (reminder.isChecked) return 'Completed';
    final days = calculateDaysLeft(reminder.finalDate, now: now);
    if (days == 0) return 'Due today';
    if (days == 1) return '1 day left';
    if (days > 1) return '$days days left';
    final overdueDays = -days;
    return overdueDays == 1 ? '1 day overdue' : '$overdueDays days overdue';
  }

  /// Composes the stored description, prefixing the amount when present.
  static String _composeDescription(double? amount, String? description) {
    final trimmedDesc = description?.trim();
    final amountPrefix = amount != null && amount > 0
        ? 'Amount: \$${amount % 1 == 0 ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2)}'
        : null;
    return [
      if (amountPrefix != null) amountPrefix,
      if (trimmedDesc != null && trimmedDesc.isNotEmpty) trimmedDesc,
    ].join(' — ');
  }

  /// Adds a new reminder to Hive and updates listeners.
  Future<void> addReminder({
    required String title,
    required DateTime finalDate,
    required String category,
    double? amount,
    String? description,
  }) async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final daysLeft = calculateDaysLeft(finalDate);
    final status = daysLeft < 0
        ? ReminderStatus.overdue
        : ReminderStatus.pending;

    final combinedDescription = _composeDescription(amount, description);

    final reminder = Reminder(
      id: id,
      title: title.trim(),
      status: status,
      finalDate: finalDate,
      daysLeft: daysLeft,
      category: category,
      description: combinedDescription.isEmpty ? null : combinedDescription,
      isChecked: false,
    );

    await _reminderService.addReminder(reminder);
    loadReminders();
  }

  /// Updates an existing reminder's fields and recomputes status/days left.
  Future<void> updateReminderDetails({
    required String id,
    required String title,
    required DateTime finalDate,
    required String category,
    double? amount,
    String? description,
  }) async {
    final existing = _reminderService.getReminder(id);
    if (existing == null) return;

    final daysLeft = calculateDaysLeft(finalDate);
    final status = existing.isChecked
        ? ReminderStatus.completed
        : (daysLeft < 0 ? ReminderStatus.overdue : ReminderStatus.pending);

    final combinedDescription = _composeDescription(amount, description);

    await _reminderService.updateReminder(
      existing.copyWith(
        title: title.trim(),
        finalDate: finalDate,
        category: category,
        description: combinedDescription.isEmpty ? null : combinedDescription,
        status: status,
        daysLeft: daysLeft,
      ),
    );
    loadReminders();
  }

  /// Toggles completion state for [reminderId] and persists to Hive.
  Future<void> toggleReminder(String reminderId) async {
    final existing = _reminderService.getReminder(reminderId);
    if (existing == null) return;

    final nextChecked = !existing.isChecked;
    final daysLeft = calculateDaysLeft(existing.finalDate);
    final nextStatus = nextChecked
        ? ReminderStatus.completed
        : (daysLeft < 0 ? ReminderStatus.overdue : ReminderStatus.pending);

    await _reminderService.updateReminder(
      existing.copyWith(
        isChecked: nextChecked,
        status: nextStatus,
        daysLeft: daysLeft,
      ),
    );
    loadReminders();
  }

  /// Deletes a reminder by [reminderId] from Hive.
  Future<void> deleteReminder(String reminderId) async {
    await _reminderService.deleteReminder(reminderId);
    loadReminders();
  }
}
