import 'package:expenzo/utils/logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Shows and schedules the app's local notifications.
///
/// Providers and screens depend on this interface rather than on the plugin,
/// so tests and platforms without notifications use [NoopNotificationService].
abstract class NotificationService {
  /// Picks the implementation for the current platform and initialises it.
  static Future<NotificationService> create() async {
    final supported =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (!supported) return NoopNotificationService();

    final service = LocalNotificationService();
    try {
      await service._initialize();
      return service;
    } catch (error, stack) {
      // Notifications are a convenience: never block app start-up on them.
      AppLogger.e('Notifications unavailable', error, stack);
      return NoopNotificationService();
    }
  }

  /// Asks the OS for permission to post notifications (Android 13+, iOS).
  /// Resolves to `true` when notifications may be shown.
  Future<bool> requestPermission();

  /// Schedules a reminder notification at [when], replacing any with [id].
  Future<void> schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  });

  /// Shows a notification straight away (budget alerts).
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  });

  /// Cancels every notification that is scheduled but not yet shown.
  /// Notifications already in the tray (such as budget alerts) stay.
  Future<void> cancelScheduled();
}

/// Notifications through `flutter_local_notifications` (Android and iOS).
class LocalNotificationService implements NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _reminderDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Upcoming bills and payments you set reminders for',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static const _alertDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'budget_alerts',
      'Budget alerts',
      channelDescription: 'Warnings when a monthly budget is nearly used up',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _initialize() async {
    // Scheduled times are wall-clock times in the user's own time zone, so
    // the timezone database needs the device's location before scheduling.
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (error) {
      AppLogger.w('Could not read the device time zone, using UTC: $error');
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is requested when the user first needs notifications,
        // not on the first launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) {
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _reminderDetails,
      // Inexact delivery (within minutes) is enough for a payment reminder
      // and avoids the exact-alarm permission Play restricts.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) {
    return _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _alertDetails,
    );
  }

  @override
  Future<void> cancelScheduled() => _plugin.cancelAllPendingNotifications();
}

/// Does nothing; used on web, desktop and in tests.
class NoopNotificationService implements NotificationService {
  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> cancelScheduled() async {}
}
