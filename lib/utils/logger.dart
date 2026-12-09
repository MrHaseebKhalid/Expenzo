import 'package:flutter/foundation.dart';

/// Lightweight logger that only prints in debug builds.
///
/// Use [AppLogger.d] for diagnostic output, [AppLogger.w] for warnings,
/// and [AppLogger.e] for errors. All calls are no-ops in release mode.
class AppLogger {
  AppLogger._();

  static void d(String message) {
    if (kDebugMode) debugPrint(message);
  }

  static void w(String message) {
    if (kDebugMode) debugPrint('WARNING: $message');
  }

  static void e(String message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('ERROR: $message');
      if (error != null) debugPrint('  -> $error');
      if (stackTrace != null) debugPrint(stackTrace.toString());
    }
  }
}
