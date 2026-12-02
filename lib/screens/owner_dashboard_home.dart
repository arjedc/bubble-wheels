import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OwnerDashboardHome extends StatefulWidget {
  const OwnerDashboardHome({super.key});

  @override
  State<OwnerDashboardHome> createState() => _OwnerDashboardHomeState();
}

class _OwnerDashboardHomeState extends State<OwnerDashboardHome> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text("Not logged in"));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(top: false, child: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          children: [
            _buildWelcomeHeader(context, user),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuickStatsRow(context, user),
                  const SizedBox(height: 32),
                  _buildLiveOperationsHeader(),
                  const SizedBox(height: 16),
                  _buildLiveOperationsFeed(context, user),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      )),
    );
  }

  /// Welcome header with shop name and avatar
  Widget _buildWelcomeHeader(BuildContext context, User user) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Good Morning',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF9CA3AF),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user.displayName ?? 'Car Wash Shop',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF0EA5E9).withValues(alpha: 0.8),
                    const Color(0xFF0EA5E9),
                  ],
                ),
              ),
              child: Center(
                child: Text(
                  (user.displayName ?? 'S')[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Horizontal scrolling quick stats cards
  Widget _buildQuickStatsRow(BuildContext context, User user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('providerId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        double todaysEarnings = 0;
        int pendingJobs = 0;
        int activeWashers = 0;

        if (snapshot.hasData) {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);

          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            String status = data['status'] ?? '';
            double amount = (data['amount'] ?? 0).toDouble();
            String? dateStr = data['date'] as String?;

            // Check if booking is today
            bool isToday = false;
            if (dateStr != null) {
              try {
                DateTime bookingDate = DateTime.parse(dateStr);
                isToday = bookingDate.year == today.year &&
                    bookingDate.month == today.month &&
                    bookingDate.day == today.day;
              } catch (e) {}
            }

            if (isToday && status == 'completed') {
              todaysEarnings += amount;
            }

            if (status == 'pending' || status == 'accepted') {
              pendingJobs++;
            }

            if (['on_way', 'arrived', 'in_progress'].contains(status)) {
              activeWashers++;
            }
          }
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildQuickStatCard(
                title: "Today's Earnings",
                value: '₱${todaysEarnings.toStringAsFixed(0)}',
                icon: Icons.trending_up,
                backgroundColor: const Color(0xFFECF0FF),
                iconColor: const Color(0xFF0EA5E9),
              ),
              const SizedBox(width: 12),
              _buildQuickStatCard(
                title: 'Pending Jobs',
                value: pendingJobs.toString(),
                icon: Icons.assignment_outlined,
                backgroundColor: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFFF59E0B),
                hasNotification: pendingJobs > 0,
              ),
              const SizedBox(width: 12),
              _buildQuickStatCard(
                title: 'Active Washers',
                value: activeWashers.toString(),
                icon: Icons.people_outline,
                backgroundColor: const Color(0xFFDEFACE),
                iconColor: const Color(0xFF22C55E),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Individual quick stat card
  Widget _buildQuickStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color backgroundColor,
    required Color iconColor,
    bool hasNotification = false,
  }) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 18,
                ),
              ),
              if (hasNotification)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }

  /// Live Operations header
  Widget _buildLiveOperationsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Live Operations',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Active orders & updates',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFECF0FF),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.circle,
                size: 6,
                color: Color(0xFF0EA5E9),
              ),
              SizedBox(width: 6),
              Text(
                'Live',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0EA5E9),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Live operations feed with clean cards
  Widget _buildLiveOperationsFeed(BuildContext context, User user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('providerId', isEqualTo: user.uid)
          .orderBy('time', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0EA5E9)),
              ),
            ),
          );
        }

        final bookings = snapshot.data?.docs ?? [];

        if (bookings.isEmpty) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 56,
                  color: const Color(0xFFD1D5DB),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No active orders',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your order queue is empty',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: List.generate(
            bookings.length,
            (index) {
              var data = bookings[index].data() as Map<String, dynamic>;
              return Column(
                children: [
                  _buildOperationCard(context, data),
                  if (index < bookings.length - 1) const SizedBox(height: 12),
                ],
              );
            },
          ),
        );
      },
    );
  }

  /// Individual operation card
  Widget _buildOperationCard(BuildContext context, Map<String, dynamic> data) {
    String customerName = data['customerName'] ?? 'Customer';
    String serviceName = data['serviceName'] ?? 'Service';
    String status = data['status'] ?? 'pending';
    double amount = (data['amount'] ?? 0).toDouble();

    Color statusColor = _getStatusColor(status);
    String statusLabel = _formatStatus(status);
    IconData statusIcon = _getStatusIcon(status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFECF0FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Icon(
                    Icons.local_car_wash_outlined,
                    color: const Color(0xFF0EA5E9),
                    size: 20,
                  ),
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
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      serviceName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₱${amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0EA5E9),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Icon(statusIcon, size: 12, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return const Color(0xFF22C55E);
      case 'in_progress':
      case 'arrived':
      case 'on_way':
        return const Color(0xFF0EA5E9);
      case 'accepted':
        return const Color(0xFF8B5CF6);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'in_progress':
        return 'In Progress';
      case 'on_way':
        return 'On Way';
      case 'completed':
        return 'Completed';
      case 'accepted':
        return 'Accepted';
      default:
        return 'Pending';
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed':
        return Icons.check_circle_outline;
      case 'in_progress':
        return Icons.schedule_outlined;
      case 'on_way':
        return Icons.directions_car_outlined;
      case 'accepted':
        return Icons.thumb_up_outlined;
      default:
        return Icons.schedule_outlined;
    }
  }
}
