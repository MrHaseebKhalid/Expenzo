import "package:expenzo/utils/logger.dart";
import "dart:async";

import "package:expenzo/models/app_user.dart";
import "package:expenzo/repositories/auth_repository.dart";
import "package:flutter/material.dart";

/// Account state enumeration
enum AccountState {
  guest, // Not logged in
  unverified, // Logged in but email not verified
  verified, // Logged in and email verified
}

/// Exposes the signed-in account and the auth actions (sign in/up/out,
/// verification, password reset) to the UI.
class AuthProvider with ChangeNotifier {
  // Authentication state, sourced from the injected [AuthRepository].
  final AuthRepository _authRepository;
  AppUser? _user;
  bool _isInitialized = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _errorCode;
  StreamSubscription<AppUser?>? _authSubscription;
  AccountState _accountState = AccountState.guest;

  AppUser? get user => _user;

  /// False until the backend has reported the restored session (or its
  /// absence). The splash screen waits for this before routing.
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Backend code of the last failure (such as `email-already-in-use`), so
  /// screens can offer a fitting next step.
  String? get errorCode => _errorCode;
  bool get isAuthenticated => _user != null;
  bool get isEmailVerified => _user?.emailVerified ?? false;
  AccountState get accountState => _accountState;

  String get userFullName {
    final display = _user?.displayName.trim() ?? '';
    if (display.isNotEmpty) return display;
    final emailPrefix = _user?.email.split('@').first ?? '';
    if (emailPrefix.isNotEmpty) return emailPrefix;
    return 'Expenzo User';
  }

  String get userFirstName {
    final display = _user?.displayName.trim() ?? '';
    if (display.isNotEmpty) return display.split(RegExp(r'\s+')).first;
    final emailPrefix = _user?.email.split('@').first ?? '';
    if (emailPrefix.isNotEmpty) return emailPrefix;
    return 'there';
  }

  String get userEmail => _user?.email ?? 'Not signed in';

  AuthProvider({
    required AuthRepository authRepository,
    Future<void> Function(AppUser? user)? onAccountChanged,
    Future<void> Function(String uid)? onAccountDeleting,
    Future<void> Function(String uid)? onAccountDeleted,
  }) : _authRepository = authRepository,
       _onAccountDeleting = onAccountDeleting,
       _onAccountChanged = onAccountChanged,
       _onAccountDeleted = onAccountDeleted {
    _authSubscription = _authRepository.authStateChanges().listen(_applyUser);
  }

  /// Called before the UI learns about a different account (sign-in, sign-out
  /// or switch), so that account's data is ready when screens rebuild.
  final Future<void> Function(AppUser? user)? _onAccountChanged;

  /// Called once the password is confirmed and before the account is
  /// deleted, while the account may still remove its cloud data.
  final Future<void> Function(String uid)? _onAccountDeleting;

  /// Called after the backend deleted the account, to erase its local data.
  final Future<void> Function(String uid)? _onAccountDeleted;

  /// Serializes account updates: stream events and explicit sign-in results
  /// can arrive close together and must be applied in order.
  Future<void> _pendingUpdate = Future.value();

  Future<void> _applyUser(AppUser? user) {
    return _pendingUpdate = _pendingUpdate.then((_) async {
      final accountChanged = !_isInitialized || user?.uid != _user?.uid;
      if (accountChanged) await _onAccountChanged?.call(user);
      _setUser(user);
    });
  }

  /// Single place where the account (and the derived [AccountState]) changes.
  void _setUser(AppUser? user) {
    _user = user;
    _isInitialized = true;
    if (user == null) {
      _accountState = AccountState.guest;
    } else if (user.emailVerified ||
        !_authRepository.requiresEmailVerification) {
      _accountState = AccountState.verified;
    } else {
      _accountState = AccountState.unverified;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  // Authentication actions. Each one toggles [isLoading], records a
  // user-facing [errorMessage] on failure and rethrows so screens can react.

  Future<void> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) {
    return _run(() async {
      final user = await _authRepository.register(
        email: email,
        password: password,
        displayName: displayName?.trim() ?? '',
      );
      await _applyUser(user);
    });
  }

  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _run(() async {
      final user = await _authRepository.signIn(
        email: email,
        password: password,
      );
      await _applyUser(user);
    });
  }

  Future<void> sendPasswordResetEmail(String email) =>
      _run(() => _authRepository.sendPasswordResetEmail(email));

  Future<void> sendEmailVerification() =>
      _run(_authRepository.sendEmailVerification);

  /// Pulls fresh account data (verification flag, display name).
  Future<void> reloadUser() => _run(() async {
    await _applyUser(await _authRepository.reload());
  });

  /// Quietly re-checks whether the email has been verified, for polling.
  ///
  /// Unlike [reloadUser] it leaves [isLoading] and [errorMessage] alone, so
  /// a background check never flickers a spinner or shows an error; a failed
  /// check (for example, offline) just reports "not yet".
  Future<bool> refreshEmailVerified() async {
    if (_user == null) return false;
    try {
      final fresh = await _authRepository.reload();
      if (fresh?.emailVerified ?? false) await _applyUser(fresh);
      return fresh?.emailVerified ?? false;
    } catch (e) {
      AppLogger.w('Verification check failed: $e');
      return false;
    }
  }

  Future<void> updateDisplayName(String displayName) => _run(() async {
    await _authRepository.updateDisplayName(displayName);
    await _applyUser(_authRepository.currentUser);
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _run(
    () => _authRepository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    ),
  );

  /// Deletes the account in the backend, then its data on this device.
  Future<void> deleteAccount({required String password}) => _run(() async {
    final uid = _user?.uid;
    // Check the password first so a typo can't erase the cloud backup of an
    // account that then fails to delete.
    await _authRepository.verifyPassword(password);
    if (uid != null) await _onAccountDeleting?.call(uid);
    await _authRepository.deleteAccount(password: password);
    await _applyUser(null);
    // Queued behind the sign-out above, so no screen reads the boxes while
    // they are being removed.
    if (uid != null) {
      await (_pendingUpdate = _pendingUpdate.then(
        (_) => _onAccountDeleted?.call(uid),
      ));
    }
  });

  /// Signs out. The account switch runs first, while still signed in, so the
  /// cloud backup can flush pending changes; the backend rejects uploads once
  /// the user is signed out.
  Future<void> signOut() => _run(() async {
    await _applyUser(null);
    await _authRepository.signOut();
  });

  /// Shared loading / error bookkeeping for every auth action.
  Future<void> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();
    try {
      await action();
    } on AuthException catch (e) {
      _errorCode = e.code;
      _errorMessage = _getErrorMessage(e.code);
      rethrow;
    } catch (e) {
      AppLogger.e('Unexpected auth failure', e);
      _errorMessage = 'An unexpected error occurred. Please try again.';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account uses this email. Check it, or create an account.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Sign in instead.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'user-disabled':
        return 'User account has been disabled.';
      case 'too-many-requests':
        return 'Too many requests. Try again later.';
      case 'invalid-verification-code':
        return 'Invalid verification code. Please try again.';
      case 'expired-action-code':
        return 'The verification link has expired. Please request a new one.';
      case 'operation-not-allowed':
        return 'This needs an online account and isn\'t available offline.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'requires-recent-login':
        return 'Please sign in again to continue.';
      case 'email-not-verified':
        return 'Please verify your email before continuing.';
      default:
        return 'An error occurred. Please try again.';
    }
  }
}
