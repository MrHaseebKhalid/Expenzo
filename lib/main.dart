import 'package:expenzo/base/resizer/fetch_pixels.dart';
import 'package:expenzo/provider/app_provider.dart';
import 'package:expenzo/provider/auth_provider.dart';
import 'package:expenzo/provider/budget_provider.dart';
import 'package:expenzo/provider/expense_provider.dart';
import 'package:expenzo/provider/reminder_provider.dart';
import 'package:expenzo/provider/settings_provider.dart';
import 'package:expenzo/repositories/auth_repository.dart';
import 'package:expenzo/repositories/firestore_backup_repository.dart';
import 'package:expenzo/repositories/firebase_auth_repository.dart';
import 'package:expenzo/repositories/offline_auth_repository.dart';
import 'package:expenzo/resources/resources.dart';
import 'package:expenzo/services/budget_alerts.dart';
import 'package:expenzo/services/cloud_sync.dart';
import 'package:expenzo/services/firebase_service.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:expenzo/services/notification_service.dart';
import 'package:expenzo/services/reminder_notifications.dart';
import 'package:expenzo/services/user_session.dart';
import 'package:expenzo/utils/routes.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() => runExpenzo();

/// Starts the app.
///
/// [allowFirebase] is true in production. Integration tests pass false to
/// run the whole app on the on-device backend, where new accounts are
/// verified immediately, so they can drive every screen without an inbox.
Future<void> runExpenzo({bool allowFirebase = true}) async {
  WidgetsFlutterBinding.ensureInitialized();

  await HiveService.initialize();

  // Firebase is the production backend. When it is not configured for this
  // platform the app keeps working with accounts stored on the device.
  final firebaseReady = allowFirebase && await FirebaseService.initialize();
  final AuthRepository authRepository = firebaseReady
      ? FirebaseAuthRepository()
      : OfflineAuthRepository(HiveService.instance.accounts);

  final notifications = await NotificationService.create();

  // Data providers start empty; UserSession fills them for the account that
  // signs in and empties them again on sign-out.
  final expenseProvider = ExpenseProvider();
  final budgetProvider = BudgetProvider();
  final reminderProvider = ReminderProvider();
  final settingsProvider = SettingsProvider();
  // Accounts signed in with Firebase are backed up to Cloud Firestore.
  final cloudSync = firebaseReady
      ? CloudSync(
          repository: FirestoreBackupRepository(
            collections: CloudSync.collections,
          ),
          hive: HiveService.instance,
          expenses: expenseProvider,
          budgets: budgetProvider,
          reminders: reminderProvider,
          settings: settingsProvider,
        )
      : null;
  final session = UserSession(
    hive: HiveService.instance,
    expenses: expenseProvider,
    budgets: budgetProvider,
    reminders: reminderProvider,
    settings: settingsProvider,
    cloudSync: cloudSync,
  );

  // An app left open across midnight on the 1st starts the new month's
  // budget when it comes back to the foreground. Kept for the app's life.
  AppLifecycleListener(onResume: budgetProvider.carryOverToCurrentMonth);

  ReminderNotifications(
    notifications: notifications,
    reminders: reminderProvider,
    settings: settingsProvider,
  ).start();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            authRepository: authRepository,
            onAccountChanged: session.switchTo,
            onAccountDeleting: session.deleteCloudData,
            onAccountDeleted: session.deleteAccountData,
          ),
        ),
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider.value(value: expenseProvider),
        ChangeNotifierProvider.value(value: budgetProvider),
        ChangeNotifierProvider.value(value: reminderProvider),
        ChangeNotifierProvider.value(value: settingsProvider),
        Provider<NotificationService>.value(value: notifications),
        Provider(
          create: (_) => BudgetAlertService(
            notifications: notifications,
            expenses: expenseProvider,
            budgets: budgetProvider,
            settings: settingsProvider,
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      themeMode: ThemeMode.light,
      theme: R.themes.lightTheme,
      darkTheme: R.themes.darkTheme,
      debugShowCheckedModeBanner: false,
      routes: AppRoutes.getRoutes(),
      // Keeps the design scale in step with the window, and caps the
      // system font size at the largest the layouts are built to absorb.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        FetchPixels.update(media);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              maxScaleFactor: FetchPixels.maxTextScale,
            ),
          ),
          child: child!,
        );
      },
      initialRoute: Routes.splash,
    );
  }
}
