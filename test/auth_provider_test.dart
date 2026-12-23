import 'dart:io';

import 'package:expenzo/models/app_user.dart';
import 'package:expenzo/provider/auth_provider.dart';
import 'package:expenzo/repositories/offline_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;
  late OfflineAuthRepository repository;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('expenzo_auth_provider_');
    Hive.init(tempDir.path);
    repository = OfflineAuthRepository(await Hive.openBox('accounts'));
  });

  tearDown(() async {
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  test('sign-out lets the session finish while still signed in', () async {
    // The cloud backup flushes pending uploads when the account switches to
    // null. Firestore only accepts them while the user is signed in, so the
    // switch must run before the backend sign-out.
    final signedInDuringSwitch = <bool>[];
    final provider = AuthProvider(
      authRepository: repository,
      onAccountChanged: (AppUser? user) async {
        if (user == null) {
          signedInDuringSwitch.add(repository.currentUser != null);
        }
      },
    );
    await provider.registerWithEmailAndPassword(
      email: 'ada@example.com',
      password: 'secret123',
      displayName: 'Ada',
    );

    signedInDuringSwitch.clear(); // ignore the start-up call

    await provider.signOut();

    expect(signedInDuringSwitch, [true]);
    expect(provider.isAuthenticated, isFalse);
    expect(repository.currentUser, isNull);
  });
}
