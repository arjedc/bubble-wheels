import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminStatsSection extends StatefulWidget {
  const AdminStatsSection({super.key});

  @override
  State<AdminStatsSection> createState() => _AdminStatsSectionState();
}

class _AdminStatsSectionState extends State<AdminStatsSection> {
  late User? currentUser;
  int activePartners = 0;
  int systemAlerts = 0;

  @override
  void initState() {
    super.initState();
    currentUser = FirebaseAuth.instance.currentUser;
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      // Get active partners count
      final partnersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'provider')
          .where('accountStatus', isEqualTo: 'active')
          .get();

      // Get system alerts (disabled accounts)
      final alertsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'provider')
          .where('accountStatus', isEqualTo: 'disabled')
          .get();

      setState(() {
        activePartners = partnersSnapshot.docs.length;
        systemAlerts = alertsSnapshot.docs.length;
      });
    } catch (e) {
      print('Error loading dashboard data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.softWhite,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            floating: true,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: _buildAtAGlanceHeader(),
            ),
            expandedHeight: 80,
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildInsightCardsGrid(),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAtAGlanceHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.slateBlue.withValues(alpha: 0.95),
            AppColors.slateBlue.withValues(alpha: 0.85),
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Welcome back, ${currentUser?.email?.split('@').first ?? 'Admin'}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInsightCardsGrid() {
    return Column(
      children: [
        // First Row: Total Revenue & Active Partners
        Row(
          children: [
            Expanded(
              child: _buildTotalRevenueCard(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InsightCard(
                title: 'Active Partners',
                value: '$activePartners',
                subtitle: 'Online',
                icon: Icons.people_outline_rounded,
                iconColor: AppColors.slateBlue,
                statusIndicator: _buildStatusIndicator(),
                gradient: [
                  AppColors.slateBlue.withValues(alpha: 0.08),
                  AppColors.slateBlue.withValues(alpha: 0.02),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Second Row: Growth Rate & System Alerts
        Row(
          children: [
            Expanded(
              child: InsightCard(
                title: 'Growth Rate',
                value: '+12.5%',
                subtitle: 'This month',
                icon: Icons.analytics_outlined,
                iconColor: const Color(0xFF8B5CF6),
                hasSparkline: true,
                gradient: [
                  const Color(0xFF8B5CF6).withValues(alpha: 0.08),
                  const Color(0xFF8B5CF6).withValues(alpha: 0.02),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InsightCard(
                title: 'System Alerts',
                value: '$systemAlerts',
                subtitle: systemAlerts > 0 ? 'Requires attention' : 'All clear',
                icon: Icons.warning_amber_rounded,
                iconColor: systemAlerts > 0 ? Colors.red : AppColors.emeraldGreen,
                badgeValue: systemAlerts > 0 ? systemAlerts.toString() : null,
                gradient: [
                  (systemAlerts > 0 ? Colors.red : AppColors.emeraldGreen).withValues(alpha: 0.08),
                  (systemAlerts > 0 ? Colors.red : AppColors.emeraldGreen).withValues(alpha: 0.02),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusIndicator() {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.emeraldGreen,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.emeraldGreen.withValues(alpha: 0.5),
                blurRadius: 4,
                spreadRadius: 0,
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          'Active',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.emeraldGreen,
          ),
        ),
      ],
    );
  }

  Widget _buildTotalRevenueCard() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('status', isEqualTo: 'completed')
          .snapshots(),
      builder: (context, snapshot) {
        double totalRevenue = 0;

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            double amount = (data['amount'] ?? 0).toDouble();
            totalRevenue += amount;
          }
        }

        return InsightCard(
          title: 'Total Revenue',
          value: '₱${totalRevenue.toStringAsFixed(2)}',
          icon: Icons.trending_up_rounded,
          iconColor: AppColors.emeraldGreen,
          gradient: [
            AppColors.emeraldGreen.withValues(alpha: 0.08),
            AppColors.emeraldGreen.withValues(alpha: 0.02),
          ],
        );
      },
    );
  }
}

// Color Scheme - Modern Enterprise
class AppColors {
  static const Color slateBlue = Color(0xFF1F2937);
  static const Color emeraldGreen = Color(0xFF10B981);
  static const Color softWhite = Color(0xFFFAFBFC);
  static const Color lightGray = Color(0xFFF3F4F6);
  static const Color borderColor = Color(0xFFE5E7EB);
}

// Insight Card Widget with Glass-Morphism
class InsightCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;
  final List<Color>? gradient;
  final Widget? statusIndicator;
  final bool hasSparkline;
  final String? badgeValue;

  const InsightCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.iconColor,
    this.gradient,
    this.statusIndicator,
    this.hasSparkline = false,
    this.badgeValue,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient ?? [
                Colors.white.withValues(alpha: 0.7),
                Colors.white.withValues(alpha: 0.4),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Header with Icon and Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        color: iconColor,
                        size: 22,
                      ),
                    ),
                    if (badgeValue != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeValue!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: iconColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                // Title
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF9CA3AF),
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 8),
                // Value
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slateBlue,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 12),
                // Sparkline or Subtitle
                if (hasSparkline)
                  SimpleSparkline(
                    data: [
                      2,
                      4,
                      3,
                      6,
                      5,
                      8,
                      7,
                      9,
                      6,
                      10,
                      12
                    ],
                    color: iconColor,
                    height: 32,
                  )
                else if (subtitle != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFFD1D5DB),
                        ),
                      ),
                      if (statusIndicator != null) statusIndicator!,
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Simple Sparkline Chart
class SimpleSparkline extends StatelessWidget {
  final List<double> data;
  final Color color;
  final double height;

  const SimpleSparkline({
    super.key,
    required this.data,
    required this.color,
    this.height = 32,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: SparklinePainter(
        data: data,
        color: color,
      ),
    );
  }
}

// Sparkline Painter
class SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;

  SparklinePainter({
    required this.data,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;

    double minValue = data.reduce((a, b) => a < b ? a : b);
    double maxValue = data.reduce((a, b) => a > b ? a : b);
    double range = maxValue - minValue;
    if (range == 0) range = 1;

    final points = <Offset>[];
    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final normalizedY = (data[i] - minValue) / range;
      final y = size.height - (normalizedY * (size.height * 0.7)) - (size.height * 0.15);
      points.add(Offset(x, y));
    }

    // Draw filled area
    final path = Path()
      ..moveTo(points[0].dx, size.height)
      ..lineTo(points[0].dx, points[0].dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    path.lineTo(points.last.dx, size.height);
    path.close();
    canvas.drawPath(path, fillPaint);

    // Draw line
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], paint);
    }

    // Draw points
    for (final point in points) {
      canvas.drawCircle(
        point,
        1.5,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SparklinePainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.color != color;
  }
}