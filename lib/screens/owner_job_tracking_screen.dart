import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carwash_app/colors.dart';

/// Owner's Live Control Panel for real-time job tracking and status updates
/// All status updates are instantly synced to Firestore, triggering customer UI updates
class OwnerJobTrackingScreen extends StatefulWidget {
  final String jobId;
  const OwnerJobTrackingScreen({required this.jobId, super.key});

  @override
  State<OwnerJobTrackingScreen> createState() => _OwnerJobTrackingScreenState();
}

class _OwnerJobTrackingScreenState extends State<OwnerJobTrackingScreen> {
  bool _isUpdating = false;

  /// Real-time Firestore write to sync status changes instantly to customer
  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isUpdating = true);
    try {
      // Write status immediately to Firestore
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.jobId)
          .update({
        'status': newStatus,
        'lastStatusUpdate': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ Updated to: $newStatus'),
            backgroundColor: Colors.green,
            duration: const Duration(milliseconds: 1500),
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
    } finally {
      setState(() => _isUpdating = false);
    }
  }

  /// Complete the job and unlock owner for next booking
  Future<void> _completeJob() async {
    // Confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Complete Service?"),
        content: const Text("Mark this service as completed? After this, you'll be available for new bookings."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text("Complete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isUpdating = true);
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.jobId)
          .update({
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Service Completed! You are now available.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        
        // Return to job queue after a brief delay
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) Navigator.pop(context);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e))),
        );
      }
    } finally {
      setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        elevation: 0,
        title: const Text(
          "Live Control Panel",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .doc(widget.jobId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            );
          }

          var data = snapshot.data?.data() as Map<String, dynamic>?;
          String status = (data?['status'] as String?) ?? 'assigned';
          String customerName = (data?['customerName'] as String?) ?? 'Customer';
          String serviceName = (data?['serviceName'] as String?) ?? 'Service';
          String location = (data?['location'] as String?) ?? 'Location';
          String vehicleType = (data?['vehicleType'] as String?) ?? 'Vehicle';
          double totalAmount = ((data?['totalAmount'] ?? data?['amount'] as num?) ?? 0).toDouble();
          String date = (data?['date'] as String?) ?? 'N/A';
          String time = (data?['time'] as String?) ?? 'N/A';
          
          // Extract selected tasks
          List<Map<String, dynamic>> selectedTasks = [];
          var tasksData = (data?['selectedTasks'] as List?) ?? [];
          for (var task in tasksData) {
            if (task is Map<String, dynamic>) {
              selectedTasks.add(task);
            }
          }
          
          // Calculate total time (default 30 mins per task if not specified)
          int totalTimeMinutes = 0;
          for (var task in selectedTasks) {
            int taskTime = (task['estimatedTime'] as int?) ?? 30;
            totalTimeMinutes += taskTime;
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                // Real-time Progress Bar
                _buildProgressBar(status),

                SizedBox(
                  width: double.infinity,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Customer & Job Info Card
                        _buildInfoCard(
                          customerName,
                          serviceName,
                          vehicleType,
                          location,
                          date,
                          time,
                          totalAmount,
                          totalTimeMinutes,
                        ),
                        const SizedBox(height: 24),
                        
                        // Tasks Details
                        if (selectedTasks.isNotEmpty) ...[
                          _buildTasksSection(selectedTasks, totalAmount, totalTimeMinutes),
                          const SizedBox(height: 24),
                        ],

                        // Live Control Panel: Status Buttons
                        _buildLiveControlPanel(status),
                        const SizedBox(height: 24),

                        // Service Progress Timeline
                        _buildProgressTimeline(status),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Real-time progress bar showing service stages
  Widget _buildProgressBar(String currentStatus) {
    final stages = ['pending', 'accepted', 'on_way', 'arrived', 'in_progress', 'completed'];
    final currentIndex = stages.indexOf(currentStatus);
    final progress = currentIndex >= 0 ? (currentIndex + 1) / stages.length : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      color: AppColors.primaryBlue.withValues(alpha: 0.1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Service Progress',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Animated progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(
                _getStatusColor(currentStatus),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _getStatusLabel(currentStatus),
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  /// Customer and job information card
  Widget _buildInfoCard(
    String customerName,
    String serviceName,
    String vehicleType,
    String location,
    String date,
    String time,
    double totalAmount,
    int totalTimeMinutes,
  ) {
    String totalTime = totalTimeMinutes >= 60 
        ? '${(totalTimeMinutes ~/ 60)}h ${totalTimeMinutes % 60}m'
        : '${totalTimeMinutes}m';
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customerName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      serviceName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
            const SizedBox(height: 16),
            Divider(color: Colors.grey[300]),
            const SizedBox(height: 12),
            _buildDetailRow(Icons.directions_car, vehicleType),
            const SizedBox(height: 8),
            _buildDetailRow(Icons.location_on, location),
            const SizedBox(height: 8),
            _buildDetailRow(Icons.calendar_today, '$date at $time'),
            const SizedBox(height: 8),
            _buildDetailRow(Icons.access_time, 'Est. $totalTime'),
          ],
        ),
      ),
    );
  }

  /// Detail row with icon and text
  Widget _buildDetailRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryBlue),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  /// Live Control Panel with state-based action buttons
  Widget _buildLiveControlPanel(String currentStatus) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Live Control Panel',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 12),

        // Status buttons - each triggers instant Firestore write
        if (currentStatus == 'pending') ...[
          _buildStatusButton(
            'Accept & Start En Route',
            Icons.check_circle,
            Colors.blue,
            () => _updateStatus('accepted'),
          ),
        ] else if (currentStatus == 'accepted') ...[
          _buildStatusButton(
            'On the Way to Customer',
            Icons.directions_car,
            Colors.blue,
            () => _updateStatus('on_way'),
          ),
        ] else if (currentStatus == 'on_way') ...[
          _buildStatusButton(
            'Arrived at Location',
            Icons.location_on,
            Colors.purple,
            () => _updateStatus('arrived'),
          ),
        ] else if (currentStatus == 'arrived') ...[
          _buildStatusButton(
            'Cleaning in Progress',
            Icons.cleaning_services,
            Colors.orange,
            () => _updateStatus('in_progress'),
          ),
        ] else if (currentStatus == 'in_progress') ...[
          _buildStatusButton(
            'Service Completed',
            Icons.check_circle,
            Colors.green,
            _completeJob,
          ),
        ] else if (currentStatus == 'completed') ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Service Completed',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      Text(
                        'You are now available for new bookings',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Large, prominent status button
  Widget _buildStatusButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: ElevatedButton.icon(
        onPressed: _isUpdating ? null : onPressed,
        icon: Icon(icon, size: 24),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey[400],
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  /// Service progress timeline
  Widget _buildProgressTimeline(String currentStatus) {
    final stages = [
      ('pending', 'Pending', Icons.hourglass_empty),
      ('accepted', 'Accepted', Icons.check),
      ('on_way', 'On the Way', Icons.directions_car),
      ('arrived', 'Arrived', Icons.location_on),
      ('in_progress', 'In Progress', Icons.cleaning_services),
      ('completed', 'Completed', Icons.check_circle),
    ];

    final statusOrder = ['pending', 'accepted', 'on_way', 'arrived', 'in_progress', 'completed'];
    int currentIndex = statusOrder.indexOf(currentStatus);
    if (currentIndex == -1) currentIndex = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Service Timeline',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(stages.length, (index) {
          bool isCompleted = index <= currentIndex;
          bool isCurrent = index == currentIndex;
          var stage = stages[index];

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                // Timeline dot
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted
                        ? _getStatusColor(stage.$1)
                        : Colors.grey[300],
                    border: isCurrent
                        ? Border.all(
                            color: _getStatusColor(stage.$1),
                            width: 3,
                          )
                        : null,
                  ),
                  child: Icon(
                    stage.$3,
                    size: 20,
                    color: isCompleted ? Colors.white : Colors.grey,
                  ),
                ),
                const SizedBox(width: 12),
                // Timeline label
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stage.$2,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                          color: isCurrent
                              ? _getStatusColor(stage.$1)
                              : Colors.grey[600],
                        ),
                      ),
                      if (isCurrent)
                        Text(
                          'Currently active',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  /// Get color based on status
  Color _getStatusColor(String status) {
    switch (status) {
      case 'assigned':
        return Colors.green;
      case 'on_way':
        return Colors.blue;
      case 'arrived':
        return Colors.purple;
      case 'in_progress':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  /// Get friendly label for status
  String _getStatusLabel(String status) {
    switch (status) {
      case 'assigned':
        return 'Service assigned to washer';
      case 'on_way':
        return 'Washer is traveling to location';
      case 'arrived':
        return 'Washer has arrived at location';
      case 'in_progress':
        return 'Cleaning service in progress';
      case 'completed':
        return 'Service completed successfully';
      default:
        return 'Status unknown';
    }
  }

  /// Tasks section displaying all selected services
  Widget _buildTasksSection(
    List<Map<String, dynamic>> tasks,
    double totalAmount,
    int totalTimeMinutes,
  ) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Services (${tasks.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...tasks.asMap().entries.map((entry) {
              int index = entry.key;
              var task = entry.value;
              String taskName = (task['name'] as String?) ?? 'Task ${index + 1}';
              double taskPrice = ((task['price'] as num?) ?? 0).toDouble();
              int taskTime = (task['estimatedTime'] as int?) ?? 30;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            taskName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMain,
                            ),
                          ),
                          Text(
                            '~${taskTime}min',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₱${taskPrice.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
            Divider(color: Colors.grey[300]),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Time',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${(totalTimeMinutes ~/ 60) > 0 ? '${(totalTimeMinutes ~/ 60)}h ' : ''}${totalTimeMinutes % 60}m',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
