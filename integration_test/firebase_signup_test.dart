// Sign-up and sign-in against the real Firebase project, on a device or
// emulator:
//   flutter test integration_test/firebase_signup_test.dart
//
// Creates a throwaway account at an example.com address (nobody receives
// its mail) and deletes it at the end, pass or fail.
import 'package:expenzo/main.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sign-up reaches verification; sign-in and errors work', (
    tester,
  ) async {
    final email =
        'expenzo-e2e-${DateTime.now().millisecondsSinceEpoch}@example.com';
    const password = 'secret123';

    addTearDown(() async {
      // Remove the test account whatever happened above.
      final auth = FirebaseAuth.instance;
      try {
        if (auth.currentUser?.email != email) {
          await auth.signOut();
          await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
        }
        await auth.currentUser?.delete();
      } on FirebaseAuthException catch (e) {
        debugPrint('Cleanup of $email skipped: ${e.code}');
      }
    });

    await runExpenzo();

    // A fresh install starts on the intro slides.
    await tapOn(tester, find.text('Get Started'));

    // Create the account.
    await waitFor(tester, find.text('Create your account'));
    await typeInto(tester, 0, 'E2E Firebase');
    await typeInto(tester, 1, email);
    await typeInto(tester, 2, password);
    await typeInto(tester, 3, password);
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Create account'));

    // It exists in Firebase, unverified, and the app waits for the link.
    await waitFor(
      tester,
      find.text('Verify your email'),
      timeout: const Duration(seconds: 60),
    );
    final user = FirebaseAuth.instance.currentUser;
    expect(user?.email, email);
    expect(user?.emailVerified, isFalse);
    expect(user?.displayName, 'E2E Firebase');

    // "Use a different email" signs out and returns to sign-up.
    await tapOn(tester, find.text('Use a different email'));
    await waitFor(tester, find.text('Create your account'));
    expect(FirebaseAuth.instance.currentUser, isNull);

    // Registering the same address again explains and offers sign-in.
    await typeInto(tester, 0, 'E2E Firebase');
    await typeInto(tester, 1, email);
    await typeInto(tester, 2, password);
    await typeInto(tester, 3, password);
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Create account'));
    await waitFor(
      tester,
      find.text('An account with this email already exists. Sign in instead.'),
      timeout: const Duration(seconds: 60),
    );
    await tapOn(tester, find.widgetWithText(SnackBarAction, 'Sign in'));

    // A wrong password is reported plainly.
    await waitFor(tester, find.text('Welcome back'));
    await typeInto(tester, 0, email);
    await typeInto(tester, 1, 'wrong-password1');
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Sign in'));
    await waitFor(
      tester,
      find.text('Incorrect email or password.'),
      timeout: const Duration(seconds: 60),
    );

    // The right one lands on verification again, since it isn't verified.
    await typeInto(tester, 1, password);
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Sign in'));
    await waitFor(
      tester,
      find.text('Verify your email'),
      timeout: const Duration(seconds: 60),
    );
  });
}
