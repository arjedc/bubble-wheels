import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carwash_app/colors.dart';

class PendingRequestsScreen extends StatelessWidget {
  const PendingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("New Requests", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      backgroundColor: const Color(0xFFF8F9FA),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .orderBy('time', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // Get all bookings assigned to this owner
          final allBookings = (snapshot.data?.docs ?? []).toList();

          if (allBookings.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 80, color: Colors.green[200]),
                  const SizedBox(height: 16),
                  Text(
                    "All caught up!",
                    style: TextStyle(fontSize: 18, color: Colors.grey[600], fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "No pending booking requests",
                    style: TextStyle(fontSize: 13, color: Colors.grey[400]),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: allBookings.length,
            itemBuilder: (context, index) {
              var doc = allBookings[index];
              var data = doc.data() as Map<String, dynamic>;
              var bookingId = doc.id;

              return _buildRequestCard(
                context: context,
                bookingId: bookingId,
                data: data,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildRequestCard({
    required BuildContext context,
    required String bookingId,
    required Map<String, dynamic> data,
  }) {
    String customerName = data['customerName'] ?? 'Customer';
    String serviceName = data['serviceName'] ?? 'Service';
    double amount = (data['amount'] ?? 0).toDouble();
    String date = data['date'] ?? 'N/A';
    
    // Handle both Timestamp and String formats for time
    String formattedTime = 'Just now';
    var timeData = data['time'];
    if (timeData is Timestamp) {
      formattedTime = _formatTime(timeData.toDate());
    } else if (timeData is String) {
      try {
        DateTime parsedDate = DateTime.parse(timeData);
        formattedTime = _formatTime(parsedDate);
      } catch (e) {
        formattedTime = 'Just now';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          // Header Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryBlue.withValues(alpha: 0.08), AppColors.primaryBlue.withValues(alpha: 0.03)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.person_outline,
                        color: AppColors.primaryBlue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            formattedTime,
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Details Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow("Service", serviceName),
                const SizedBox(height: 12),
                _detailRow("Amount", "₱${amount.toStringAsFixed(2)}", isAmount: true),
                const SizedBox(height: 12),
                _detailRow("Date", date),
              ],
            ),
          ),
          // Action Buttons - Dynamic based on status
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _buildActionButtons(context, bookingId, data['status'] ?? 'pending'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool isAmount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: isAmount ? AppColors.primaryBlue : Colors.black87,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context, String bookingId, String currentStatus) {
    // Status progression: pending → assigned → on_way → arrived → in_progress → completed
    // Also can be rejected at pending stage
    
    switch (currentStatus) {
      case 'pending':
        return Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => _handleStatusChange(context, bookingId, 'rejected', 'Booking rejected'),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.red.withValues(alpha: 0.1),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  "REJECT",
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _handleStatusChange(context, bookingId, 'assigned', 'Booking accepted'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  elevation: 0,
                ),
                child: const Text("ACCEPT & ASSIGN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
          ],
        );
      case 'assigned':
        return ElevatedButton.icon(
          onPressed: () => _handleStatusChange(context, bookingId, 'on_way', 'Starting journey...'),
          icon: const Icon(Icons.directions_car, size: 18),
          label: const Text("START TRAVELING", style: TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            minimumSize: const Size.fromHeight(48),
            elevation: 0,
          ),
        );
      case 'on_way':
        return ElevatedButton.icon(
          onPressed: () => _handleStatusChange(context, bookingId, 'arrived', 'You have arrived'),
          icon: const Icon(Icons.location_on, size: 18),
          label: const Text("MARK ARRIVED", style: TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF9C27B0),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            minimumSize: const Size.fromHeight(48),
            elevation: 0,
          ),
        );
      case 'arrived':
        return ElevatedButton.icon(
          onPressed: () => _handleStatusChange(context, bookingId, 'in_progress', 'Washing in progress...'),
          icon: const Icon(Icons.water_drop, size: 18),
          label: const Text("START WASHING", style: TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2196F3),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            minimumSize: const Size.fromHeight(48),
            elevation: 0,
          ),
        );
      case 'in_progress':
        return ElevatedButton.icon(
          onPressed: () => _handleStatusChange(context, bookingId, 'completed', 'Booking completed!'),
          icon: const Icon(Icons.check_circle, size: 18),
          label: const Text("MARK COMPLETED", style: TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            minimumSize: const Size.fromHeight(48),
            elevation: 0,
          ),
        );
      case 'completed':
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 20),
              SizedBox(width: 8),
              Text("✓ COMPLETED", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      case 'rejected':
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cancel, color: Colors.red, size: 20),
              SizedBox(width: 8),
              Text("✗ REJECTED", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      default:
        return const SizedBox();
    }
  }

  void _handleStatusChange(BuildContext context, String bookingId, String newStatus, String message) {
    FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({'status': newStatus});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: newStatus == 'rejected' ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return "Just now";
    } else if (difference.inMinutes < 60) {
      return "${difference.inMinutes}m ago";
    } else if (difference.inHours < 24) {
      return "${difference.inHours}h ago";
    } else {
      return "${difference.inDays}d ago";
    }
  }

}
