import "package:expenzo/utils/logger.dart";
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase Service
///
/// Handles Firebase initialization and provides access to Firebase services
class FirebaseService {
  static FirebaseService? _instance;
  static FirebaseService get instance => _instance ??= FirebaseService._();

  FirebaseService._();

  FirebaseAnalytics? _analytics;
  FirebaseCrashlytics? _crashlytics;

  FirebaseAnalytics get analytics => _analytics!;

  /// Whether Firebase was initialized for this run of the app.
  static bool get isAvailable => _instance != null;

  /// Initializes Firebase, Analytics and Crashlytics.
  ///
  /// Returns `false` instead of throwing when Firebase is not configured for
  /// the current platform (for example a web or desktop build without
  /// `firebase_options.dart`), so the app can fall back to offline services.
  static Future<bool> initialize() async {
    try {
      await Firebase.initializeApp();
    } catch (e) {
      AppLogger.w('Firebase unavailable, running offline: $e');
      return false;
    }

    _instance = FirebaseService._();
    _instance!._analytics = FirebaseAnalytics.instance;

    // Crashlytics has no web implementation.
    if (!kIsWeb) {
      final crashlytics = FirebaseCrashlytics.instance;
      _instance!._crashlytics = crashlytics;

      // Collect in debug and release so test devices report crashes too.
      await crashlytics.setCrashlyticsCollectionEnabled(true);

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        crashlytics.recordFlutterFatalError(details);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        crashlytics.recordError(error, stack, fatal: true);
        return true;
      };
    }

    AppLogger.d('Firebase initialized successfully');
    return true;
  }

  /// Dispose Firebase service and clean up resources
  static void dispose() {
    if (_instance != null) {
      // Reset global error handlers to prevent memory leaks
      FlutterError.onError = null;
      PlatformDispatcher.instance.onError = null;
      _instance = null;
    }
  }

  /// Log app open event
  Future<void> logAppOpen() async {
    await _analytics!.logAppOpen();
  }

  /// Log custom event
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    await _analytics!.logEvent(name: name, parameters: parameters);
  }

  /// Set user ID for analytics
  Future<void> setUserId(String userId) async {
    await _analytics!.setUserId(id: userId);
  }

  /// Set user property for analytics
  Future<void> setUserProperty(String name, String? value) async {
    await _analytics!.setUserProperty(name: name, value: value);
  }

  /// Record non-fatal error
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    bool fatal = false,
  }) async {
    await _crashlytics?.recordError(exception, stack, fatal: fatal);
  }

  /// Record custom exception
  Future<void> recordException(dynamic exception, {bool fatal = false}) async {
    await _crashlytics?.recordError(exception, null, fatal: fatal);
  }
}
