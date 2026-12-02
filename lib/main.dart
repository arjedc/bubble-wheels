import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'colors.dart';
import 'screens/splash_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/customer_home.dart';
import 'screens/owner_main_nav.dart';
import 'screens/admin_main_screen.dart';
import 'screens/account_disabled_screen.dart';
import 'screens/pending_approval_screen.dart';

/// Used to show the update dialog and push snackbars over any screen.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const CarWashApp());
}

class CarWashApp extends StatelessWidget {
  const CarWashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: messengerKey,
      title: 'Bubble Wheels',
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.lightBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryBlue,
          primary: AppColors.primaryBlue,
        ),
        useMaterial3: true,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          },
        ),
        fontFamily: 'Roboto',
      ),
      // Set initial route
      initialRoute: '/',
      // Named routes for seamless navigation
      routes: {
        '/': (context) => const SplashScreen(),
        '/auth': (context) => const AuthScreen(),
        '/home': (context) => const CustomerHomeScreen(),
        '/owner': (context) => const OwnerMainNav(),
        '/admin': (context) => const AdminMainScreen(),
        '/account-disabled': (context) => const AccountDisabledScreen(),
        '/pending-approval': (context) => const PendingApprovalScreen(),
      },
    );
  }
}
