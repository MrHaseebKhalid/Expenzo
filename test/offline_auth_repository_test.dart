import 'dart:io';

import 'package:expenzo/repositories/auth_repository.dart';
import 'package:expenzo/repositories/offline_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;
  late Box box;
  late OfflineAuthRepository repository;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('expenzo_offline_auth_');
    Hive.init(tempDir.path);
    box = await Hive.openBox('accounts');
    repository = OfflineAuthRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  test(
    'register signs in a verified account and never stores the password',
    () async {
      final user = await repository.register(
        email: 'Ada@Example.com',
        password: 'secret123',
        displayName: 'Ada Lovelace',
      );

      expect(user.emailVerified, isTrue);
      expect(user.displayName, 'Ada Lovelace');
      expect(repository.currentUser?.uid, user.uid);
      expect(box.values.toString(), isNot(contains('secret123')));
    },
  );

  test(
    'sign-in is case-insensitive on email and checks the password',
    () async {
      await repository.register(
        email: 'ada@example.com',
        password: 'secret123',
        displayName: 'Ada',
      );
      await repository.signOut();
      expect(repository.currentUser, isNull);

      await expectLater(
        repository.signIn(email: 'ada@example.com', password: 'wrong'),
        throwsA(
          isA<AuthException>().having((e) => e.code, 'code', 'wrong-password'),
        ),
      );

      final user = await repository.signIn(
        email: 'ADA@example.com',
        password: 'secret123',
      );
      expect(user.email, 'ada@example.com');
    },
  );

  test('rejects duplicate accounts and unknown emails', () async {
    await repository.register(
      email: 'ada@example.com',
      password: 'secret123',
      displayName: 'Ada',
    );

    await expectLater(
      repository.register(
        email: 'ada@example.com',
        password: 'another1',
        displayName: 'Ada',
      ),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      repository.signIn(email: 'nobody@example.com', password: 'x'),
      throwsA(
        isA<AuthException>().having((e) => e.code, 'code', 'user-not-found'),
      ),
    );
  });

  test('changePassword requires the current password', () async {
    await repository.register(
      email: 'ada@example.com',
      password: 'secret123',
      displayName: 'Ada',
    );

    await expectLater(
      repository.changePassword(currentPassword: 'nope', newPassword: 'new123'),
      throwsA(isA<AuthException>()),
    );
    await repository.changePassword(
      currentPassword: 'secret123',
      newPassword: 'new12345',
    );
    await repository.signOut();
    final user = await repository.signIn(
      email: 'ada@example.com',
      password: 'new12345',
    );
    expect(user.email, 'ada@example.com');
  });

  test('deleteAccount removes the account and signs out', () async {
    await repository.register(
      email: 'ada@example.com',
      password: 'secret123',
      displayName: 'Ada',
    );

    await repository.deleteAccount(password: 'secret123');
    expect(repository.currentUser, isNull);
    await expectLater(
      repository.signIn(email: 'ada@example.com', password: 'secret123'),
      throwsA(isA<AuthException>()),
    );
  });

  test(
    'authStateChanges replays the restored session to new listeners',
    () async {
      final user = await repository.register(
        email: 'ada@example.com',
        password: 'secret123',
        displayName: 'Ada',
      );

      // A fresh repository over the same box simulates an app restart.
      final restarted = OfflineAuthRepository(box);
      expect((await restarted.authStateChanges().first)?.uid, user.uid);
    },
  );
}
