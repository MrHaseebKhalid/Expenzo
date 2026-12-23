import 'dart:io';

import 'package:expenzo/services/hive_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;
  final hive = HiveService.instance;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('expenzo_scope_test_');
    Hive.init(tempDir.path);
    HiveService.registerAdapters();
    await Hive.openBox(HiveService.accountsBox);
  });

  tearDown(() async {
    await hive.closeUserScope();
    await Hive.close();
    tempDir.deleteSync(recursive: true);
  });

  test('each account reads and writes only its own boxes', () async {
    await hive.openUserScope('alice');
    await hive.settings.put('currency', 'PKR');

    await hive.openUserScope('bob');
    expect(hive.settings.get('currency'), isNull);
    await hive.settings.put('currency', 'USD');

    await hive.openUserScope('alice');
    expect(hive.settings.get('currency'), 'PKR');
  });

  test('closing the scope makes user boxes unavailable', () async {
    await hive.openUserScope('alice');
    await hive.closeUserScope();

    expect(hive.hasUserScope, isFalse);
    expect(() => hive.expenses, throwsStateError);
  });

  test('legacy single-user data moves to the first account only', () async {
    final legacy = await Hive.openBox(HiveService.settingsBox);
    await legacy.put('currency', 'EUR');
    await legacy.close();

    await hive.openUserScope('first');
    expect(hive.settings.get('currency'), 'EUR');
    expect(await Hive.boxExists(HiveService.settingsBox), isFalse);

    await hive.openUserScope('second');
    expect(hive.settings.get('currency'), isNull);
  });

  test('deleteUserScope erases the account data from disk', () async {
    await hive.openUserScope('alice');
    await hive.settings.put('currency', 'PKR');
    await hive.deleteUserScope('alice');

    await hive.openUserScope('alice');
    expect(hive.settings.get('currency'), isNull);
  });

  test('deleteUserScope also erases an account that is not open', () async {
    await hive.openUserScope('alice');
    await hive.settings.put('currency', 'PKR');
    await hive.closeUserScope();
    await hive.deleteUserScope('alice');

    await hive.openUserScope('alice');
    expect(hive.settings.get('currency'), isNull);
  });
}
