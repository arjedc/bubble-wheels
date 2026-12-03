import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:carwash_app/colors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'transaction_history.dart';
import 'notifications_screen.dart';
import 'account_settings.dart';
import 'active_tracking_screen.dart';
import 'auth_screen.dart';
import 'booking_details_screen.dart';
import 'service_detail_booking_page.dart';
import 'booking_screen_new.dart';
import '../widgets/motion.dart';

class CustomerHomeScreen extends StatefulWidget {
  final int initialIndex;
  const CustomerHomeScreen({super.key, this.initialIndex = 0});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

/// Lets any customer screen switch the bottom tab (e.g. "Book a Service Now").
final ValueNotifier<int> customerTab = ValueNotifier<int>(0);

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final List<Widget> _pages = const [
    HomeContentWidget(),
    ActiveTrackingScreen(),
    MyBookingsWidget(),
    ProfileWidget(),
  ];

  @override
  void initState() {
    super.initState();
    customerTab.value = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: customerTab,
      builder: (context, index, _) => Scaffold(
        backgroundColor: AppColors.lightBg,
        body: FadeIndexedStack(index: index, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => customerTab.value = i,
          backgroundColor: Colors.white,
          indicatorColor: AppColors.primaryBlue.withValues(alpha: 0.12),
          surfaceTintColor: Colors.white,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.local_car_wash_outlined), selectedIcon: Icon(Icons.local_car_wash, color: AppColors.primaryBlue), label: 'Browse'),
            NavigationDestination(icon: Icon(Icons.radar_outlined), selectedIcon: Icon(Icons.radar, color: AppColors.primaryBlue), label: 'Tracking'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long, color: AppColors.primaryBlue), label: 'Bookings'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: AppColors.primaryBlue), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

/// Colour and label for a booking status chip.
({Color color, String label}) bookingStatusStyle(String? status) {
  switch (status) {
    case 'pending':
      return (color: const Color(0xFFD97706), label: 'Pending');
    case 'accepted':
    case 'assigned':
      return (color: AppColors.primaryBlue, label: 'Accepted');
    case 'on_way':
      return (color: const Color(0xFF6366F1), label: 'On the way');
    case 'arrived':
      return (color: const Color(0xFF0284C7), label: 'Arrived');
    case 'in_progress':
      return (color: const Color(0xFF7C3AED), label: 'Washing');
    case 'completed':
      return (color: const Color(0xFF16A34A), label: 'Completed');
    case 'declined':
      return (color: const Color(0xFFDC2626), label: 'Declined');
    case 'cancelled':
      return (color: const Color(0xFFDC2626), label: 'Cancelled');
    default:
      return (color: AppColors.textSecondary, label: status ?? 'Unknown');
  }
}

/// Bookings have been written with `createdAt`, `timestamp` or `time`; use whichever exists.
DateTime? bookingCreatedAt(Map<String, dynamic> data) {
  for (final key in ['createdAt', 'timestamp', 'time']) {
    final v = data[key];
    if (v is Timestamp) return v.toDate();
  }
  return null;
}

class StatusChip extends StatelessWidget {
  final String? status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = bookingStatusStyle(status);
    return AnimatedSwitcher(
      duration: Motion.medium,
      transitionBuilder: (child, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: a, child: child)),
      child: Container(
        key: ValueKey(s.label),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: s.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(s.label, style: TextStyle(color: s.color, fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ==========================================
// TAB 1: Browse
// ==========================================

class HomeContentWidget extends StatelessWidget {
  const HomeContentWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ?? user?.email?.split('@').first ?? 'there';

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.lightBg,
        surfaceTintColor: AppColors.lightBg,
        elevation: 0,
        titleSpacing: 20,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/images/logo.jpg', width: 34, height: 34, fit: BoxFit.cover),
            ),
            const SizedBox(width: 10),
            const Text('Bubble Wheels',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20, color: AppColors.textMain, letterSpacing: -0.3)),
          ],
        ),
        actions: [
          IconButton.filledTonal(
            style: IconButton.styleFrom(backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.1)),
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.primaryBlue),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          FadeSlideIn(child: _HeroCard(name: name)),
          const SizedBox(height: 16),
          if (user != null) _ActiveBookingBanner(uid: user.uid),
          const SizedBox(height: 8),
          const Text('Available services', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textMain)),
          const SizedBox(height: 12),
          const _ServiceList(),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final String name;
  const _HeroCard({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, AppColors.accentBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hi, $name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('We come to you. Pick a wash below and book in under a minute.',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 14, height: 1.35)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
            child: const Icon(Icons.local_car_wash, color: Colors.white, size: 34),
          ),
        ],
      ),
    );
  }
}

