import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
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

/// Lets the Overview's "Needs attention" rows jump to another admin tab.
final ValueNotifier<int> adminTab = ValueNotifier<int>(0);

/// Live count of pending sign-up requests, for the Requests badge and Overview.
Stream<int> pendingRequestCount() {
  final controller = StreamController<int>();
  var owners = 0, customers = 0;
  final subs = <StreamSubscription>[];
  Query pending(String c) => FirebaseFirestore.instance
      .collection(c)
      .where('status', isEqualTo: 'pending');
  controller.onListen = () {
    subs.add(
      pending('owner_requests').snapshots().listen((q) {
        owners = q.size;
        controller.add(owners + customers);
      }, onError: (_) {}),
    );
    subs.add(
      pending('customer_requests').snapshots().listen((q) {
        customers = q.size;
        controller.add(owners + customers);
      }, onError: (_) {}),
    );
  };
  controller.onCancel = () async {
    for (final s in subs) {
      await s.cancel();
    }
  };
  return controller.stream;
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  static const _titles = ['Overview', 'Requests', 'Owners', 'Billing'];
  late final Stream<int> _pending = pendingRequestCount();

  final List<Widget> _sections = [
    const AdminStatsSection(),
    const AdminOwnerRequestsSection(),
    const AdminManagement(),
    const AdminBillingSection(),
  ];

  @override
  void initState() {
    super.initState();
    adminTab.value = 0;
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Confirm Logout"),
            content: const Text(
              "Are you sure you want to sign out from the Admin Panel?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(
                      context,
                      rootNavigator: true,
                    ).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (context) => const AuthScreen(),
                      ),
                      (route) => false,
                    );
                  }
                },
                child: const Text(
                  "Logout",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: adminTab,
      builder:
          (context, index, _) => Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              titleSpacing: 20,
              title: Text(_titles[index]),
              actions: [
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout),
                ),
                const SizedBox(width: 4),
              ],
            ),
            // Keep every section alive so switching tabs doesn't reload its data.
            body: FadeIndexedStack(index: index, children: _sections),
            bottomNavigationBar: StreamBuilder<int>(
              stream: _pending,
              builder: (context, snap) {
                final waiting = snap.data ?? 0;
                return NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: (i) => adminTab.value = i,
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.space_dashboard_outlined),
                      selectedIcon: Icon(Icons.space_dashboard),
                      label: 'Overview',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: waiting > 0,
                        label: Text('$waiting'),
                        child: const Icon(Icons.inbox_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: waiting > 0,
                        label: Text('$waiting'),
                        child: const Icon(Icons.inbox),
                      ),
                      label: 'Requests',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.storefront_outlined),
                      selectedIcon: Icon(Icons.storefront),
                      label: 'Owners',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long),
                      label: 'Billing',
                    ),
                  ],
                );
              },
            ),
          ),
    );
  }
}
