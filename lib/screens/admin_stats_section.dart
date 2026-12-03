import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'admin_main_screen.dart' show adminTab, pendingRequestCount;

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
      final users = FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'provider');
      final partners =
          await users.where('accountStatus', isEqualTo: 'active').get();
      // Disabled owner accounts are what the admin may need to act on.
      final alerts =
          await users.where('accountStatus', isEqualTo: 'disabled').get();
      if (!mounted) return;
      setState(() {
        activePartners = partners.docs.length;
        systemAlerts = alerts.docs.length;
      });
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = currentUser?.email?.split('@').first ?? 'Admin';
    return Container(
      color: AppColors.softWhite,
      child: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            Text(
              'Welcome back, $name',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.slateBlue,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "Here's how the business is doing.",
              style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 20),
            _buildInsightCardsGrid(),
            const SizedBox(height: 28),
            const Text(
              'Needs attention',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.slateBlue,
              ),
            ),
            const SizedBox(height: 10),
            const _NeedsAttention(),
          ],
        ),
      ),
    );
  }

  /// Bookings may store the price as amount, totalAmount or totalPrice.
  static double _bookingAmount(Map<String, dynamic> d) =>
      ((d['amount'] ?? d['totalAmount'] ?? d['totalPrice'] ?? 0) as num)
          .toDouble();

  Widget _buildInsightCardsGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('bookings')
              .where('status', isEqualTo: 'completed')
              .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const [];
        final revenue = docs.fold<double>(
          0,
          (sum, d) => sum + _bookingAmount(d.data() as Map<String, dynamic>),
        );
        final loading = !snapshot.hasData;

        Widget row(Widget left, Widget right) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: left),
              const SizedBox(width: 12),
              Expanded(child: right),
            ],
          ),
        );

        return Column(
          children: [
            row(
              InsightCard(
                title: 'Total Revenue',
                value: loading ? '—' : '₱${revenue.toStringAsFixed(2)}',
                subtitle: 'From completed washes',
                icon: Icons.trending_up_rounded,
                iconColor: AppColors.emeraldGreen,
              ),
              InsightCard(
                title: 'Active Partners',
                value: '$activePartners',
                subtitle: 'Approved owners',
                icon: Icons.people_outline_rounded,
                iconColor: const Color(0xFF3B82F6),
                statusIndicator:
                    activePartners > 0 ? _buildStatusIndicator() : null,
              ),
            ),
            const SizedBox(height: 12),
            row(
              InsightCard(
                title: 'Completed Washes',
                value: loading ? '—' : '${docs.length}',
                subtitle: 'All time',
                icon: Icons.local_car_wash_outlined,
                iconColor: const Color(0xFF8B5CF6),
              ),
              InsightCard(
                title: 'System Alerts',
                value: '$systemAlerts',
                subtitle:
                    systemAlerts > 0 ? 'Disabled owner accounts' : 'All clear',
                icon: Icons.warning_amber_rounded,
                iconColor:
                    systemAlerts > 0 ? Colors.red : AppColors.emeraldGreen,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.emeraldGreen,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        const Text(
          'Active',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.emeraldGreen,
          ),
        ),
      ],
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
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderColor),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF6B7280),
                      ),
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
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slateBlue,
                    letterSpacing: -1,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Sparkline or Subtitle
              if (hasSparkline)
                SimpleSparkline(
                  data: [2, 4, 3, 6, 5, 8, 7, 9, 6, 10, 12],
                  color: iconColor,
                  height: 32,
                )
              else if (subtitle != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                    if (statusIndicator != null) statusIndicator!,
                  ],
                ),
            ],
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
      painter: SparklinePainter(data: data, color: color),
    );
  }
}

// Sparkline Painter
class SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;

  SparklinePainter({required this.data, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint =
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

    final fillPaint =
        Paint()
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
      final y =
          size.height -
          (normalizedY * (size.height * 0.7)) -
          (size.height * 0.15);
      points.add(Offset(x, y));
    }

    // Draw filled area
    final path =
        Path()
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
      canvas.drawCircle(point, 1.5, paint);
    }
  }

  @override
  bool shouldRepaint(SparklinePainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.color != color;
  }
}

class _NeedsAttention extends StatefulWidget {
  const _NeedsAttention();

  @override
  State<_NeedsAttention> createState() => _NeedsAttentionState();
}

class _NeedsAttentionState extends State<_NeedsAttention> {
  late final Stream<int> _requests = pendingRequestCount();
  final Stream<QuerySnapshot> _owners =
      FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'provider')
          .snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _requests,
      builder:
          (context, req) => StreamBuilder<QuerySnapshot>(
            stream: _owners,
            builder: (context, own) {
              final owners =
                  (own.data?.docs ?? const [])
                      .map((d) => d.data() as Map<String, dynamic>)
                      .where((d) => d['accountStatus'] != 'pending')
                      .toList();
              final now = DateTime.now();
              final overdue =
                  owners.where((d) {
                    final due = (d['nextPaymentDue'] as Timestamp?)?.toDate();
                    return d['paymentStatus'] != 'paid' &&
                        due != null &&
                        now.isAfter(due);
                  }).length;
              final unpaid =
                  owners.where((d) => d['paymentStatus'] != 'paid').length -
                  overdue;
              final disabled =
                  owners.where((d) => d['accountStatus'] == 'disabled').length;
              final requests = req.data ?? 0;

              final rows = <Widget>[
                if (requests > 0)
                  _row(
                    Icons.inbox_outlined,
                    const Color(0xFF2563EB),
                    '$requests sign-up request${requests == 1 ? '' : 's'} waiting',
                    'Approve or reject',
                    1,
                  ),
                if (overdue > 0)
                  _row(
                    Icons.error_outline,
                    const Color(0xFFDC2626),
                    '$overdue owner${overdue == 1 ? '' : 's'} overdue',
                    'Payment date has passed',
                    3,
                  ),
                if (unpaid > 0)
                  _row(
                    Icons.schedule,
                    const Color(0xFFD97706),
                    '$unpaid owner${unpaid == 1 ? '' : 's'} unpaid',
                    'Not yet marked as paid',
                    3,
                  ),
                if (disabled > 0)
                  _row(
                    Icons.block,
                    const Color(0xFF6B7280),
                    '$disabled disabled account${disabled == 1 ? '' : 's'}',
                    'Re-enable from Owners',
                    2,
                  ),
              ];

              if (!req.hasData && !own.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (rows.isEmpty) {
                return const Text(
                  'All caught up. Nothing needs you right now.',
                  style: TextStyle(color: Color(0xFF6B7280)),
                );
              }
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Column(
                  children: [
                    for (final (i, r) in rows.indexed) ...[
                      if (i > 0) const Divider(height: 1, indent: 56),
                      r,
                    ],
                  ],
                ),
              );
            },
          ),
    );
  }

  Widget _row(
    IconData icon,
    Color color,
    String title,
    String subtitle,
    int tab,
  ) => ListTile(
    leading: Icon(icon, color: color),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => adminTab.value = tab,
  );
}
