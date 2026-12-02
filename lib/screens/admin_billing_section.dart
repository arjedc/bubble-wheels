import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminBillingSection extends StatelessWidget {
  const AdminBillingSection({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'provider')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(friendlyError(snapshot.error)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        // Filter out pending accounts
        final approvedDocs = snapshot.data?.docs
            .where((doc) =>
                (doc.data() as Map<String, dynamic>)['accountStatus'] !=
                'pending')
            .toList() ??
            [];

        if (approvedDocs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.storefront, size: 60, color: Colors.grey[300]),
                const SizedBox(height: 10),
                Text('No owners found', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: approvedDocs.length,
          itemBuilder: (context, index) {
            var doc = approvedDocs[index];
            var data = doc.data() as Map<String, dynamic>;
            String id = doc.id;
            bool isPaid = (data['paymentStatus'] ?? 'unpaid') == 'paid';
            DateTime? lastPaymentDate = (data['lastPaymentDate'] as Timestamp?)?.toDate();
            DateTime? nextDueDate = (data['nextPaymentDue'] as Timestamp?)?.toDate();
            bool isOverdue = nextDueDate != null && DateTime.now().isAfter(nextDueDate) && !isPaid;
            String ownerName = data['name'] ?? data['businessName'] ?? (data['email'] as String?)?.split('@').first ?? 'Unknown owner';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isOverdue ? Colors.red.shade200 : (isPaid ? Colors.green.shade200 : Colors.orange.shade200),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOverdue ? Colors.red.withValues(alpha: 0.1) : (isPaid ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1)),
                      ),
                      child: Icon(
                        isOverdue ? Icons.warning : (isPaid ? Icons.check_circle : Icons.schedule),
                        color: isOverdue ? Colors.red : (isPaid ? Colors.green : Colors.orange),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ownerName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isPaid ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isPaid ? '✓ PAID' : '✗ UNPAID',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isPaid ? Colors.green : Colors.orange,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (lastPaymentDate != null)
                            Text(
                              'Last Paid: ${lastPaymentDate.day}/${lastPaymentDate.month}/${lastPaymentDate.year}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          if (nextDueDate != null)
                            Text(
                              'Due: ${nextDueDate.day}/${nextDueDate.month}/${nextDueDate.year}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isOverdue ? Colors.red : Colors.grey[600],
                              ),
                            ),
                          if (isOverdue)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                '⚠ OVERDUE',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      itemBuilder: (BuildContext context) => [
                        const PopupMenuItem<String>(
                          value: 'paid',
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 18),
                              SizedBox(width: 8),
                              Text('Mark Paid'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'unpaid',
                          child: Row(
                            children: [
                              Icon(Icons.schedule, color: Colors.orange, size: 18),
                              SizedBox(width: 8),
                              Text('Mark Unpaid'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'duedate',
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today, color: Colors.blue, size: 18),
                              SizedBox(width: 8),
                              Text('Set Due Date'),
                            ],
                          ),
                        ),
                      ],
                      onSelected: (String value) {
                        if (value == 'paid') {
                          _markAsPaid(context, id, ownerName);
                        } else if (value == 'unpaid') {
                          _markAsUnpaid(context, id, ownerName);
                        } else if (value == 'duedate') {
                          _showSetDueDateDialog(context, id);
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _markAsPaid(BuildContext context, String ownerId, String ownerName) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'paymentStatus': 'paid',
        'lastPaymentDate': Timestamp.now(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$ownerName marked as paid')),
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

  void _markAsUnpaid(BuildContext context, String ownerId, String ownerName) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'paymentStatus': 'unpaid',
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$ownerName marked as unpaid')),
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

  void _showSetDueDateDialog(BuildContext context, String ownerId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Payment Due Date'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Choose how to set the due date:'),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Select Exact Date'),
              leading: const Icon(Icons.calendar_today),
              onTap: () {
                Navigator.pop(context);
                _pickExactDate(context, ownerId);
              },
            ),
            const Divider(),
            const Text('Or select period:', style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 12),
            _buildDueDateOption(context, ownerId, '1 Month', 1),
            _buildDueDateOption(context, ownerId, '3 Months', 3),
            _buildDueDateOption(context, ownerId, '6 Months', 6),
            _buildDueDateOption(context, ownerId, '12 Months', 12),
          ],
        ),
      ),
    );
  }

  void _pickExactDate(BuildContext context, String ownerId) async {
    DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );

    if (selectedDate != null && context.mounted) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
          'nextPaymentDue': Timestamp.fromDate(selectedDate),
        });
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Due date set to ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}')),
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
  }

  Widget _buildDueDateOption(BuildContext context, String ownerId, String label, int months) {
    return ListTile(
      title: Text(label, style: const TextStyle(fontSize: 14)),
      onTap: () {
        Navigator.pop(context);
        _setDueDate(context, ownerId, months);
      },
    );
  }

  void _setDueDate(BuildContext context, String ownerId, int months) async {
    try {
      DateTime newDueDate = DateTime.now().add(Duration(days: 30 * months));
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'nextPaymentDue': Timestamp.fromDate(newDueDate),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Due date set to ${newDueDate.day}/${newDueDate.month}/${newDueDate.year}')),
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
}