import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'booking_details_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text("Notifications"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textMain),
        titleTextStyle: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('bookings')
              .where('userId', isEqualTo: user?.uid)
              .orderBy('time', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text(friendlyError(snapshot.error)));
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
            }

            if ((snapshot.data?.docs.isEmpty ?? true)) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.notifications_none_rounded, size: 80, color: Colors.grey[300]),
                    const SizedBox(height: 20),
                    const Text("No notifications yet", style: TextStyle(color: AppColors.textSecondary, fontSize: 18)),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: snapshot.data?.docs.length ?? 0,
              itemBuilder: (context, index) {
                var data = (snapshot.data?.docs ?? [])[index].data() as Map<String, dynamic>;
                return _buildNotificationItem(data, context);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildNotificationItem(Map<String, dynamic> data, BuildContext context) {
    String status = data['status'] ?? 'pending';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.1),
          child: Icon(Icons.notifications_active, color: AppColors.primaryBlue, size: 20),
        ),
        title: Text("Booking ${status.toUpperCase()}", 
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text("Your ${data['serviceName']} is now $status."),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: () {
          // This opens the detailed receipt view we built
          Navigator.push(context, MaterialPageRoute(
            builder: (context) => BookingDetailsScreen(bookingData: data)
          ));
        },
      ),
    );
  }
}
