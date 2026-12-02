import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'theme.dart';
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
  // Draw behind the status and navigation bars so each screen's top bar
  // (e.g. the blue "Admin Panel" bar) fills the area under the clock too.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  ));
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
      theme: buildAppTheme(),
      // Set initial route
      initialRoute: '/',
      // Named routes for seamless navigation
      // Top-level screens (splash -> home/owner/admin...) swap with a short
      // plain fade. A scale/slide here could be caught half-way, leaving
      // the new screen offset with a gap at its edge.
      onGenerateRoute: (settings) {
        final builder = _rootRoutes[settings.name];
        if (builder == null) return null;
        return PageRouteBuilder(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 220),
          reverseTransitionDuration: const Duration(milliseconds: 180),
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: (context, animation, _, child) =>
              FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child),
        );
      },
    );
  }
}

final Map<String, WidgetBuilder> _rootRoutes = {
  '/': (context) => const SplashScreen(),
  '/auth': (context) => const AuthScreen(),
  '/home': (context) => const CustomerHomeScreen(),
  '/owner': (context) => const OwnerMainNav(),
  '/admin': (context) => const AdminMainScreen(),
  '/account-disabled': (context) => const AccountDisabledScreen(),
  '/pending-approval': (context) => const PendingApprovalScreen(),
};
