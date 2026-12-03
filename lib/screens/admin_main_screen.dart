import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/screens/admin_stats_section.dart';
import 'package:carwash_app/screens/adminmanagement.dart';
import 'package:carwash_app/screens/admin_billing_section.dart';
import 'package:carwash_app/screens/admin_owner_requests_section.dart';
import 'auth_screen.dart';
import '../widgets/motion.dart';

class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});

  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _sections = [
    const AdminStatsSection(),
    const AdminOwnerRequestsSection(),
    const AdminManagement(),
    const AdminBillingSection(),
  ];

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Logout"),
        content: const Text("Are you sure you want to sign out from the Admin Panel?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text("Logout", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text("Admin Panel", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade900,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout, color: Colors.white),
          )
        ],
      ),
      // Keep every section alive so switching tabs doesn't reload its data.
      body: FadeIndexedStack(index: _selectedIndex, children: _sections),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue.shade900,
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.analytics), label: "Overview"),
          BottomNavigationBarItem(icon: Icon(Icons.app_registration), label: "Requests"),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: "Manage"),
          BottomNavigationBarItem(icon: Icon(Icons.payments), label: "Billing"),
        ],
      ),
    );
  }
}

