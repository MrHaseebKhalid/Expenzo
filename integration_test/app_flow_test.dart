// End-to-end run of the whole app on a device or emulator:
//   flutter test integration_test/app_flow_test.dart
//
// Uses the on-device account backend (no Firebase), where new accounts are
// verified at once, so the run can go from the first screen through
// onboarding, a budget, an expense and a reminder, then relaunch the app
// and check everything is still there. Sign-up against real Firebase is
// covered by firebase_signup_test.dart.
import 'package:expenzo/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first run: sign up, onboarding, expense and reminder', (
    tester,
  ) async {
    await runExpenzo(allowFirebase: false);

    // Intro slides.
    await tapOn(tester, find.text('Get Started'));

    // Sign-up: a mismatched confirmation is caught before submitting.
    await waitFor(tester, find.text('Create your account'));
    await typeInto(tester, 0, 'E2E Tester');
    await typeInto(tester, 1, 'e2e@expenzo.test');
    await typeInto(tester, 2, 'secret123');
    await typeInto(tester, 3, 'secret124');
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Create account'));
    expect(find.text("Password doesn't match"), findsOneWidget);

    await typeInto(tester, 3, 'secret123');
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Create account'));

    // Onboarding step 1: preferences.
    await waitFor(tester, find.text('Set your preferences'));
    await tapOn(tester, find.text('Continue'));

    // Onboarding step 2: budget, with the live "adds up to" line.
    await waitFor(tester, find.text('STEP 2 OF 2'));
    await typeInto(tester, 0, '1500');
    await typeInto(tester, 1, '300');
    await hideKeyboard(tester);
    expect(find.text(r'Categories add up to $300 of $1,500.'), findsOneWidget);
    await tapOn(tester, find.text('Save budget'));

    // Welcome, then the app.
    await waitFor(tester, find.text("You're all set, E2E"));
    await tapOn(tester, find.text('Start tracking'));
    await waitFor(tester, find.text('Total Budget'));
    expect(find.text(r'$1,500'), findsWidgets);

    // Add an expense from the + menu.
    await tapOn(tester, find.byTooltip('Add'));
    await tapOn(tester, find.text('Add Expense'));
    await waitFor(tester, find.text('Expense name'));
    await typeInto(tester, 0, 'Lunch');
    await typeInto(tester, 1, '12.50');
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Select payment method'));
    await tapOn(tester, find.text('Cash'));
    await tapOn(tester, find.text('Select Category'));
    await tapOn(tester, find.text('Food'));
    await tapOn(tester, find.text('Add Expense'));
    await waitFor(tester, find.textContaining('Saved "Lunch"'));
    await waitFor(tester, find.text(r'$12.50'));

    // Add a reminder from the profile tab.
    await tapOn(tester, find.bySemanticsLabel('Profile'));
    await tapOn(tester, find.text('Reminders'));
    await tapOn(tester, find.text('Add Reminder'));
    await waitFor(tester, find.text('Reminder name'));
    await typeInto(tester, 0, 'Rent');
    await typeInto(tester, 1, '500');
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Select Category'));
    await tapOn(tester, find.text('Bills'));
    await tapOn(tester, find.text('Add Reminder'));
    await waitFor(tester, find.text('Rent'));
  });

  testWidgets('relaunch keeps the account, budget and expense', (tester) async {
    // A second launch in the same install, like reopening the app.
    await runExpenzo(allowFirebase: false);

    await waitFor(tester, find.text('Total Budget'));
    expect(find.text('Create your account'), findsNothing);
    expect(find.text(r'$1,500'), findsWidgets);
    expect(find.text(r'$12.50'), findsWidgets);
  });

  testWidgets('accounts are kept apart, and signing back in restores data', (
    tester,
  ) async {
    await runExpenzo(allowFirebase: false);
    await waitFor(tester, find.text('Total Budget'));

    Future<void> signOut() async {
      await tapOn(tester, find.bySemanticsLabel('Profile'));
      await tapOn(tester, find.text('Settings'));
      await tapOn(tester, find.text('Logout'));
      await tapOn(tester, find.text('Logout')); // confirm in the dialog
      await waitFor(tester, find.text('Get Started'));
    }

    // A second person on the same phone starts empty.
    await signOut();
    await tapOn(tester, find.text('Get Started'));
    await waitFor(tester, find.text('Create your account'));
    await typeInto(tester, 0, 'Second Person');
    await typeInto(tester, 1, 'second@expenzo.test');
    await typeInto(tester, 2, 'another123');
    await typeInto(tester, 3, 'another123');
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Create account'));
    await waitFor(tester, find.text('Set your preferences'));
    await tapOn(tester, find.text('Continue'));
    await tapOn(tester, find.text('Skip for now'));
    await tapOn(tester, find.text('Start tracking'));
    await waitFor(tester, find.text('Total Budget'));
    expect(find.text(r'$12.50'), findsNothing);
    expect(find.text(r'$1,500'), findsNothing);

    // The first account signs back in to its own data.
    await signOut();
    await tapOn(tester, find.text('Get Started'));
    await tapOn(
      tester,
      find.textContaining('Already have an account', findRichText: true),
    );
    await waitFor(tester, find.text('Welcome back'));
    await typeInto(tester, 0, 'e2e@expenzo.test');
    await typeInto(tester, 1, 'secret123');
    await hideKeyboard(tester);
    await tapOn(tester, find.text('Sign in'));
    await waitFor(tester, find.text('Total Budget'));
    expect(find.text(r'$1,500'), findsWidgets);
    expect(find.text(r'$12.50'), findsWidgets);
  });
}
