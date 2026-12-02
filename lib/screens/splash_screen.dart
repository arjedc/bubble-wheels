import 'dart:async';
import '../main.dart' show navigatorKey, messengerKey;
import '../services/push_service.dart';
import '../services/update_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carwash_app/colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();

    // Check authentication status after animation completes
    Future.delayed(const Duration(milliseconds: 1500), _checkAuthenticationAndRoute);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Comprehensive authentication check with seamless role-based routing
  Future<void> _checkAuthenticationAndRoute() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        // No user logged in, route to auth screen
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/auth');
        }
        return;
      }

      // User is logged in, fetch their role and account status from Firestore
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get()
            .timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                print("Firestore timeout for user ${user.uid}");
                throw Exception('Firestore fetch timeout');
              },
            );

        if (!mounted) return;

        // If user document doesn't exist, create it with default role
        if (!userDoc.exists) {
          print("Creating new user document for ${user.uid}");
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'email': user.email,
            'displayName': user.displayName ?? 'User',
            'role': 'customer',
            'accountStatus': 'active',
            'createdAt': DateTime.now(),
            'lastLogin': DateTime.now(),
          });

          if (mounted) {
            Navigator.pushReplacementNamed(context, '/home');
          }
          return;
        }

        // Parse user data and route accordingly
        final data = userDoc.data() as Map<String, dynamic>;
        final role = data['role'] ?? 'customer';
        final accountStatus = data['accountStatus'] ?? 'active';

        // Update last login timestamp
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'lastLogin': DateTime.now(), if (user.email != null) 'email': user.email})
            .catchError((e) => print("Could not update lastLogin: $e"));

        if (!mounted) return;

        // Run in the background; the dialog appears over whichever screen we route to.
        unawaited(PushService.init(messengerKey));
        unawaited(UpdateService.check(navigatorKey));

        // Route based on role and account status
        // Check for pending status first (for both owners and customers)
        if (accountStatus == 'pending') {
          Navigator.pushReplacementNamed(context, '/pending-approval');
        } else if (accountStatus == 'disabled') {
          Navigator.pushReplacementNamed(context, '/account-disabled');
        } else if (role == 'admin') {
          Navigator.pushReplacementNamed(context, '/admin');
        } else if (role == 'owner' || role == 'provider') {
          Navigator.pushReplacementNamed(context, '/owner');
        } else {
          // Default to customer
          Navigator.pushReplacementNamed(context, '/home');
        }
      } on Exception catch (e) {
        print("Firestore error: $e");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Could not load your account. Please sign in again.'),
              backgroundColor: Colors.orange[700],
            ),
          );
          // Without the user doc we don't know the role; never guess one.
          Navigator.pushReplacementNamed(context, '/auth');
        }
      }
    } catch (e) {
      print("Authentication check error: $e");
      if (mounted) {
        // On error, route to auth screen
        Navigator.pushReplacementNamed(context, '/auth');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _scaleAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryBlue,
                            AppColors.primaryBlue.withValues(alpha: 0.7),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlue.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/logo.jpg',
                        height: 50,
                        width: 50,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Bubble Wheels',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Professional Car Washing',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 80),
            FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  const SizedBox(
                    width: 35,
                    height: 35,
                    child: CircularProgressIndicator(
                      color: AppColors.primaryBlue,
                      strokeWidth: 3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Preparing your dashboard...',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}