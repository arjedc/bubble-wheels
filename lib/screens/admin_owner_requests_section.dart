import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/admin_actions.dart';

class AdminOwnerRequestsSection extends StatefulWidget {
  const AdminOwnerRequestsSection({super.key});

  @override
  State<AdminOwnerRequestsSection> createState() =>
      _AdminOwnerRequestsSectionState();
}

class _AdminOwnerRequestsSectionState extends State<AdminOwnerRequestsSection> {
  // Created once: building a new stream on every rebuild reset the list
  // (and its loading spinner) each time the admin switched tabs.
  late final Stream<List<DocumentSnapshot>> _requests =
      _getCombinedRequestsStream();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: const Color(0xFFFAFBFC),
        child: StreamBuilder<List<DocumentSnapshot>>(
          stream: _requests,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1F2937)),
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(child: Text(friendlyError(snapshot.error)));
            }

            final allRequests = snapshot.data ?? [];

            if (allRequests.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 80,
                      color: const Color(0xFF10B981).withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No pending requests',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'All account requests have been reviewed',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: allRequests.length,
              itemBuilder: (context, index) {
                final requestDoc = allRequests[index];
                final requestData = requestDoc.data() as Map<String, dynamic>;
                final userId = requestData['userId'] as String? ?? '';
                final requestId = requestDoc.id;
                final isOwnerRequest = requestData['businessName'] != null;

                return FutureBuilder<DocumentSnapshot?>(
                  future:
                      userId.isEmpty
                          ? Future.value(null)
                          : FirebaseFirestore.instance
                              .collection('users')
                              .doc(userId)
                              .get(),
                  builder: (context, userSnapshot) {
                    if (userSnapshot.connectionState != ConnectionState.done) {
                      return Container(
                        height: 120,
                        margin: const EdgeInsets.only(bottom: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      );
                    }

                    // Previously a missing or unreadable account hid the whole
                    // card, leaving the tab blank. Show the request anyway.
                    final found =
                        userSnapshot.data?.data() as Map<String, dynamic>?;
                    final missingAccount = found == null;
                    final userData = found ?? const <String, dynamic>{};

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFE5E7EB),
                          width: 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header with name and type badge
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              userData['name'] ??
                                                  requestData['fullName'] ??
                                                  (userData['email'] ??
                                                          requestData['email'] ??
                                                          'Unknown')
                                                      ?.toString()
                                                      .split('@')
                                                      .first,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF1F2937),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  isOwnerRequest
                                                      ? const Color(
                                                        0xFF0EA5E9,
                                                      ).withValues(alpha: 0.1)
                                                      : const Color(
                                                        0xFF8B5CF6,
                                                      ).withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              isOwnerRequest
                                                  ? 'Owner'
                                                  : 'Customer',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color:
                                                    isOwnerRequest
                                                        ? const Color(
                                                          0xFF0EA5E9,
                                                        )
                                                        : const Color(
                                                          0xFF8B5CF6,
                                                        ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        userData['email'] ??
                                            requestData['email'] ??
                                            'N/A',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF6B7280),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Request details
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (missingAccount) ...[
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF3C7),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.warning_amber_rounded,
                                            size: 18,
                                            color: Color(0xFFB45309),
                                          ),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Account not found. It may have been deleted. You can reject this request.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF92400E),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  if (isOwnerRequest) ...[
                                    _buildDetailRow(
                                      'Business Name',
                                      requestData['businessName'] ??
                                          'Not provided',
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  if (requestData['phone'] != null &&
                                      (requestData['phone'] as String)
                                          .isNotEmpty) ...[
                                    _buildDetailRow(
                                      'Phone',
                                      requestData['phone'],
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  _buildDetailRow(
                                    'Applied',
                                    _formatDate(
                                      requestData['createdAt'] as Timestamp?,
                                    ),
                                  ),
                                  if (requestData['message'] != null &&
                                      (requestData['message'] as String)
                                          .isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Message:',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF6B7280),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          requestData['message'],
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF4B5563),
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Action buttons
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed:
                                        () => _showRejectDialog(
                                          context,
                                          userId,
                                          requestId,
                                          isOwnerRequest,
                                        ),
                                    icon: const Icon(Icons.close_rounded),
                                    label: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text('Reject'),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red[700],
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      side: BorderSide(
                                        color: Colors.red[200] ?? Colors.red,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed:
                                        missingAccount
                                            ? null
                                            : () => _approveRequest(
                                              context,
                                              userId,
                                              requestId,
                                              isOwnerRequest,
                                            ),
                                    icon: const Icon(Icons.check_rounded),
                                    label: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text('Approve'),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF10B981),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF1F2937),
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'N/A';
    final date = timestamp.toDate();
    return '${date.month}/${date.day}/${date.year}';
  }

  /// Live pending requests from both collections, newest first.
  /// Listens for changes instead of re-reading both collections every 2s.
  Stream<List<DocumentSnapshot>> _getCombinedRequestsStream() {
    final controller = StreamController<List<DocumentSnapshot>>();
    var owners = <DocumentSnapshot>[];
    var customers = <DocumentSnapshot>[];
    var ownersReady = false, customersReady = false;
    final subs = <StreamSubscription>[];

    DateTime created(DocumentSnapshot d) {
      final v = (d.data() as Map<String, dynamic>?)?['createdAt'];
      return v is Timestamp ? v.toDate() : DateTime(2000);
    }

    void emit() {
      if (!ownersReady || !customersReady) return;
      controller.add(
        [...owners, ...customers]
          ..sort((a, b) => created(b).compareTo(created(a))),
      );
    }

    Query pending(String collection) => FirebaseFirestore.instance
        .collection(collection)
        .where('status', isEqualTo: 'pending');

    controller.onListen = () {
      subs.add(
        pending('owner_requests').snapshots().listen((q) {
          owners = q.docs;
          ownersReady = true;
          emit();
        }, onError: controller.addError),
      );
      subs.add(
        pending('customer_requests').snapshots().listen((q) {
          customers = q.docs;
          customersReady = true;
          emit();
        }, onError: controller.addError),
      );
    };
    controller.onCancel = () async {
      for (final s in subs) {
        await s.cancel();
      }
    };
    return controller.stream;
  }

  Future<void> _approveRequest(
    BuildContext context,
    String userId,
    String requestId,
    bool isOwnerRequest,
  ) async {
    try {
      await AdminActions.approveOwnerRequest(userId, requestId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${isOwnerRequest ? 'Owner' : 'Customer'} account approved successfully',
            ),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
  }

  void _showRejectDialog(
    BuildContext context,
    String userId,
    String requestId,
    bool isOwnerRequest,
  ) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Reject Request'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Are you sure you want to reject this application?'),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  decoration: InputDecoration(
                    hintText: 'Reason for rejection (optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  maxLines: 3,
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
                  Navigator.pop(context);
                  await _rejectRequest(
                    context,
                    userId,
                    requestId,
                    reasonController.text,
                    isOwnerRequest,
                  );
                },
                child: const Text(
                  'Reject',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _rejectRequest(
    BuildContext context,
    String userId,
    String requestId,
    String reason,
    bool isOwnerRequest,
  ) async {
    try {
      await AdminActions.rejectOwnerRequest(userId, requestId, reason);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${isOwnerRequest ? 'Owner' : 'Customer'} request rejected and account deleted',
            ),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
  }
}
