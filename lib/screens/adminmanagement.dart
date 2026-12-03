import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/owner_row.dart';
import 'package:carwash_app/services/admin_actions.dart';

class AdminManagement extends StatelessWidget {
  const AdminManagement({super.key});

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

        final disabledCount =
            approvedDocs
                .where(
                  (d) =>
                      (d.data() as Map<String, dynamic>)['accountStatus'] ==
                      'disabled',
                )
                .length;
        final summary =
            '${approvedDocs.length} owner${approvedDocs.length == 1 ? '' : 's'}'
            '${disabledCount > 0 ? ' · $disabledCount disabled' : ''}';
        return OwnerList(
          summary: summary,
          rows: [
            for (final doc in approvedDocs)
              Builder(
                builder: (context) {
                  final data = doc.data() as Map<String, dynamic>;
                  final id = doc.id;
                  final isDisabled =
                      (data['accountStatus'] ?? 'active') == 'disabled';
                  final String ownerName =
                      data['name'] ??
                      data['businessName'] ??
                      (data['email'] as String?)?.split('@').first ??
                      'Unknown owner';
                  return OwnerRow(
                    name: ownerName,
                    detail: data['email'] ?? 'No email',
                    status: isDisabled ? 'Disabled' : 'Active',
                    statusColor:
                        isDisabled
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF16A34A),
                    trailing: PopupMenuButton(
                      onSelected: (value) {
                        if (value == 'disable') {
                          _showDisableDialog(context, id, ownerName);
                        } else if (value == 'enable') {
                          _enableOwner(context, id, ownerName);
                        } else if (value == 'delete') {
                          _confirmDelete(context, id, ownerName);
                        }
                      },
                      itemBuilder: (BuildContext context) {
                        List<PopupMenuEntry> items = [];
                        if (!isDisabled) {
                          items.add(
                            const PopupMenuItem(
                              value: 'disable',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.block,
                                    color: Colors.orange,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text('Disable'),
                                ],
                              ),
                            ),
                          );
                        } else {
                          items.add(
                            const PopupMenuItem(
                              value: 'enable',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text('Enable'),
                                ],
                              ),
                            ),
                          );
                        }
                        items.add(
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Delete',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        );
                        return items;
                      },
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  void _showDisableDialog(
    BuildContext context,
    String ownerId,
    String ownerName,
  ) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Disable Account'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Are you sure you want to disable $ownerName\'s account?'),
                const SizedBox(height: 16),
                const Text('Reason for disabling (optional):'),
                const SizedBox(height: 8),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    hintText: 'e.g., Non-payment, Violation',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  String reason =
                      reasonController.text.isEmpty
                          ? 'Disabled by admin'
                          : reasonController.text;
                  try {
                    await AdminActions.disableOwner(ownerId, reason);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$ownerName has been disabled')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
                    }
                  }
                },
                child: const Text(
                  'Disable',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }

  void _enableOwner(
    BuildContext context,
    String ownerId,
    String ownerName,
  ) async {
    try {
      await AdminActions.enableOwner(ownerId);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$ownerName has been enabled')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }

  void _confirmDelete(BuildContext context, String ownerId, String ownerName) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete Owner'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 48,
                ),
                const SizedBox(height: 12),
                Text(
                  'This will permanently delete $ownerName and all their data.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'This action cannot be undone.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    // Show loading indicator
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Deleting account...')),
                      );
                    }

                    await AdminActions.deleteOwner(ownerId);

                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).clearSnackBars();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '$ownerName has been deleted successfully',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).clearSnackBars();

                      String errorMessage = e.toString();
                      String displayMessage = errorMessage;

                      if (errorMessage.contains('permission-denied') ||
                          errorMessage.contains('Permission denied')) {
                        displayMessage =
                            'Permission Denied: Your admin account does not have delete permissions.\n\nThis requires Firestore security rules to allow admin deletion. Contact your system administrator.';
                      } else if (errorMessage.contains('not found')) {
                        displayMessage = 'Account not found or already deleted';
                      } else if (errorMessage.contains('PERMISSION_DENIED')) {
                        displayMessage =
                            'Firestore permission denied. Ensure your admin role has delete access in security rules.';
                      }

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(displayMessage),
                          backgroundColor: Colors.red,
                          duration: const Duration(seconds: 5),
                        ),
                      );
                    }
                  }
                },
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }
}
