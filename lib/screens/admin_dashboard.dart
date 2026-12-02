import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/services/admin_actions.dart';
import 'auth_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  void _logout(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Logout"),
        content: const Text("Are you sure you want to sign out from the Admin Panel?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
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
      backgroundColor: const Color(0xFFF0F7FF),
      appBar: AppBar(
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
      body: SafeArea(top: false, child: SingleChildScrollView(
        child: Column(
          children: [
            _sectionHeader("System Overview"),
            _buildStatsSection(),
            _sectionHeader("Owner Management"),
            _buildOwnerList(isBilling: false),
            _sectionHeader("Billing & Due Dates"),
            _buildOwnerList(isBilling: true),
          ],
        ),
      )),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Row(
        children: [
          Container(width: 4, height: 20, color: Colors.blue.shade900),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'provider').snapshots(),
      builder: (context, snapshot) {
        int totalOwners = 0;
        int overdueCount = 0;

        if (snapshot.hasData) {
          totalOwners = snapshot.data?.docs.length ?? 0;
          for (var doc in (snapshot.data?.docs ?? [])) {
            var data = doc.data() as Map<String, dynamic>;
            DateTime? dueDate = (data['nextPaymentDue'] as Timestamp?)?.toDate();
            if (dueDate != null && DateTime.now().isAfter(dueDate)) {
              overdueCount++;
            }
          }
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(child: _statCard("Total Shops", totalOwners.toString(), Colors.blue)),
              const SizedBox(width: 12),
              Expanded(child: _statCard("Overdue", overdueCount.toString(), Colors.red)),
            ],
          ),
        );
      },
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
      ),
      child: Column(
        children: [
          Icon(label == "Total Shops" ? Icons.storefront : Icons.warning_amber, color: color, size: 28),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildOwnerList({required bool isBilling}) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'provider')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          );
        }

        if ((snapshot.data?.docs.isEmpty ?? true)) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(Icons.storefront, size: 60, color: Colors.grey[300]),
                const SizedBox(height: 10),
                Text("No owners found", style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: snapshot.data?.docs.length ?? 0,
          itemBuilder: (context, index) {
            var doc = (snapshot.data?.docs ?? [])[index];
            var data = doc.data() as Map<String, dynamic>;
            return _ownerCard(doc.id, data, isBilling, context);
          },
        );
      },
    );
  }

  Widget _ownerCard(String id, Map<String, dynamic> data, bool isBilling, BuildContext context) {
    if (isBilling) {
      // Billing section - show payment status and due date
      DateTime? dueDate = (data['nextPaymentDue'] as Timestamp?)?.toDate();
      bool isPaid = data['paymentStatus'] == 'paid';
      String dateText = dueDate != null ? "${dueDate.day}/${dueDate.month}/${dueDate.year}" : "Not Set";
      bool isOverdue = dueDate != null && DateTime.now().isAfter(dueDate) && !isPaid;

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isOverdue ? Colors.red.shade300 : Colors.blue.shade100,
            width: isOverdue ? 2 : 1,
          ),
        ),
        child: ListTile(
          title: Text(data['name'] ?? "Owner", style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                "Due: $dateText",
                style: TextStyle(
                  color: isOverdue ? Colors.red : Colors.black87,
                  fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isPaid ? Colors.green.withValues(alpha: 0.2) : Colors.orange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isPaid ? "✓ PAID" : "⏳ UNPAID",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isPaid ? Colors.green : Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          trailing: SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 18),
                  onPressed: () => _showBillingDialog(context, id, data),
                ),
                IconButton(
                  icon: Icon(
                    Icons.check_circle,
                    size: 18,
                    color: isPaid ? Colors.green : Colors.grey,
                  ),
                  onPressed: () => _togglePaymentStatus(id, !isPaid),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      // Management section - show owner status and actions
      bool isDisabled = data['accountStatus'] == 'disabled';
      bool isAccountEnabled = data['accountEnabled'] != false; // Default true if not set

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isDisabled ? Colors.red.shade100 : Colors.blue.shade100,
          ),
        ),
        child: ListTile(
          title: Text(data['name'] ?? "Owner", style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(
            isDisabled ? "🔴 DISABLED" : isAccountEnabled ? "🟢 ACTIVE" : "🟡 ACCOUNT DISABLED",
          ),
          trailing: SizedBox(
            width: 140,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(
                    isAccountEnabled ? Icons.lock_open : Icons.lock,
                    size: 18,
                    color: isAccountEnabled ? Colors.green : Colors.red,
                  ),
                  tooltip: isAccountEnabled ? "Disable Account" : "Enable Account",
                  onPressed: () => _toggleAccountEnabled(id, !isAccountEnabled),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_sweep, size: 18, color: Colors.red),
                  tooltip: "Delete Owner",
                  onPressed: () => _confirmDelete(context, id, data['name'] ?? 'Unknown'),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  void _showBillingDialog(BuildContext context, String ownerId, Map<String, dynamic> ownerData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Manage Billing"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Select subscription period:"),
            const SizedBox(height: 16),
            ...['1 Month', '3 Months', '6 Months', '1 Year'].asMap().entries.map((e) {
              int months = [1, 3, 6, 12][e.key];
              return ListTile(
                title: Text(e.value),
                onTap: () {
                  Navigator.pop(context);
                  _setOwnerDueDate(context, ownerId, months);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _togglePaymentStatus(String ownerId, bool isPaid) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'paymentStatus': isPaid ? 'paid' : 'unpaid',
      });
    } catch (e) {
      print('Error updating payment status: $e');
    }
  }

  void _toggleAccountEnabled(String ownerId, bool isEnabled) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'accountEnabled': isEnabled,
      });
    } catch (e) {
      print('Error updating account status: $e');
    }
  }

  void _setOwnerDueDate(BuildContext context, String ownerId, int monthsToAdd) async {
    try {
      await AdminActions.extendPaymentDue(ownerId, monthsToAdd);
      DateTime nextDate = DateTime.now().add(Duration(days: 30 * monthsToAdd));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Payment extended to ${nextDate.day}/${nextDate.month}/${nextDate.year}")),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e))),
        );
      }
    }
  }

  void _confirmDelete(BuildContext context, String ownerId, String ownerName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Owner?"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text("This will permanently delete $ownerName and all their services."),
            const SizedBox(height: 8),
            const Text("This action cannot be undone.", style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              try {
                await AdminActions.deleteOwner(ownerId);
                if (!context.mounted) return;
                Navigator.pop(context);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("$ownerName deleted")),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(friendlyError(e))),
                  );
                }
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}