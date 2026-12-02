import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carwash_app/colors.dart';
import 'package:intl/intl.dart';

class AdminOwnerManagementScreen extends StatelessWidget {
  const AdminOwnerManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text("Owner Management", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textMain),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'provider')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if ((snapshot.data?.docs.isEmpty ?? true)) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.business_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text("No owners registered yet", style: TextStyle(fontSize: 16, color: Colors.grey)),
                ],
              ),
            );
          }

          final owners = snapshot.data?.docs ?? [];

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: owners.length,
            itemBuilder: (context, index) {
              var ownerDoc = owners[index];
              var ownerData = ownerDoc.data() as Map<String, dynamic>;
              var ownerId = ownerDoc.id;

              String businessName = ownerData['businessName'] ?? 'Business';
              String email = ownerData['email'] ?? 'N/A';
              String accountStatus = ownerData['accountStatus'] ?? 'active';
              dynamic dueData = ownerData['nextPaymentDue'];

              DateTime? dueDate;
              if (dueData is Timestamp) {
                dueDate = dueData.toDate();
              }

              bool isOverdue = dueDate != null && DateTime.now().isAfter(dueDate);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accountStatus == 'disabled' ? Colors.red.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                    ),
                    child: Icon(
                      accountStatus == 'disabled' ? Icons.lock : Icons.check_circle,
                      color: accountStatus == 'disabled' ? Colors.red : Colors.green,
                      size: 20,
                    ),
                  ),
                  title: Text(businessName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(email, style: const TextStyle(fontSize: 12)),
                      if (dueDate != null)
                        Text(
                          "Due: ${DateFormat('dd/MM/yyyy').format(dueDate)} ${isOverdue ? '(OVERDUE)' : ''}",
                          style: TextStyle(
                            fontSize: 12,
                            color: isOverdue ? Colors.red : Colors.grey,
                            fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                    ],
                  ),
                  trailing: PopupMenuButton(
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: const Text("Set Payment Due"),
                        onTap: () => _showSetDueDateDialog(context, ownerId),
                      ),
                      PopupMenuItem(
                        child: Text(
                          accountStatus == 'disabled' ? "Activate" : "Disable",
                          style: TextStyle(color: accountStatus == 'disabled' ? Colors.green : Colors.red),
                        ),
                        onTap: () => _toggleAccountStatus(context, ownerId, accountStatus),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showSetDueDateDialog(BuildContext context, String ownerId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Set Payment Due Date"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Choose subscription period:"),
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

  void _setOwnerDueDate(BuildContext context, String ownerId, int monthsToAdd) async {
    DateTime nextDate = DateTime.now().add(Duration(days: 30 * monthsToAdd));

    await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
      'nextPaymentDue': Timestamp.fromDate(nextDate),
      'accountStatus': 'active',
      'lastPaymentDate': Timestamp.now(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Payment due date set to ${DateFormat('dd/MM/yyyy').format(nextDate)}"),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _toggleAccountStatus(BuildContext context, String ownerId, String currentStatus) async {
    String newStatus = currentStatus == 'disabled' ? 'active' : 'disabled';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Action"),
        content: Text(
          newStatus == 'disabled'
              ? "Disable this owner's account?"
              : "Activate this owner's account?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
                'accountStatus': newStatus,
              });

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Account ${newStatus == 'disabled' ? 'disabled' : 'activated'}"),
                    backgroundColor: newStatus == 'disabled' ? Colors.red : Colors.green,
                  ),
                );
              }
            },
            child: Text(
              newStatus == 'disabled' ? "Disable" : "Activate",
              style: TextStyle(color: newStatus == 'disabled' ? Colors.red : Colors.green),
            ),
          ),
        ],
      ),
    );
  }
}
