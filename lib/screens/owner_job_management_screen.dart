import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';

/// Job Management Screen for Owners
/// Displays pending and in-progress bookings
/// Implements state locking: when accepting a job, owner is locked into "TRACKING" mode
/// preventing acceptance of multiple simultaneous jobs
class OwnerJobManagementScreen extends StatefulWidget {
  const OwnerJobManagementScreen({super.key});

  @override
  State<OwnerJobManagementScreen> createState() => _OwnerJobManagementScreenState();
}

class _OwnerJobManagementScreenState extends State<OwnerJobManagementScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_outline, size: 60, color: Colors.grey[400]),
              const SizedBox(height: 16),
              const Text('Not logged in', style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        title: const Text(
          'Job Management',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            TabBar(
              labelColor: AppColors.primaryBlue,
              unselectedLabelColor: Colors.grey[600],
              indicatorColor: AppColors.primaryBlue,
              tabs: const [
                Tab(text: 'Pending'),
                Tab(text: 'In Progress'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _PendingJobsTab(providerId: currentUser!.uid),
                  _InProgressJobsTab(providerId: currentUser!.uid),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pending Jobs Tab - Shows available bookings to accept
class _PendingJobsTab extends StatelessWidget {
  final String providerId;

  const _PendingJobsTab({required this.providerId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('providerId', isEqualTo: providerId)
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        // Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryBlue),
          );
        }

        // Error
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
                const SizedBox(height: 16),
                Text(
                  'Error loading jobs',
                  style: TextStyle(fontSize: 16, color: Colors.red[600]),
                ),
              ],
            ),
          );
        }

        // Safe extraction
        // Sorted here: orderBy('createdAt') would hide bookings without that field.
        final docs = (snapshot.data?.docs ?? []).toList()
          ..sort((a, b) => _createdAt(b).compareTo(_createdAt(a)));

        // Empty state
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox, size: 60, color: Colors.grey[300]),
                const SizedBox(height: 16),
                const Text(
                  'No pending bookings',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain),
                ),
                const SizedBox(height: 8),
                Text(
                  'New booking requests will appear here',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        // Display jobs
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>?;
            if (data == null) return const SizedBox();

            return _buildJobCard(context, doc, data, isPending: true);
          },
        );
      },
    );
  }
}

/// In Progress Jobs Tab - Shows accepted jobs with tracking
class _InProgressJobsTab extends StatelessWidget {
  final String providerId;

  const _InProgressJobsTab({required this.providerId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('providerId', isEqualTo: providerId)
          .where('status', whereIn: BookingStatus.ownerActive)
          .snapshots(),
      builder: (context, snapshot) {
        // Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryBlue),
          );
        }

        // Error
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
                const SizedBox(height: 16),
                Text(
                  'Error loading jobs',
                  style: TextStyle(fontSize: 16, color: Colors.red[600]),
                ),
              ],
            ),
          );
        }

        // Safe extraction
        // Sorted here: orderBy('createdAt') would hide bookings without that field.
        final docs = (snapshot.data?.docs ?? []).toList()
          ..sort((a, b) => _createdAt(b).compareTo(_createdAt(a)));

        // Empty state
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: 60, color: Colors.grey[300]),
                const SizedBox(height: 16),
                const Text(
                  'No active jobs',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain),
                ),
                const SizedBox(height: 8),
                Text(
                  'You\'re all caught up!',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        // Display jobs
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>?;
            if (data == null) return const SizedBox();

            return _buildJobCard(context, doc, data, isPending: false);
          },
        );
      },
    );
  }
}

