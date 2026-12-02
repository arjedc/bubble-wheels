import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carwash_app/colors.dart';
import 'package:carwash_app/screens/transaction_history_screen.dart';
import 'package:carwash_app/screens/edit_owner_details_screen.dart';
import 'package:carwash_app/screens/auth_screen.dart';

class OwnerProfileScreen extends StatelessWidget {
  const OwnerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text("Business Account", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var userData = snapshot.data?.data() as Map<String, dynamic>?;

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 20),
                // Payment Status Card
                if (userData != null && userData.containsKey('nextPaymentDue'))
                  _buildPaymentStatusCard(userData),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20)],
                  ),
                  child: const CircleAvatar(
                    radius: 50,
                    backgroundColor: AppColors.primaryBlue,
                    child: Icon(Icons.store, size: 50, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  user?.email ?? "owner@carwash.com",
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 20),
                // Billing Bar
                if (userData != null)
                  _buildBillingBar(userData),
                const SizedBox(height: 20),
                // ACTION BARS
                _profileBar(
                  Icons.manage_accounts_outlined,
                  "Edit Account",
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const EditOwnerDetailsScreen()),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _profileBar(
                  Icons.receipt_long_outlined,
                  "Transaction History",
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const TransactionHistoryScreen()),
                    );
                  },
                ),
                const SizedBox(height: 30),
                _profileBar(
                  Icons.logout,
                  "Logout",
                  () => _showLogoutDialog(context),
                  isRed: true,
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBillingBar(Map<String, dynamic> userData) {
    // Get the date from Firestore
    dynamic dueData = userData['nextPaymentDue'];
    DateTime? dueDate;
    String dateText = "Not Set";

    if (dueData is Timestamp) {
      dueDate = dueData.toDate();
      dateText = "${dueDate.day}/${dueDate.month}/${dueDate.year}";
    } else if (dueData is String) {
      try {
        dueDate = DateTime.parse(dueData);
        dateText = "${dueDate.day}/${dueDate.month}/${dueDate.year}";
      } catch (e) {
        dateText = "Not Set";
      }
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: const Icon(Icons.receipt_long, color: Colors.orange),
        title: const Text("Next Payment to Admin", style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("Due Date: $dateText"),
        trailing: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text("UNPAID", style: TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold)),
        ),
        onTap: () {
          // Show payment details
        },
      ),
    );
  }

  Widget _buildPaymentStatusCard(Map<String, dynamic> userData) {
    dynamic dueData = userData['nextPaymentDue'];
    DateTime? dueDate;

    // Handle both Timestamp and String formats
    if (dueData is Timestamp) {
      dueDate = dueData.toDate();
    } else if (dueData is String) {
      try {
        dueDate = DateTime.parse(dueData);
      } catch (e) {
        dueDate = DateTime.now().add(const Duration(days: 30));
      }
    }

    bool isOverdue = dueDate != null && DateTime.now().isAfter(dueDate);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isOverdue ? Colors.red.withValues(alpha: 0.08) : Colors.green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOverdue ? Colors.red.withValues(alpha: 0.3) : Colors.green.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isOverdue ? Colors.red : Colors.green).withValues(alpha: 0.1),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (isOverdue ? Colors.red : Colors.green).withValues(alpha: 0.15),
            ),
            child: Icon(
              isOverdue ? Icons.warning_amber_rounded : Icons.check_circle_outline,
              color: isOverdue ? Colors.red : Colors.green,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOverdue ? "⚠ PAYMENT OVERDUE" : "✓ Account Active",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isOverdue ? Colors.red : Colors.green,
                  ),
                ),
                const SizedBox(height: 4),
                if (dueDate != null)
                  Text(
                    "Due: ${dueDate.day}/${dueDate.month}/${dueDate.year}",
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileBar(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isRed = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
      ),
      child: ListTile(
        leading: Icon(icon, color: isRed ? Colors.red : AppColors.primaryBlue, size: 22),
        title: Text(
          title,
          style: TextStyle(
            color: isRed ? Colors.red : Colors.black87,
            fontWeight: FontWeight.w500,
            fontSize: 15,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: Colors.grey[300],
          size: 20,
        ),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Logout?"),
        content: const Text("Are you sure you want to logout from your account?"),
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
}
