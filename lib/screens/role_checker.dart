import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'customer_home.dart';
import 'auth_screen.dart';
import 'owner_main_nav.dart';
import 'admin_dashboard.dart';
import 'pending_approval_screen.dart';
import 'account_disabled_screen.dart';

class RoleChecker extends StatelessWidget {
  const RoleChecker({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const AuthScreen();

    return StreamBuilder<DocumentSnapshot>(
      // Listen to the specific user document in Firestore
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        // 1. Show loading while fetching data
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Color(0xFF1976D2))),
          );
        }

        // 2. Error handling
        if (snapshot.hasError || !snapshot.hasData || !(snapshot.data?.exists ?? false)) {
          return const Scaffold(
            body: Center(child: Text("Error fetching user data. Please relogin.")),
          );
        }

        // 3. Extract the role, status and route the user
        // DocumentSnapshot.get throws on a missing field, so read the map instead.
        final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        final String role = data['role'] ?? 'customer';
        final String accountStatus = data['accountStatus'] ?? 'active';

        // Check if account is pending approval (for providers)
        if (accountStatus == 'pending') {
          return const PendingApprovalScreen();
        }
        if (accountStatus == 'disabled') {
          return const AccountDisabledScreen();
        }

        if (role == 'admin') {
          return const AdminDashboard();
        } else if (role == 'provider' || role == 'owner') {
          return const OwnerMainNav();
        } else {
          return const CustomerHomeScreen();
        }
      },
    );
  }
}