/// Job Card Builder - Displays booking details and actions
Widget _buildJobCard(
  BuildContext context,
  DocumentSnapshot doc,
  Map<String, dynamic> data, {
  required bool isPending,
}) {
  // Safe field extraction
  final String customerName = (data['customerName'] as String?) ?? 'Customer';
  final String customerPhone = (data['customerPhone'] as String?) ?? 'N/A';
  final String serviceName = (data['serviceName'] as String?) ?? 'Service';
  final String location = (data['location'] as String?) ?? 'Location N/A';
  final String bookingDate = (data['date'] as String?) ?? 'N/A';
  final String bookingTime = (data['bookingTime'] as String?) ?? 'N/A';
  final double totalAmount = _safeDoubleValue(data['totalAmount']);
  final String status = (data['status'] as String?) ?? 'pending';

  // Selected tasks
  final List<dynamic> selectedTasksRaw = (data['selectedTasks'] as List?) ?? [];
  final List<Map<String, dynamic>> selectedTasks =
      selectedTasksRaw.whereType<Map<String, dynamic>>().toList();

  return Card(
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    elevation: 2,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      serviceName,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getStatusColor(status).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _formatStatus(status),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _getStatusColor(status),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Contact info
          Row(
            children: [
              Icon(Icons.phone, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  customerPhone,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Location and timing
          Row(
            children: [
              Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  location,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 8),
              Text(
                '$bookingDate at $bookingTime',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tasks breakdown
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selected Tasks (${selectedTasks.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 8),
                if (selectedTasks.isEmpty)
                  Text(
                    'No tasks selected',
                    style: TextStyle(fontSize: 11, color: Colors.orange[600], fontStyle: FontStyle.italic),
                  )
                else
                  Column(
                    children: selectedTasks.map((task) {
                      final taskName = (task['task'] as String?) ?? 'Task';
                      final taskPrice = _safeDoubleValue(task['price']);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '• $taskName',
                                style: const TextStyle(fontSize: 11, color: AppColors.textMain),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '₱${taskPrice.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Total amount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Amount',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                '₱${totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Action buttons
          if (isPending)
            ElevatedButton(
              onPressed: () => _acceptJob(context, doc.id, data),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text(
                'Accept Job',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  onPressed: () => _completeJob(context, doc.id, data),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[600],
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text(
                    'Mark Complete',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => _cancelJob(context, doc.id),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text(
                    'Cancel Job',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red),
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// Accept job - locks owner into tracking mode
Future<void> _acceptJob(BuildContext context, String bookingId, Map<String, dynamic> data) async {
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser == null) return;

  try {
    // Check if owner already has an active job (state locking)
    final activeJobs = await FirebaseFirestore.instance
        .collection('bookings')
        .where('providerId', isEqualTo: currentUser.uid)
        .where('status', whereIn: BookingStatus.ownerActive)
        .get();

    if (activeJobs.docs.isNotEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'You have an active job. Complete it before accepting another.',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red[600],
          ),
        );
      }
      return;
    }

    // Accept booking - transition from pending to assigned
    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
      'status': 'assigned',
      'assignedTo': currentUser.uid,
      'acceptedAt': DateTime.now(),
      'updatedAt': DateTime.now(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Job accepted! You\'re now in tracking mode.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

/// Complete job - resets owner to available
Future<void> _completeJob(BuildContext context, String bookingId, Map<String, dynamic> data) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Mark Complete?'),
      content: const Text('This will mark the job as completed and you\'ll be available for new bookings.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Complete', style: TextStyle(color: Colors.green)),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  try {
    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
      'status': 'completed',
      'completedAt': DateTime.now(),
      'updatedAt': DateTime.now(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Job completed! You\'re now available for new bookings.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

/// Cancel job
Future<void> _cancelJob(BuildContext context, String bookingId) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Cancel Job?'),
      content: const Text('The customer will be notified.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep Job'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Cancel', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  try {
    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
      'status': 'cancelled',
      'cancelledAt': DateTime.now(),
      'updatedAt': DateTime.now(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job cancelled'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

/// Format status for display
String _formatStatus(String status) {
  switch (status) {
    case 'pending':
      return 'Pending';
    case 'assigned':
      return 'Accepted';
    case 'in_progress':
      return 'In Progress';
    case 'completed':
      return 'Completed';
    case 'cancelled':
      return 'Cancelled';
    default:
      return status.replaceFirst(status[0], status[0].toUpperCase());
  }
}

/// Get color for status
Color _getStatusColor(String status) {
  switch (status) {
    case 'pending':
      return Colors.orange;
    case 'assigned':
    case 'in_progress':
      return Colors.blue;
    case 'completed':
      return Colors.green;
    case 'cancelled':
      return Colors.red;
    default:
      return Colors.grey;
  }
}

/// Safe double value extraction
double _safeDoubleValue(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) {
    try {
      return double.parse(value);
    } catch (e) {
      return 0.0;
    }
  }
  return 0.0;
}


DateTime _createdAt(QueryDocumentSnapshot doc) {
  final data = doc.data() as Map<String, dynamic>;
  for (final key in ['createdAt', 'timestamp', 'time']) {
    final v = data[key];
    if (v is Timestamp) return v.toDate();
  }
  return DateTime(2000);
}
