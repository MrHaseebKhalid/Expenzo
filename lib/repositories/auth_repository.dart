import 'package:expenzo/models/app_user.dart';

/// Contract for every authentication backend the app can run on.
///
/// The production implementation is `FirebaseAuthRepository`.
abstract class AuthRepository {
  /// Emits the current account whenever it signs in, signs out or changes.
  ///
  /// Implementations must emit the restored session (or `null`) shortly after
  /// a listener subscribes, so the splash screen can route without polling.
  Stream<AppUser?> authStateChanges();

  /// The account signed in right now, or `null`.
  AppUser? get currentUser;

  /// Whether new accounts must confirm their email before using the app.
  bool get requiresEmailVerification;

  Future<AppUser> signIn({required String email, required String password});

  /// Creates an account, sets its display name and sends the verification
  /// email when [requiresEmailVerification] is true.
  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
  });

  Future<void> sendPasswordResetEmail(String email);

  Future<void> sendEmailVerification();

  /// Refreshes [currentUser] from the backend (e.g. after the user clicked
  /// the verification link) and returns the fresh value.
  Future<AppUser?> reload();

  Future<void> updateDisplayName(String displayName);

  /// Throws an [AuthException] unless [password] is the signed-in
  /// account's password. Also refreshes Firebase's recent-login check.
  Future<void> verifyPassword(String password);

  /// Changes the password after re-checking [currentPassword].
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Permanently deletes the signed-in account after re-checking [password].
  Future<void> deleteAccount({required String password});

  Future<void> signOut();
}

/// Backend-neutral auth failure.
///
/// [code] follows Firebase's error codes (`wrong-password`, `user-not-found`,
/// ...) so one message table in the UI layer covers every backend.
class AuthException implements Exception {
  final String code;
  final String? message;

  const AuthException(this.code, [this.message]);

  @override
  String toString() =>
      'AuthException($code${message == null ? '' : ': $message'})';
}
