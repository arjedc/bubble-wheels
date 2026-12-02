import 'package:flutter/material.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'package:carwash_app/screens/auth_screen.dart';
import 'package:carwash_app/screens/owner_job_management_screen.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: "Dashboard"),
            Tab(icon: Icon(Icons.assignment), text: "Management"),
            Tab(icon: Icon(Icons.person), text: "Profile"),
          ],
          indicatorColor: AppColors.primaryBlue,
          labelColor: AppColors.primaryBlue,
          unselectedLabelColor: Colors.grey[600],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Dashboard Tab
              Column(
                children: [
                  _buildBusinessSummary(),
                  Expanded(child: _buildBookingList()),
                ],
              ),
              // Management Tab (Job Queue)
              _buildJobManagement(),
              // Profile Tab
              _buildOwnerProfile(),
            ],
          ),
        ),
      ],
    );
  }

  // --- UI COMPONENTS ---

  // Owner Profile Tab
  Widget _buildOwnerProfile() {
    final currentUser = FirebaseAuth.instance.currentUser;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primaryBlue,
                  ),
                  child: const Icon(Icons.business, size: 40, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Service Provider",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        currentUser?.email ?? "Not set",
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Account Settings
          const Text(
            "Account",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.email, size: 20, color: Colors.grey[600]),
                        const SizedBox(width: 12),
                        Text(
                          "Email",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Logout Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) {
                  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const AuthScreen()),
                    (route) => false,
                  );
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text("Logout"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildBookingList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('status', isNotEqualTo: 'completed')
          .orderBy('status')
          .orderBy('time', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
        }

        // Safe access to docs
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var doc = docs[index];
            var data = doc.data() as Map<String, dynamic>?;
            if (data == null) return const SizedBox();
            return _buildBookingCard(context, doc.id, data);
          },
        );
      },
    );
  }

  Widget _buildBookingCard(BuildContext context, String id, Map<String, dynamic> data) {
    String status = (data['status'] as String?) ?? 'pending';
    String service = (data['serviceName'] as String?) ?? 'Service';
    double price = ((data['price'] as num?)?.toDouble() ?? 0.0);
    bool hasWater = (data['hasWater'] as bool?) ?? true; // Water availability check

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: ExpansionTile(
        shape: const Border(), // Removes default divider lines
        leading: CircleAvatar(
          backgroundColor: (status == 'pending' ? Colors.orange : Colors.blue).withValues(alpha: 0.1),
          child: Icon(
            status == 'pending' ? Icons.access_time_rounded : Icons.local_shipping, 
            color: status == 'pending' ? Colors.orange : Colors.blue, 
            size: 20
          ),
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
                // WATER STATUS INFO
                Row(
                  children: [
                    Icon(
                      hasWater ? Icons.check_circle : Icons.warning_rounded, 
                      color: hasWater ? Colors.green : Colors.red, 
                      size: 16
                    ),
                    const SizedBox(width: 8),
                    Text(
                      hasWater ? "Water Available on Site" : "NO WATER - Crew needs to bring supply",
                      style: TextStyle(
                        color: hasWater ? Colors.green : Colors.red, 
                        fontWeight: FontWeight.w600,
                        fontSize: 13
                      )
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

  void _updateStatus(BuildContext context, String id, String status) {
    FirebaseFirestore.instance.collection('bookings').doc(id).update({'status': status});
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Booking $status"),
        duration: const Duration(seconds: 2),
        backgroundColor: status == 'completed' ? Colors.green : status == 'accepted' ? Colors.blue : Colors.red,
      ),
    );
  }

  // Management Tab: Job Management
  Widget _buildJobManagement() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Management Header
          const Text(
            'Management',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Manage your bookings and jobs',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),

          // Job Management Card
          _buildManagementCard(
            context,
            icon: Icons.assignment_turned_in,
            title: 'Job Management',
            subtitle: 'Accept and track customer bookings',
            color: Colors.green,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const OwnerJobManagementScreen()),
              );
            },
          ),
          const SizedBox(height: 32),

          // Quick Stats
          const Text(
            'Quick Stats',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
          const SizedBox(height: 16),
          _buildQuickStatsGrid(),
        ],
      ),
    );
  }

  /// Build management menu card
  Widget _buildManagementCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  /// Build quick stats grid
  Widget _buildQuickStatsGrid() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('providerId', isEqualTo: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        final totalBookings = snapshot.data?.docs.length ?? 0;
        
        // Count by status
        int pending = 0, inProgress = 0, completed = 0;
        for (var doc in snapshot.data?.docs ?? []) {
          final data = doc.data() as Map<String, dynamic>?;
          if (data != null) {
            final status = (data['status'] as String?) ?? '';
            if (status == 'pending') {
              pending++;
            } else if (BookingStatus.ownerActive.contains(status)) inProgress++;
            else if (status == 'completed') completed++;
          }
        }

        return Row(
          children: [
            Expanded(
              child: _buildStatCard('Total', totalBookings.toString(), AppColors.primaryBlue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard('Pending', pending.toString(), Colors.orange),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard('In Progress', inProgress.toString(), Colors.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard('Completed', completed.toString(), Colors.green),
            ),
          ],
        );
      },
    );
  }

  /// Build individual stat card
  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
  // Business Summary: Today's Stats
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
          final docs = snapshot.data?.docs ?? [];
          for (var doc in docs) {
            var data = doc.data() as Map<String, dynamic>?;
            if (data != null && data['status'] == 'completed') {
              totalWashes++;
              totalRevenue += ((data['price'] as num?)?.toDouble() ?? 0.0);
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

  // Stat Item Builder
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

  // Helper: Empty State Widget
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

  // Helper: Format Date from Firestore Timestamp
  String _formatDate(dynamic timestamp) {
    if (timestamp == null || timestamp is! Timestamp) return "Just now";
    DateTime date = timestamp.toDate();
    return "${date.hour}:${date.minute.toString().padLeft(2, '0')} ${date.hour >= 12 ? 'PM' : 'AM'}";
  }

  // Helper: Build Action Buttons
  Widget _buildActionButtons(BuildContext context, String docId, String status) {
    if (status == 'pending') {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              icon: const Icon(Icons.check, color: Colors.white),
              label: const Text("Accept", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: () => _updateStatus(context, docId, 'accepted'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              icon: const Icon(Icons.close, color: Colors.white),
              label: const Text("Decline", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: () => _updateStatus(context, docId, 'declined'),
            ),
          ),
        ],
      );
    } else if (status == 'accepted') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue),
          icon: const Icon(Icons.check_circle, color: Colors.white),
          label: const Text("Mark as Completed", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          onPressed: () => _updateStatus(context, docId, 'completed'),
        ),
      );
    } else {
      return Text(
        "Status: ${status.toUpperCase()}",
        style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w500),
      );
    }
  }

}
