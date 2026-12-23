import 'package:expenzo/models/app_user.dart';
import 'package:expenzo/repositories/auth_repository.dart';
import 'package:expenzo/utils/logger.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// [AuthRepository] backed by Firebase Authentication (email + password).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  bool get requiresEmailVerification => true;

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  // `userChanges` (unlike `authStateChanges`) also fires when the profile or
  // verification flag changes, which keeps the UI in sync after a reload.
  @override
  Stream<AppUser?> authStateChanges() => _auth.userChanges().map(_toAppUser);

  @override
  Future<AppUser> signIn({required String email, required String password}) {
    return _guard('signIn', () async {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _toAppUser(credential.user)!;
    });
  }

  @override
  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
  }) {
    return _guard('register', () async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user!;
      // The account exists from here on. The follow-up calls below are
      // best-effort: if one fails (rate limit, flaky network) we still hand
      // back the signed-in account, because failing here would show an error
      // for an account that was created, and a retry would then hit
      // "email already in use". The verification screen can resend the email.
      try {
        if (displayName.trim().isNotEmpty) {
          await user.updateDisplayName(displayName.trim());
        }
        await user.sendEmailVerification();
        await user.reload();
      } on FirebaseAuthException catch (e) {
        AppLogger.w('Post-register step failed: ${e.code}');
      }
      return _toAppUser(_auth.currentUser ?? user)!;
    });
  }

  @override
  Future<void> sendPasswordResetEmail(String email) => _guard(
    'sendPasswordResetEmail',
    () => _auth.sendPasswordResetEmail(email: email),
  );

  @override
  Future<void> sendEmailVerification() => _guard(
    'sendEmailVerification',
    () async => _auth.currentUser?.sendEmailVerification(),
  );

  @override
  Future<AppUser?> reload() => _guard('reload', () async {
    await _auth.currentUser?.reload();
    return currentUser;
  });

  @override
  Future<void> updateDisplayName(String displayName) =>
      _guard('updateDisplayName', () async {
        await _auth.currentUser?.updateDisplayName(displayName.trim());
        await _auth.currentUser?.reload();
      });

  @override
  Future<void> verifyPassword(String password) =>
      _guard('verifyPassword', () => _reauthenticate(password));

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard('changePassword', () async {
    final user = await _reauthenticate(currentPassword);
    await user.updatePassword(newPassword);
  });

  @override
  Future<void> deleteAccount({required String password}) =>
      _guard('deleteAccount', () async {
        final user = await _reauthenticate(password);
        await user.delete();
      });

  @override
  Future<void> signOut() => _guard('signOut', _auth.signOut);

  /// Sensitive operations require a recent sign-in; confirming the password
  /// refreshes it so they don't fail with `requires-recent-login`.
  Future<User> _reauthenticate(String password) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthException('user-not-found');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: password),
    );
    return user;
  }

  /// Runs a Firebase call and converts its errors into [AuthException] so
  /// nothing above this class needs to import `firebase_auth`.
  Future<T> _guard<T>(String action, Future<T> Function() body) async {
    try {
      return await body();
    } on FirebaseAuthException catch (e) {
      AppLogger.w('Firebase $action failed: ${e.code}');
      throw AuthException(e.code, e.message);
    }
  }

  static AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName?.trim() ?? '',
      emailVerified: user.emailVerified,
      createdAt: user.metadata.creationTime,
    );
  }
}
