import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'package:carwash_app/screens/owner_job_tracking_screen.dart';

/// Dedicated Job Queue screen for owners to accept/decline bookings
/// This is the central command center for job management
class OwnerJobQueueScreen extends StatefulWidget {
  const OwnerJobQueueScreen({super.key});

  @override
  State<OwnerJobQueueScreen> createState() => _OwnerJobQueueScreenState();
}

class _OwnerJobQueueScreenState extends State<OwnerJobQueueScreen> {
  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      return const Center(child: Text("Not logged in"));
    }

    print('🔍 Owner Screen Query Debug:');
    print('📱 Current Owner UID: $currentUserId');

    // Show ACCEPTED/ACTIVE jobs for this owner
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('providerId', isEqualTo: currentUserId)
          .where('status', whereIn: BookingStatus.ownerActive)
          .orderBy('date', descending: false)
          .orderBy('time', descending: false)
          .snapshots(),
      builder: (context, activeSnapshot) {
        if (activeSnapshot.hasError) {
          return Center(child: Text("Error: ${activeSnapshot.error}"));
        }

        if (!activeSnapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryBlue),
          );
        }

        final activeJobs = activeSnapshot.data?.docs ?? [];

        // If owner has active jobs, show them
        if (activeJobs.isNotEmpty) {
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: activeJobs.length,
            itemBuilder: (context, index) {
              var doc = activeJobs[index];
              var data = doc.data() as Map<String, dynamic>;
              return _buildAcceptedJobCard(context, doc.id, data);
            },
          );
        }

        // No active jobs, show pending jobs for owner to accept
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('bookings')
              .where('providerId', isEqualTo: currentUserId)
              .where('status', isEqualTo: 'pending')
              .orderBy('date', descending: false)
              .orderBy('time', descending: false)
              .snapshots(),
          builder: (context, pendingSnapshot) {
            if (pendingSnapshot.hasError) {
              print('❌ Pending Jobs Query Error: ${pendingSnapshot.error}');
              return Center(child: Text("Error: ${pendingSnapshot.error}"));
            }

            if (!pendingSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              );
            }

            final pendingJobs = pendingSnapshot.data?.docs ?? [];
            print('📦 Pending Jobs Found: ${pendingJobs.length}');

            if (pendingJobs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[300]),
                    const SizedBox(height: 15),
                    const Text(
                      "No Jobs",
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Jobs will appear here when customers book",
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: pendingJobs.length,
              itemBuilder: (context, index) {
                var doc = pendingJobs[index];
                var data = doc.data() as Map<String, dynamic>;
                return _buildPendingJobCard(context, doc.id, data);
              },
            );
          },
        );
      },
    );
  }

  /// Build card for ACCEPTED/ACTIVE jobs - tap to update status
  Widget _buildAcceptedJobCard(BuildContext context, String jobId, Map<String, dynamic> data) {
    final String customerName = (data['customerName'] as String?) ?? 'Customer';
    final String serviceName = (data['serviceName'] as String?) ?? 'Service';
    final String status = (data['status'] as String?) ?? 'accepted';
    final double totalAmount = (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final String dateStr = (data['date'] as String?) ?? 'N/A';
    final String timeStr = (data['time'] as String?) ?? 'N/A';
    final List<dynamic> selectedTasks = (data['selectedTasks'] as List?) ?? [];

    // Status color and label
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    switch (status) {
      case 'on_way':
        statusColor = Colors.purple;
        statusLabel = 'On The Way';
        statusIcon = Icons.directions_car;
        break;
      case 'arrived':
        statusColor = Colors.teal;
        statusLabel = 'Arrived';
        statusIcon = Icons.location_on;
        break;
      case 'in_progress':
        statusColor = Colors.amber;
        statusLabel = 'In Progress';
        statusIcon = Icons.construction;
        break;
      default:
        statusColor = Colors.blue;
        statusLabel = 'Accepted';
        statusIcon = Icons.check;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: statusColor.withValues(alpha: 0.3), width: 2),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OwnerJobTrackingScreen(jobId: jobId),
          ),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Customer & Status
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
                        ),
                        const SizedBox(height: 4),
                        Text(
                          serviceName,
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 14, color: statusColor),
                        const SizedBox(width: 6),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Job details
              Row(
                children: [
                  Expanded(
                    child: _buildDetailItem(Icons.calendar_today, '$dateStr @ $timeStr'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDetailItem(Icons.assignment_outlined, '${selectedTasks.length} task${selectedTasks.length != 1 ? 's' : ''}'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildDetailItem(Icons.payments, '₱${totalAmount.toStringAsFixed(2)}'),
              const SizedBox(height: 16),

              // Tap indication
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Tap to update status',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500], fontStyle: FontStyle.italic),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 14, color: Colors.grey[500]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build card for PENDING jobs - accept or decline
  Widget _buildPendingJobCard(BuildContext context, String jobId, Map<String, dynamic> data) {
    final String customerName = (data['customerName'] as String?) ?? 'Customer';
    final String serviceName = (data['serviceName'] as String?) ?? 'Service';
    final double totalAmount = (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final String dateStr = (data['date'] as String?) ?? 'N/A';
    final String timeStr = (data['time'] as String?) ?? 'N/A';
    final List<dynamic> selectedTasks = (data['selectedTasks'] as List?) ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Customer & Amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customerName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        serviceName,
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '₱${totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Job Details
            Row(
              children: [
                Expanded(
                  child: _buildDetailItem(Icons.calendar_today, '$dateStr @ $timeStr'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDetailItem(Icons.assignment_outlined, '${selectedTasks.length} task${selectedTasks.length != 1 ? 's' : ''}'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _declineJob(jobId),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'DECLINE',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _acceptJob(jobId),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'ACCEPT',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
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
  }

  Widget _buildDetailItem(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryBlue),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Future<void> _acceptJob(String jobId) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(jobId).update({
        'status': 'accepted',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Job accepted! Active job added to queue.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e))),
        );
      }
    }
  }

  Future<void> _declineJob(String jobId) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(jobId).update({
        'status': 'declined',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job declined'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e))),
        );
      }
    }
  }
}