class _ActiveBookingBanner extends StatelessWidget {
  final String uid;
  const _ActiveBookingBanner({required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: uid)
          .where('status', whereIn: BookingStatus.active)
          .limit(1)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final data = docs.isEmpty ? null : docs.first.data() as Map<String, dynamic>;
        // Grows in/out smoothly when a booking starts or finishes.
        return AnimatedSize(
          duration: Motion.medium,
          curve: Motion.curve,
          child: data == null ? const SizedBox(width: double.infinity) : _banner(data),
        );
      },
    );
  }

  Widget _banner(Map<String, dynamic> data) {
    return Builder(
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => customerTab.value = 1,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.radar, color: AppColors.primaryBlue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['serviceName'] ?? 'Your booking',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          const Text('Tap to track', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ],
                      ),
                    ),
                    StatusChip(data['status'] as String?),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ServiceList extends StatelessWidget {
  const _ServiceList();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('services').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _InlineMessage(icon: Icons.cloud_off, text: "Couldn't load services. Check your connection.");
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator(color: AppColors.primaryBlue)),
          );
        }
        final services = snapshot.data!.docs;
        if (services.isEmpty) {
          return const _InlineMessage(icon: Icons.local_car_wash_outlined, text: 'No services yet. Check back soon.');
        }
        return Column(children: [
          for (final (i, doc) in services.indexed)
            FadeSlideIn(key: ValueKey(doc.id), index: i + 1, child: Pressable(child: _ServiceCard(doc: doc))),
        ]);
      },
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _ServiceCard({required this.doc});

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final name = (data['serviceName'] as String?) ?? (data['name'] as String?) ?? 'Service';
    final description = (data['serviceDescription'] as String?) ?? (data['description'] as String?) ?? '';
    final price = ((data['totalPrice'] as num?) ?? 0).toDouble();
    final steps = (data['serviceTypes'] as List?)?.length ?? (data['checklist'] as List?)?.length ?? 0;
    final minutes = (data['totalEstimatedTime'] as num?)?.toInt();

    void open() => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookingScreen(
              serviceId: doc.id,
              providerId: (data['providerId'] as String?) ?? 'unknown',
              serviceData: data,
            ),
          ),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.local_car_wash, color: AppColors.primaryBlue, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textMain)),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.3)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (minutes != null && minutes > 0) ...[
                      const Icon(Icons.schedule, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text('~$minutes min', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      const SizedBox(width: 12),
                    ],
                    if (steps > 0) ...[
                      const Icon(Icons.checklist, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text('$steps steps', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                    const Spacer(),
                    Text('₱${price.toStringAsFixed(0)}',
                        style: const TextStyle(color: AppColors.primaryBlue, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: open,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        minimumSize: const Size(0, 38),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Book'),
                    ),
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

class _InlineMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InlineMessage({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ==========================================
// TAB 3: My Bookings
// ==========================================

class MyBookingsWidget extends StatelessWidget {
  const MyBookingsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.lightBg,
        surfaceTintColor: AppColors.lightBg,
        elevation: 0,
        titleSpacing: 20,
        title: const Text('My Bookings', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // No orderBy: Firestore drops documents missing the ordered field, and
        // older bookings don't all share one timestamp field. Sort locally.
        stream: FirebaseFirestore.instance.collection('bookings').where('userId', isEqualTo: user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: _InlineMessage(icon: Icons.cloud_off, text: "Couldn't load your bookings."));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }

          final docs = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final da = bookingCreatedAt(a.data() as Map<String, dynamic>) ?? DateTime(2000);
              final db = bookingCreatedAt(b.data() as Map<String, dynamic>) ?? DateTime(2000);
              return db.compareTo(da);
            });

          if (docs.isEmpty) {
            return Center(
              child: FadeSlideIn(child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(color: AppColors.primaryBlue.withValues(alpha: 0.08), shape: BoxShape.circle),
                      child: const Icon(Icons.receipt_long_outlined, size: 44, color: AppColors.primaryBlue),
                    ),
                    const SizedBox(height: 20),
                    const Text('No bookings yet',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textMain)),
                    const SizedBox(height: 8),
                    const Text('Your washes will show up here once you book one.',
                        textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => customerTab.value = 0,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        minimumSize: const Size(200, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.local_car_wash),
                      label: const Text('Browse services'),
                    ),
                  ],
                ),
              )),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) => FadeSlideIn(
              key: ValueKey(docs[index].id),
              index: index,
              child: Pressable(child: _BookingCard(doc: docs[index])),
            ),
          );
        },
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _BookingCard({required this.doc});

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final amount = ((data['totalAmount'] ?? data['amount'] ?? data['totalPrice'] ?? 0) as num).toDouble();
    final date = data['date'] as String?;
    final time = data['bookingTime'] as String? ?? (data['time'] is String ? data['time'] as String : null);
    final created = bookingCreatedAt(data);
    final when = date != null
        ? [date, if (time != null) time].join(' · ')
        : created != null
            ? DateFormat('MMM d, h:mm a').format(created)
            : '—';
    final location = data['location'] as String?;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BookingDetailsScreen(bookingData: data, bookingId: doc.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(data['serviceName'] ?? 'Wash service',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textMain)),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(data['status'] as String?),
                ],
              ),
              const SizedBox(height: 10),
              _iconLine(Icons.event, when),
              if (location != null && location.isNotEmpty) ...[
                const SizedBox(height: 6),
                _iconLine(Icons.place_outlined, location),
              ],
              const Divider(height: 24),
              Row(
                children: [
                  const Text('Total', style: TextStyle(color: AppColors.textSecondary)),
                  const Spacer(),
                  Text('₱${amount.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryBlue, fontSize: 16)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconLine(IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ),
        ],
      );
}

