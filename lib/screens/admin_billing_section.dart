import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/owner_row.dart';

class AdminBillingSection extends StatelessWidget {
  const AdminBillingSection({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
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
        final approvedDocs =
            snapshot.data?.docs
                .where(
                  (doc) =>
                      (doc.data() as Map<String, dynamic>)['accountStatus'] !=
                      'pending',
                )
                .toList() ??
            [];

        if (approvedDocs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.storefront, size: 60, color: Colors.grey[300]),
                const SizedBox(height: 10),
                Text(
                  'No owners found',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        final paidCount =
            approvedDocs
                .where(
                  (d) =>
                      (d.data() as Map<String, dynamic>)['paymentStatus'] ==
                      'paid',
                )
                .length;
        final summary =
            '$paidCount paid · ${approvedDocs.length - paidCount} unpaid';
        return OwnerList(
          summary: summary,
          rows: [
            for (final doc in approvedDocs)
              Builder(
                builder: (context) {
                  final data = doc.data() as Map<String, dynamic>;
                  final id = doc.id;
                  final isPaid = (data['paymentStatus'] ?? 'unpaid') == 'paid';
                  final nextDueDate =
                      (data['nextPaymentDue'] as Timestamp?)?.toDate();
                  final isOverdue =
                      nextDueDate != null &&
                      DateTime.now().isAfter(nextDueDate) &&
                      !isPaid;
                  final String ownerName =
                      data['name'] ??
                      data['businessName'] ??
                      (data['email'] as String?)?.split('@').first ??
                      'Unknown owner';
                  String fmt(DateTime d) =>
                      '${d.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} ${d.year}';
                  final status =
                      isOverdue
                          ? 'Overdue since ${fmt(nextDueDate)}'
                          : isPaid
                          ? (nextDueDate != null
                              ? 'Paid · next due ${fmt(nextDueDate)}'
                              : 'Paid')
                          : (nextDueDate != null
                              ? 'Unpaid · due ${fmt(nextDueDate)}'
                              : 'Unpaid');
                  return OwnerRow(
                    name: ownerName,
                    detail: data['email'] ?? 'No email',
                    status: status,
                    statusColor:
                        isOverdue
                            ? const Color(0xFFDC2626)
                            : isPaid
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFD97706),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isPaid)
                          TextButton(
                            onPressed:
                                () => _markAsPaid(context, id, ownerName),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            ),
                            child: const Text('Mark paid'),
                          ),
                        PopupMenuButton<String>(
                          itemBuilder:
                              (BuildContext context) => [
                                const PopupMenuItem<String>(
                                  value: 'paid',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle,
                                        color: Colors.green,
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Text('Mark Paid'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'unpaid',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.schedule,
                                        color: Colors.orange,
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Text('Mark Unpaid'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'duedate',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.calendar_today,
                                        color: Colors.blue,
                                        size: 18,
                                      ),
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
                  );
                },
              ),
          ],
        );
      },
    );
  }

  void _markAsPaid(
    BuildContext context,
    String ownerId,
    String ownerName,
  ) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'paymentStatus': 'paid',
        'lastPaymentDate': Timestamp.now(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$ownerName marked as paid')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }

  void _markAsUnpaid(
    BuildContext context,
    String ownerId,
    String ownerName,
  ) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'paymentStatus': 'unpaid',
      });
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$ownerName marked as unpaid')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }

  void _showSetDueDateDialog(BuildContext context, String ownerId) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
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
                const Text(
                  'Or select period:',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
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
        await FirebaseFirestore.instance
            .collection('users')
            .doc(ownerId)
            .update({'nextPaymentDue': Timestamp.fromDate(selectedDate)});
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Due date set to ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
        }
      }
    }
  }

  Widget _buildDueDateOption(
    BuildContext context,
    String ownerId,
    String label,
    int months,
  ) {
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
          SnackBar(
            content: Text(
              'Due date set to ${newDueDate.day}/${newDueDate.month}/${newDueDate.year}',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }
}
