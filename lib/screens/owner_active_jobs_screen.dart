import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'package:intl/intl.dart';

/// Owner's Active Jobs Screen
/// Shows jobs filtered by current time slot with real-time status updates
/// Only displays jobs scheduled for "now" (within current hour)
/// Owner updates status: pending → accepted → on_way → arrived → in_progress → completed
class OwnerActiveJobsScreen extends StatefulWidget {
  const OwnerActiveJobsScreen({super.key});

  @override
  State<OwnerActiveJobsScreen> createState() => _OwnerActiveJobsScreenState();
}

class _OwnerActiveJobsScreenState extends State<OwnerActiveJobsScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;

  /// Check if booking time is "now" (within current hour or next 2 hours)
  bool _isTimeSlotNow(String? dateStr, String? timeStr) {
    if (dateStr == null || timeStr == null) return false;

    try {
      final now = DateTime.now();
      final bookingDate = DateTime.parse(dateStr);
      final timeParts = timeStr.split(':');
      final bookingTime = DateTime(
        bookingDate.year,
        bookingDate.month,
        bookingDate.day,
        int.parse(timeParts[0]),
        int.parse(timeParts[1]),
      );

      // Show if booking is within next 3 hours (allows for pickup time)
      final diff = bookingTime.difference(now).inMinutes;
      return diff >= -30 && diff <= 180; // Start showing 30 mins before, up to 3 hours after
    } catch (e) {
      return false;
    }
  }

  /// Format time slot display
  String _getTimeSlotDisplay(String? dateStr, String? timeStr) {
    if (dateStr == null || timeStr == null) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      final time = timeStr;
      return '${DateFormat('MMM dd').format(date)} at $time';
    } catch (e) {
      return 'N/A';
    }
  }

  /// Get status priority and color
  Map<String, dynamic> _getStatusInfo(String status) {
    final statusMap = {
      'pending': {'label': 'Pending', 'color': Colors.orange, 'icon': Icons.schedule},
      'accepted': {'label': 'Accepted', 'color': Colors.blue, 'icon': Icons.check},
      'on_way': {'label': 'On The Way', 'color': Colors.purple, 'icon': Icons.directions_car},
      'arrived': {'label': 'Arrived', 'color': Colors.teal, 'icon': Icons.location_on},
      'in_progress': {'label': 'In Progress', 'color': Colors.amber, 'icon': Icons.construction},
      'completed': {'label': 'Completed', 'color': Colors.green, 'icon': Icons.check_circle},
    };
    return statusMap[status] ?? {'label': status, 'color': Colors.grey, 'icon': Icons.help};
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return Scaffold(
        backgroundColor: AppColors.lightBg,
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
          'Active Jobs (Current Time Slot)',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('providerId', isEqualTo: currentUser!.uid)
            .where('status', whereIn: BookingStatus.active)
            .orderBy('date', descending: false)
            .orderBy('time', descending: false)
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
                  Text('Error loading jobs. ${friendlyError(snapshot.error)}',
                    style: TextStyle(fontSize: 14, color: Colors.red[600]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          // Filter jobs for current time slot
          final allDocs = snapshot.data?.docs ?? [];
          final currentTimeJobs = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final dateStr = data['date'] as String?;
            final timeStr = data['time'] as String?;
            return _isTimeSlotNow(dateStr, timeStr);
          }).toList();

          // Empty state
          if (currentTimeJobs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[300]),
                    const SizedBox(height: 20),
                    const Text(
                      'No Jobs Right Now',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textMain),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Check back when jobs are scheduled\nfor your current time slot',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Current Time: ${DateFormat('hh:mm a').format(DateTime.now())}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          // Display current time slot jobs
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: currentTimeJobs.length,
            itemBuilder: (context, index) {
              final doc = currentTimeJobs[index];
              final data = doc.data() as Map<String, dynamic>;
              final status = (data['status'] as String?) ?? 'pending';

              return _buildActiveJobCard(context, doc, data, status);
            },
          );
        },
      ),
    );
  }

  Widget _buildActiveJobCard(
    BuildContext context,
    DocumentSnapshot doc,
    Map<String, dynamic> data,
    String status,
  ) {
    final statusInfo = _getStatusInfo(status);
    final customerName = (data['customerName'] as String?) ?? 'Customer';
    final serviceName = (data['serviceName'] as String?) ?? 'Service';
    final dateStr = (data['date'] as String?) ?? '';
    final timeStr = (data['time'] as String?) ?? '';
    final totalAmount = (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final selectedTasks = (data['selectedTasks'] as List?)?.length ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: status == 'pending' ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: (statusInfo['color'] as Color).withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              (statusInfo['color'] as Color).withValues(alpha: 0.05),
            ],
          ),
        ),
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
                      color: (statusInfo['color'] as Color).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          statusInfo['icon'] as IconData,
                          size: 14,
                          color: statusInfo['color'] as Color,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          statusInfo['label'] as String,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusInfo['color'] as Color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Job Details
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  children: [
                    _buildDetailRow('📅 Date & Time', _getTimeSlotDisplay(dateStr, timeStr)),
                    const SizedBox(height: 8),
                    _buildDetailRow('🔧 Tasks', '$selectedTasks task${selectedTasks != 1 ? 's' : ''} selected'),
                    const SizedBox(height: 8),
                    _buildDetailRow('💰 Amount', '₱${totalAmount.toStringAsFixed(2)}'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Action Buttons - Status Progression
              _buildStatusProgressionButtons(context, doc.id, status),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusProgressionButtons(BuildContext context, String bookingId, String currentStatus) {
    // Define allowed next statuses
    final Map<String, List<String>> statusFlow = {
      'pending': ['accepted'],
      'accepted': ['on_way'],
      'on_way': ['arrived'],
      'arrived': ['in_progress'],
      'in_progress': ['completed'],
      'completed': [],
    };

    final nextStatuses = statusFlow[currentStatus] ?? [];

    if (nextStatuses.isEmpty && currentStatus == 'completed') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
        ),
        child: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 20),
            SizedBox(width: 12),
            Text(
              'Service Completed',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: nextStatuses.map((nextStatus) {
        final statusInfo = _getStatusInfo(nextStatus);
        return SizedBox(
          width: (MediaQuery.of(context).size.width - 48) / nextStatuses.length,
          child: ElevatedButton.icon(
            onPressed: () => _updateJobStatus(bookingId, nextStatus),
            icon: Icon(statusInfo['icon'] as IconData, size: 16),
            label: Text(
              statusInfo['label'] as String,
              style: const TextStyle(fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: statusInfo['color'] as Color,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Update job status in Firestore (syncs to customer in real-time)
  Future<void> _updateJobStatus(String bookingId, String newStatus) async {
    try {
      // Get status info for snackbar
      final statusInfo = _getStatusInfo(newStatus);

      // Update Firestore
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'status': newStatus,
        'lastStatusUpdate': FieldValue.serverTimestamp(),
        'lastStatusUpdateTime': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(statusInfo['icon'] as IconData, color: Colors.white, size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '✓ Updated to: ${statusInfo['label']}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: statusInfo['color'] as Color,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(12),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating status. ${friendlyError(e)}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