// ==========================================
// 🚀 TRANSACTION HISTORY (Completed/Declined Bookings)
// ==========================================

class TransactionHistoryWidget extends StatelessWidget {
  const TransactionHistoryWidget({super.key});

  /// Safe field extraction with null-coalescing
  String _safeString(dynamic value, {String defaultValue = 'N/A'}) {
    if (value == null) return defaultValue;
    if (value is String) return value.isEmpty ? defaultValue : value;
    return value.toString();
  }

  /// Safe double extraction with fallback
  double _safeDouble(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.parse(value);
      } catch (e) {
        return defaultValue;
      }
    }
    return defaultValue;
  }

  /// Safe list extraction
  List<dynamic> _safeList(dynamic value) {
    if (value == null) return [];
    if (value is List) return value;
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        title: const Text("Transaction History", style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: AppColors.textMain),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('userId', isEqualTo: user?.uid)
            .where('status', whereIn: BookingStatus.closed)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(friendlyError(snapshot.error)));
          }
          
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }

          // Defensive check with null-safety
          // Sorted here: orderBy('createdAt') would hide bookings without that field.
          final docs = (snapshot.data?.docs ?? []).toList()
            ..sort((a, b) => (bookingCreatedAt(b.data() as Map<String, dynamic>) ?? DateTime(2000))
                .compareTo(bookingCreatedAt(a.data() as Map<String, dynamic>) ?? DateTime(2000)));
          
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 20),
                  const Text("No transaction history yet", style: TextStyle(color: AppColors.textSecondary, fontSize: 18)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final booking = docs[index].data() as Map<String, dynamic>?;
              
              // Null-safety guard
              if (booking == null) return const SizedBox();
              
              // Safe date parsing
              DateTime bookingDateTime;
              final timeValue = booking['time'];
              if (timeValue is Timestamp) {
                bookingDateTime = timeValue.toDate();
              } else if (timeValue is DateTime) {
                bookingDateTime = timeValue;
              } else {
                bookingDateTime = DateTime.now();
              }

              // Safe field extraction
              final String status = _safeString((booking['status'] as String?) ?? 'pending');
              final double totalAmount = _safeDouble(booking['totalAmount']);
              final List<dynamic> selectedTasksList = _safeList(booking['selectedTasks']);
              final List<Map<String, dynamic>> selectedTasks = selectedTasksList
                  .whereType<Map<String, dynamic>>()
                  .toList();

              // Build display text for tasks
              final String tasksDisplay = selectedTasks.isEmpty
                  ? 'No tasks'
                  : selectedTasks.map((t) => _safeString((t['taskName'] as String?) ?? 'Task')).join(', ');

              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BookingDetailsScreen(bookingData: booking),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 15),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      // Date Container
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          children: [
                            Text(
                              bookingDateTime.day.toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            Text(
                              [
                                "Jan", "Feb", "Mar", "Apr", "May", "Jun",
                                "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
                              ][bookingDateTime.month - 1],
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 15),

                      // Task Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tasksDisplay,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '₱${totalAmount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: status.toLowerCase() == 'completed'
                              ? Colors.green.withValues(alpha: 0.1)
                              : Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: status.toLowerCase() == 'completed'
                                ? Colors.green
                                : Colors.red,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ==========================================
// ==========================================

class ProfileWidget extends StatefulWidget {
  const ProfileWidget({super.key});

  @override
  State<ProfileWidget> createState() => _ProfileWidgetState();
}

class _ProfileWidgetState extends State<ProfileWidget> {
  // List of funny avatars
  final List<String> avatars = [
    "https://api.dicebear.com/7.x/fun-emoji/png?seed=1",
    "https://api.dicebear.com/7.x/fun-emoji/png?seed=2",
    "https://api.dicebear.com/7.x/fun-emoji/png?seed=3",
    "https://api.dicebear.com/7.x/fun-emoji/png?seed=4",
  ];
  
  String selectedAvatar = "https://api.dicebear.com/7.x/fun-emoji/png?seed=1";

  @override
  void initState() {
    super.initState();
    _loadSavedAvatar();
  }

  void _loadSavedAvatar() async {
    final user = FirebaseAuth.instance.currentUser;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user?.uid).get();
      if (doc.exists && doc.data()?['photoUrl'] != null) {
        setState(() {
          selectedAvatar = doc.data()!['photoUrl'];
        });
      }
    } catch (e) {
      // Silent fail - use default avatar
    }
  }

  void _showAvatarPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Choose your funny face!", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: avatars.map((url) => GestureDetector(
                onTap: () => _updateAvatar(url),
                child: CircleAvatar(radius: 35, backgroundImage: NetworkImage(url)),
              )).toList(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _updateAvatar(String url) async {
    final user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User not authenticated")),
      );
      return;
    }

    try {
      // Update Firestore so the avatar persists across sessions
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'photoUrl': url,
      });

      setState(() {
        selectedAvatar = url;
      });
      
      if (mounted) {
        Navigator.pop(context); // Close the picker
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Avatar updated!"), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating avatar. ${friendlyError(e)}'), backgroundColor: Colors.red),
      );
    }
  }

  void _handleSignOut(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Sign Out"),
        content: const Text("Are you sure you want to log out?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const AuthScreen()),
                  (route) => false,
                );
              }
            }, 
            child: const Text("Log Out", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 40),
              // Avatar with Edit Button
              Stack(
                children: [
                  CircleAvatar(radius: 60, backgroundColor: Colors.white, backgroundImage: NetworkImage(selectedAvatar)),
                  Positioned(
                    bottom: 0, 
                    right: 0,
                    child: GestureDetector(
                      onTap: _showAvatarPicker,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
                        child: const Icon(Icons.edit, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // User Info
              Text(
                user?.displayName ?? "Customer Name",
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              Text(
                user?.email ?? "email@example.com",
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 40),

              // Action Tiles
              _buildActionTile(Icons.person_outline, "Customize Profile", () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const AccountSettingsScreen()));
              }),
              _buildActionTile(Icons.receipt_long_rounded, "Transaction History", () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const TransactionHistoryScreen()));
              }),

              const SizedBox(height: 20),
              // Logout Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: ListTile(
                  onTap: () => _handleSignOut(context),
                  tileColor: Colors.red.withValues(alpha: 0.05),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  leading: const Icon(Icons.logout_rounded, color: Colors.red),
                  title: const Text("Sign Out", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String title, VoidCallback tap) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 25, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primaryBlue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.textSecondary),
        onTap: tap,
      ),
    );
  }
}

