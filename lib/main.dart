import 'package:expenzo/resources/resources.dart';
import 'package:expenzo/provider/app_provider.dart';
import 'package:expenzo/provider/auth_provider.dart';
import 'package:expenzo/provider/budget_provider.dart';
import 'package:expenzo/provider/expense_provider.dart';
import 'package:expenzo/provider/reminder_provider.dart';
import 'package:expenzo/repositories/auth_repository.dart';
import 'package:expenzo/repositories/firebase_auth_repository.dart';
import 'package:expenzo/repositories/offline_auth_repository.dart';
import 'package:expenzo/services/firebase_service.dart';
import 'package:expenzo/services/hive_service.dart';
import 'package:expenzo/utils/routes.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await HiveService.initialize();

  // Firebase is the production backend. When it is not configured for this
  // platform the app keeps working with accounts stored on the device.
  final firebaseReady = await FirebaseService.initialize();
  final AuthRepository authRepository = firebaseReady
      ? FirebaseAuthRepository()
      : OfflineAuthRepository(HiveService.instance.users);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => AuthProvider(authRepository: authRepository),
        ),
        ChangeNotifierProvider(create: (context) => AppProvider()),
        ChangeNotifierProvider(
          create: (context) => ExpenseProvider()..loadData(),
        ),
        ChangeNotifierProvider(
          create: (context) => BudgetProvider()..loadBudgets(),
        ),
        ChangeNotifierProvider(
          create: (context) => ReminderProvider()..loadReminders(),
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
      initialRoute: Routes.splash,
    );
  }
}
