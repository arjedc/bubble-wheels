import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_screen.dart';
import 'package:carwash_app/colors.dart';

class OwnerQueueScreen extends StatelessWidget {
  const OwnerQueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.primaryBlue,
        title: const Text("Booking Queue", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
            icon: const Icon(Icons.logout, color: Colors.white),
          )
        ],
      ),
      body: SafeArea(top: false, child: Column(
        children: [
          _buildBusinessSummary(),
          Expanded(child: _buildBookingQueue()),
        ],
      )),
    );
  }

  Widget _buildBusinessSummary() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('time', isGreaterThan: Timestamp.fromDate(
              DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)))
          .snapshots(),
      builder: (context, snapshot) {
        int totalWashes = 0;
        double totalRevenue = 0;

        if (snapshot.hasData) {
          for (var doc in (snapshot.data?.docs ?? [])) {
            var data = doc.data() as Map<String, dynamic>;
            if (data['status'] == 'completed') {
              totalWashes++;
              totalRevenue += (data['price'] ?? 0).toDouble();
            }
          }
        }

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem("Today's Jobs", totalWashes.toString(), Icons.local_car_wash),
              Container(width: 1, height: 40, color: Colors.white24),
              _buildStatItem("Revenue", "₱${totalRevenue.toStringAsFixed(0)}", Icons.payments),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 5),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
      ],
    );
  }

  Widget _buildBookingQueue() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .orderBy('status')
          .orderBy('time', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
        }

        if ((snapshot.data?.docs.isEmpty ?? true)) {
          return _buildEmptyState();
        }

        // Separate active and completed bookings
        final activeDocs = <QueryDocumentSnapshot>[];
        final completedDocs = <QueryDocumentSnapshot>[];

        for (var doc in (snapshot.data?.docs ?? [])) {
          var data = doc.data() as Map<String, dynamic>;
          if (data['status'] == 'completed') {
            completedDocs.add(doc);
          } else {
            activeDocs.add(doc);
          }
        }

        // Combine: Active bookings first, then completed at the bottom
        final allDocs = [...activeDocs, ...completedDocs];

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: allDocs.length,
          itemBuilder: (context, index) {
            var doc = allDocs[index];
            var data = doc.data() as Map<String, dynamic>;
            
            // Show a divider before completed section
            if (index == activeDocs.length && activeDocs.isNotEmpty) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      children: [
                        Expanded(child: Container(height: 1, color: Colors.grey[300])),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            "Completed Bookings",
                            style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500, fontSize: 12),
                          ),
                        ),
                        Expanded(child: Container(height: 1, color: Colors.grey[300])),
                      ],
                    ),
                  ),
                  _buildBookingCard(context, doc.id, data),
                ],
              );
            }
            
            return _buildBookingCard(context, doc.id, data);
          },
        );
      },
    );
  }

  Widget _buildBookingCard(BuildContext context, String id, Map<String, dynamic> data) {
    String status = data['status'] ?? 'pending';
    String service = data['serviceName'] ?? 'Service';
    double price = (data['price'] ?? 0).toDouble();
    bool hasWater = data['hasWater'] ?? true;

    // Determine icon and color based on status
    IconData statusIcon = Icons.access_time_rounded;
    Color statusColor = Colors.orange;
    
    if (status == 'pending') {
      statusIcon = Icons.access_time_rounded;
      statusColor = Colors.orange;
    } else if (status == 'accepted') {
      statusIcon = Icons.local_shipping;
      statusColor = Colors.blue;
    } else if (status == 'completed') {
      statusIcon = Icons.check_circle;
      statusColor = Colors.green;
    } else if (status == 'declined') {
      statusIcon = Icons.cancel;
      statusColor = Colors.red;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: ExpansionTile(
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.1),
          child: Icon(statusIcon, color: statusColor, size: 20),
        ),
        title: Text(service, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text("₱${price.toStringAsFixed(2)}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      hasWater ? Icons.check_circle : Icons.warning_rounded,
                      color: hasWater ? Colors.green : Colors.red,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      hasWater ? "Water Available on Site" : "NO WATER - Bring supply",
                      style: TextStyle(
                        color: hasWater ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  "Time: ${_formatDate(data['time'])}",
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 16),
                _buildActionButtons(context, id, status),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, String docId, String status) {
    if (status == 'pending') {
      return Row(
        children: [
          Expanded(
            child: _buildActionBtn(
              context,
              docId,
              'accepted',
              Colors.green,
              Icons.check_circle,
              "Accept",
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildActionBtn(
              context,
              docId,
              'declined',
              Colors.red.shade400,
              Icons.cancel,
              "Decline",
            ),
          ),
        ],
      );
    } else if (status == 'accepted') {
      return SizedBox(
        width: double.infinity,
        child: _buildActionBtn(
          context,
          docId,
          'completed',
          AppColors.primaryBlue,
          Icons.payment,
          "Complete & Receive Payment",
          isLarge: true,
        ),
      );
    } else if (status == 'completed') {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green, width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 20),
            const SizedBox(width: 8),
            const Text(
              "✅ Transaction Completed & Paid",
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          "Status: ${status.toUpperCase()}",
          style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w500),
          textAlign: TextAlign.center,
        ),
      );
    }
  }

  Widget _buildActionBtn(
    BuildContext context,
    String docId,
    String newStatus,
    Color color,
    IconData icon,
    String label, {
    bool isLarge = false,
  }) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: EdgeInsets.symmetric(
          vertical: isLarge ? 16 : 12,
          horizontal: 12,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: isLarge ? 4 : 2,
      ),
      icon: Icon(icon, color: Colors.white, size: isLarge ? 24 : 18),
      label: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: isLarge ? 15 : 13,
        ),
      ),
      onPressed: () => _updateStatus(context, docId, newStatus),
    );
  }

  void _updateStatus(BuildContext context, String id, String status) {
    FirebaseFirestore.instance.collection('bookings').doc(id).update({'status': status});

    String message = '';
    Color bgColor = Colors.blue;

    if (status == 'completed') {
      message = '✅ Payment Received! Transaction Complete';
      bgColor = Colors.green;
    } else if (status == 'accepted') {
      message = '✓ Booking Accepted';
      bgColor = Colors.blue;
    } else if (status == 'declined') {
      message = '✗ Booking Declined';
      bgColor = Colors.red;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        duration: const Duration(seconds: 3),
        backgroundColor: bgColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 20),
          const Text("No active bookings", style: TextStyle(color: AppColors.textSecondary, fontSize: 18)),
          const SizedBox(height: 10),
          const Text("All done for now!", style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null || timestamp is! Timestamp) return "Just now";
    DateTime date = timestamp.toDate();
    return "${date.hour}:${date.minute.toString().padLeft(2, '0')} ${date.hour >= 12 ? 'PM' : 'AM'}";
  }
}