// ==========================================
// 🚀 ALL SERVICES SCREEN (Full Service Catalog)
// ==========================================
class AllServicesScreen extends StatelessWidget {
  const AllServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "All Services",
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 22,
            color: AppColors.textMain,
            letterSpacing: -0.5,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textMain),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Check if user has active booking
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('userId', isEqualTo: uid)
            .where('status', whereIn: BookingStatus.active)
            .limit(1)
            .snapshots(),
        builder: (context, bookingSnapshot) {
          bool hasActiveBooking = (bookingSnapshot.data?.docs.isNotEmpty ?? false);

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('services')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              // Error handling
              if (snapshot.hasError) {
                print("Services error: ${snapshot.error}");
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
                      const SizedBox(height: 16),
                      const Text(
                        "Error loading services",
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                      ),
                    ],
                  ),
                );
              }

              // Loading state
              if (snapshot.connectionState == ConnectionState.waiting || !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryBlue),
                );
              }

              // Safe data extraction
              final serviceList = snapshot.data?.docs ?? [];

              if (serviceList.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.storefront_outlined, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      const Text(
                        "No services available",
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Check back later for new services!",
                        style: TextStyle(color: Colors.grey[500], fontSize: 14),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: serviceList.length,
                itemBuilder: (context, index) {
                  try {
                    final doc = serviceList[index];
                    final data = doc.data() as Map<String, dynamic>?;

                    if (data == null) return const SizedBox();

                    // Safe data extraction with dual-key support for old/new schema
                    final String serviceName = (data['name'] as String?) ?? (data['serviceName'] as String?) ?? 'Service';
                    final double price = _safeDoubleValue(data['price'] ?? data['totalPrice']);
                    final String providerId = (data['providerId'] as String?) ?? 'unknown';
                    final String description = (data['description'] as String?) ?? (data['serviceDescription'] as String?) ?? 'Professional service';
                    final double rating = _safeDoubleValue(data['rating'], defaultValue: 4.5);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        color: Colors.white,
                        child: InkWell(
                          onTap: hasActiveBooking
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ServiceDetailBookingPage(
                                        serviceId: doc.id,
                                        providerId: providerId,
                                        serviceData: data,
                                      ),
                                    ),
                                  );
                                },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header with rating
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        serviceName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textMain,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryBlue.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        "$rating ★",
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primaryBlue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                // Description
                                Text(
                                  description,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 12),

                                // Price and Book button
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "₱${price.toStringAsFixed(2)}",
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryBlue,
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: hasActiveBooking
                                          ? null
                                          : () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => ServiceDetailBookingPage(
                                                    serviceId: doc.id,
                                                    providerId: providerId,
                                                    serviceData: data,
                                                  ),
                                                ),
                                              );
                                            },
                                      icon: const Icon(Icons.add, size: 18),
                                      label: const Text("Book"),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primaryBlue,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        disabledBackgroundColor: Colors.grey[300],
                                      ),
                                    ),
                                  ],
                                ),

                                // Active booking overlay
                                if (hasActiveBooking)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      "Complete your current booking to book new services",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.orange[700],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  } catch (e) {
                    print("Error building service item: $e");
                    return const SizedBox();
                  }
                },
              );
            },
          );
        },
      ),
    );
  }

  /// Safe double extraction with null checking
  double _safeDoubleValue(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    try {
      return double.parse(value.toString());
    } catch (e) {
      return defaultValue;
    }
  }
}