import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'package:carwash_app/screens/customer_home.dart';
import 'package:carwash_app/screens/service_rating_screen.dart';

class ActiveTrackingScreen extends StatelessWidget {
  const ActiveTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text("User not logged in")),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        centerTitle: false,
        foregroundColor: Colors.black,
        title: const Text(
          "Live Booking Tracker",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: AppColors.textMain, letterSpacing: -0.5),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('userId', isEqualTo: uid)
            .orderBy('time', descending: true)
            .limit(1)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || (snapshot.data?.docs.isEmpty ?? true)) {
            return _buildNoActiveBooking(context);
          }

          var bookingDoc = (snapshot.data?.docs.isNotEmpty ?? false) ? snapshot.data!.docs.first : null;
          if (bookingDoc == null) {
            return _buildNoActiveBooking(context);
          }
          
          var data = bookingDoc.data() as Map<String, dynamic>;
          String status = data['status'] ?? 'pending';
          String bookingId = bookingDoc.id;

          // If completed and not rated, show rating screen
          if (status == 'completed' && data['rating'] == null) {
            String serviceName = (data['serviceName'] as String?) ?? 'Service';
            String providerName = (data['providerName'] as String?) ?? 'Service Provider';
            
            return ServiceRatingScreen(
              bookingId: bookingId,
              serviceName: serviceName,
              providerName: providerName,
            );
          }

          // If completed and already rated, show no active booking
          if (status == 'completed') {
            return _buildNoActiveBooking(context);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusHeader(data, status),
                const SizedBox(height: 30),
                _buildServiceDetails(data),
                const SizedBox(height: 30),
                _buildSixStageTimeline(status),
                const SizedBox(height: 30),
                _buildLocationSection(data['location'] ?? 'Not provided'),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildNoActiveBooking(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Elegant Icon Container
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  border: Border.all(
                    color: AppColors.primaryBlue.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.directions_car_outlined,
                  size: 60,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(height: 32),

              // Heading
              const Text(
                "No Active Service",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Subheading
              Text(
                "You don't have an active booking right now. Book a service to get started!",
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              // CTA Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => customerTab.value = 0,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 4,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline, size: 20),
                      SizedBox(width: 8),
                      Text(
                        "Book a Service Now",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusHeader(Map<String, dynamic> data, String status) {
    bool isPending = status == 'pending';
    Color headerColor = isPending ? Colors.orange.shade100 : Colors.blue.shade100;
    Color borderColor = isPending ? Colors.orange.shade300 : Colors.blue.shade300;
    IconData headerIcon = isPending ? Icons.hourglass_empty : Icons.check_circle_outline;
    Color iconColor = isPending ? Colors.orange : Colors.blue;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: headerColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(headerIcon, size: 28, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isPending ? "Waiting for Acceptance..." : "Booking Confirmed",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            data['serviceName'] ?? 'Service',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "₱${((data['amount'] ?? 0) as num).toStringAsFixed(2)}",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
              ),
              Text(
                "${data['date'] ?? 'N/A'} at ${data['time'] ?? 'N/A'}",
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceDetails(Map<String, dynamic> data) {
    String providerName = (data['providerName'] as String?) ?? 'Service Provider';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailRow("Provider", providerName),
          const Divider(height: 16),
          _buildDetailRow("Service Type", data['serviceType'] ?? 'Standard'),
          const Divider(height: 16),
          _buildDetailRow("Vehicle", data['vehicleType'] ?? 'Not specified'),
          const Divider(height: 16),
          _buildDetailRow("Location", data['location'] ?? 'Not provided'),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildSixStageTimeline(String currentStatus) {
    // Status stages: pending, accepted, on_way, arrived, in_progress, completed
    List<Map<String, dynamic>> stages = [
      {"key": "pending", "label": "You Booked", "icon": Icons.check_circle},
      {"key": "accepted", "label": "Washer Accepted", "icon": Icons.person_add},
      {"key": "on_way", "label": "On the Way", "icon": Icons.directions_car},
      {"key": "arrived", "label": "Arrived at Location", "icon": Icons.location_on},
      {"key": "in_progress", "label": "Cleaning in Progress", "icon": Icons.water_drop},
      {"key": "completed", "label": "Service Completed", "icon": Icons.done_all},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Live Progress",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
        ),
        const SizedBox(height: 16),
        ...stages.asMap().entries.map((entry) {
          int index = entry.key;
          var stage = entry.value;
          bool isActive = _isStageActive(currentStatus, stage['key']);
          bool isCompleted = _isStageCompleted(currentStatus, stage['key']);

          return Column(
            children: [
              _buildTimelineStage(stage['label'], stage['icon'], isActive, isCompleted),
              if (index < stages.length - 1)
                Padding(
                  padding: const EdgeInsets.only(left: 20),
                  child: Container(
                    height: 24,
                    width: 2,
                    color: isCompleted ? Colors.green : Colors.grey.shade300,
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }

  bool _isStageActive(String current, String target) {
    return current == target;
  }

  bool _isStageCompleted(String current, String target) {
    List<String> order = ['pending', 'accepted', 'on_way', 'arrived', 'in_progress', 'completed'];
    int currentIndex = order.indexOf(current);
    int targetIndex = order.indexOf(target);
    return currentIndex > targetIndex;
  }

  Widget _buildTimelineStage(String label, IconData icon, bool isActive, bool isCompleted) {
    Color stageColor = isCompleted ? Colors.green : (isActive ? AppColors.primaryBlue : Colors.grey);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: stageColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: stageColor, width: 2),
            ),
            child: Icon(icon, size: 20, color: stageColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isActive ? Colors.black87 : Colors.grey,
              ),
            ),
          ),
          if (isCompleted)
            const Icon(Icons.check, size: 18, color: Colors.green),
        ],
      ),
    );
  }

  Widget _buildLocationSection(String location) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.location_on, color: AppColors.primaryBlue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Service Location", style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  location,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
