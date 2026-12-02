import 'package:flutter/material.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'package:intl/intl.dart';

class TransactionHistoryScreen extends StatelessWidget {
  const TransactionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      resizeToAvoidBottomInset: true, 
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text("Transaction History"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textMain),
        titleTextStyle: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('userId', isEqualTo: user?.uid)
            .where('status', whereIn: BookingStatus.closed)
            .orderBy('time', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // 1. Check for specific Errors first
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  "Database Error: ${snapshot.error.toString()}\n\nTip: Click the link in your console to create the index.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          // 2. Only show loading if it's actually waiting for the first fetch
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }
          
          // 3. Handle empty data
          if (!snapshot.hasData || (snapshot.data?.docs.isEmpty ?? true)) {
            return const Center(child: Text("No transaction history found."));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data?.docs.length ?? 0,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
              var data = (snapshot.data?.docs ?? [])[index].data() as Map<String, dynamic>;
              
              // Safe Date Mapping
              DateTime date;
              if (data['time'] != null && data['time'] is Timestamp) {
                date = (data['time'] as Timestamp).toDate();
              } else {
                date = DateTime.now(); // Fallback if date is missing or not set yet
              }
              String status = (data['status'] ?? 'pending').toString().toLowerCase();
              
              // Safe amount extraction with fallback
              double amount = ((data['totalAmount'] ?? data['amount'] ?? data['price'] ?? 0.0) as num).toDouble();

              return ListTile(
                leading: Icon(
                  status == 'completed' ? Icons.check_circle : Icons.history,
                  color: status == 'completed' ? Colors.green : Colors.orange,
                ),
                title: Text(data['serviceName'] ?? 'Service'),
                subtitle: Text(DateFormat('MMM dd, yyyy').format(date)),
                trailing: Text("₱${amount.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold)),
              );
            },
          );
        },
      ),
    );
  }
}
