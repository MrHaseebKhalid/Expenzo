import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:expenzo/models/app_user.dart';
import 'package:expenzo/repositories/auth_repository.dart';
import 'package:hive/hive.dart';

/// [AuthRepository] that keeps accounts on the device, in a Hive box.
///
/// Used when Firebase is not configured for the current platform (web and
/// desktop builds without `firebase_options.dart`, and tests), so every screen
/// stays usable without a backend. Passwords are never stored: each account
/// keeps a random salt and the SHA-256 of salt + password.
///
/// Email verification and password-reset emails need a server, so this
/// backend treats every account as verified and rejects reset requests.
class OfflineAuthRepository implements AuthRepository {
  OfflineAuthRepository(this._box);

  /// Box holding one entry per account (keyed by lower-cased email) plus the
  /// id of the signed-in account under [_sessionKey].
  final Box _box;

  static const String _sessionKey = '__session__';

  final StreamController<AppUser?> _changes =
      StreamController<AppUser?>.broadcast();

  @override
  bool get requiresEmailVerification => false;

  @override
  AppUser? get currentUser {
    final uid = _box.get(_sessionKey) as String?;
    if (uid == null) return null;
    final record = _records().where((r) => r['uid'] == uid).firstOrNull;
    return record == null ? null : _toAppUser(record);
  }

  // Replays the restored session to every new listener, then live changes.
  @override
  Stream<AppUser?> authStateChanges() async* {
    yield currentUser;
    yield* _changes.stream;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final record = _recordFor(email);
    if (record == null) throw const AuthException('user-not-found');
    if (_hash(password, record['salt'] as String) != record['passwordHash']) {
      throw const AuthException('wrong-password');
    }
    return _startSession(record);
  }

  @override
  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final key = _keyFor(email);
    if (_box.containsKey(key)) {
      throw const AuthException('email-already-in-use');
    }
    if (password.length < 6) throw const AuthException('weak-password');

    final salt = _randomToken();
    final record = <String, dynamic>{
      'uid': 'local-${_randomToken()}',
      'email': email.trim(),
      'displayName': displayName.trim(),
      'salt': salt,
      'passwordHash': _hash(password, salt),
      'createdAt': DateTime.now().toIso8601String(),
    };
    await _box.put(key, record);
    return _startSession(record);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    throw const AuthException('operation-not-allowed');
  }

  // Offline accounts are always verified, so there is nothing to send.
  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<AppUser?> reload() async => currentUser;

  @override
  Future<void> updateDisplayName(String displayName) async {
    final user = currentUser;
    if (user == null) return;
    final key = _keyFor(user.email);
    final record = Map<String, dynamic>.from(_box.get(key) as Map);
    record['displayName'] = displayName.trim();
    await _box.put(key, record);
    _changes.add(currentUser);
  }

  @override
  Future<void> verifyPassword(String password) async {
    _verifiedKey(password);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final key = _verifiedKey(currentPassword);
    if (newPassword.length < 6) throw const AuthException('weak-password');
    final record = Map<String, dynamic>.from(_box.get(key) as Map);
    final salt = _randomToken();
    record['salt'] = salt;
    record['passwordHash'] = _hash(newPassword, salt);
    await _box.put(key, record);
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    final key = _verifiedKey(password);
    await _box.delete(key);
    await _box.delete(_sessionKey);
    _changes.add(null);
  }

  /// Box key of the signed-in account once [password] is confirmed.
  String _verifiedKey(String password) {
    final user = currentUser;
    if (user == null) throw const AuthException('user-not-found');
    final key = _keyFor(user.email);
    final record = _box.get(key) as Map;
    if (_hash(password, record['salt'] as String) != record['passwordHash']) {
      throw const AuthException('wrong-password');
    }
    return key;
  }

  @override
  Future<void> signOut() async {
    await _box.delete(_sessionKey);
    _changes.add(null);
  }

  Future<AppUser> _startSession(Map record) async {
    await _box.put(_sessionKey, record['uid']);
    final user = _toAppUser(record);
    _changes.add(user);
    return user;
  }

  Iterable<Map> _records() => _box.keys
      .where((key) => key != _sessionKey)
      .map((key) => _box.get(key))
      .whereType<Map>();

  Map? _recordFor(String email) => _box.get(_keyFor(email)) as Map?;

  static String _keyFor(String email) => email.trim().toLowerCase();

  static String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  static String _randomToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static AppUser _toAppUser(Map record) => AppUser(
    uid: record['uid'] as String,
    email: record['email'] as String,
    displayName: record['displayName'] as String? ?? '',
    emailVerified: true,
    createdAt: DateTime.tryParse(record['createdAt'] as String? ?? ''),
  );
}
