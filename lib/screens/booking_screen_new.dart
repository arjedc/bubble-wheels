import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'package:intl/intl.dart';
import 'customer_home.dart' show customerTab;

/// Customer picks tasks, a day, a time slot, address and vehicle, then books.
class BookingScreen extends StatefulWidget {
  final String serviceId;
  final String providerId;
  final Map<String, dynamic> serviceData;

  const BookingScreen({
    required this.serviceId,
    required this.providerId,
    required this.serviceData,
    super.key,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  // MANDATORY fields that must be set before booking
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  final TextEditingController _addressController = TextEditingController();
  
  String selectedVehicle = 'Sedan';
  static const vehicleTypes = ['Sedan', 'Hatchback', 'SUV', 'Crossover', 'MPV', 'Pickup', 'Van', 'Motorcycle'];

  // Bookable hours, on the hour.
  static const _slotHours = [8, 9, 10, 11, 13, 14, 15, 16, 17];
  
  // Selected tasks (modular - customer picks individual tasks)
  final Map<int, bool> selectedTasks = {};
  
  // UI state
  bool isLoading = false;

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  /// Safe double extraction
  double _safeDoubleValue(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.parse(value);
      } catch (e) {
        return 0.0;
      }
    }
    return 0.0;
  }

  List get _checklist => (widget.serviceData['checklist'] as List?) ?? const [];

  /// Services without a checklist are booked as a whole at their listed price.
  bool get _wholeService => _checklist.isEmpty;

  double _calculateTotal() {
    if (_wholeService) return _safeDoubleValue(widget.serviceData['totalPrice']);
    double total = 0.0;
    final checklist = _checklist;
    
    for (int i = 0; i < checklist.length; i++) {
      if (selectedTasks[i] ?? false) {
        final taskData = checklist[i] as Map<String, dynamic>?;
        if (taskData != null) {
          total += _safeDoubleValue(taskData['price']);
        }
      }
    }
    return total;
  }

  /// Validate booking before submission
  bool _canBook() {
    final hasSelectedTask = _wholeService || selectedTasks.values.any((selected) => selected);
    // Must select date
    final hasDate = selectedDate != null;
    // Must select time
    final hasTime = selectedTime != null;
    // Must enter address
    final hasAddress = _addressController.text.trim().isNotEmpty;
    
    return hasSelectedTask && hasDate && hasTime && hasAddress;
  }

  /// Submit booking
  Future<void> _submitBooking() async {
    if (!_canBook()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select date, time, address, and at least one task'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Check if user already has an active booking
    bool hasActive = await _hasActiveBooking();
    if (hasActive) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Service in Progress - You can only have one active booking at a time"),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not logged in')),
        );
        return;
      }

      // Build selected tasks array (only chosen tasks, never null)
      final List<Map<String, dynamic>> selectedTasksList = [];
      final checklist = (widget.serviceData['checklist'] as List?) ?? [];
      
      if (_wholeService) {
        selectedTasksList.add({
          'taskIndex': 0,
          'task': (widget.serviceData['serviceName'] as String?) ?? (widget.serviceData['name'] as String?) ?? 'Service',
          'price': _calculateTotal(),
        });
      }
      for (int i = 0; i < checklist.length; i++) {
        if (selectedTasks[i] ?? false) {
          final taskData = checklist[i] as Map<String, dynamic>?;
          if (taskData != null) {
            selectedTasksList.add({
              'taskIndex': i,
              'task': (taskData['task'] as String?) ?? 'Task $i',
              'price': _safeDoubleValue(taskData['price']),
            });
          }
        }
      }

      // Get customer info
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final customerName = (userDoc.data()?['name'] as String?) ?? user.displayName ?? 'Customer';
      final customerEmail = user.email ?? '';

      // Get provider info (optional - might not exist)
      String providerName = 'Service Provider';
      try {
        final providerDoc = await FirebaseFirestore.instance.collection('users').doc(widget.providerId).get();
        final providerData = providerDoc.data();
        if (providerData != null) {
          // Try 'name' first (set by edit profile), then 'displayName' (set during registration)
          providerName = (providerData['name'] as String?) ?? 
                        (providerData['displayName'] as String?) ?? 
                        'Service Provider';
        }
      } catch (e) {
        // If fetch fails, just use default
        print('Provider fetch failed: $e');
      }

      // Create booking document
      final bookingRef = FirebaseFirestore.instance.collection('bookings').doc();
      final serviceName = (widget.serviceData['name'] as String?) ?? (widget.serviceData['serviceName'] as String?) ?? 'Service';

      await bookingRef.set({
        'userId': user.uid,
        'providerId': widget.providerId,
        'serviceName': serviceName,
        'serviceId': widget.serviceId,
        'selectedTasks': selectedTasksList,
        'totalAmount': _calculateTotal(),
        'amount': _calculateTotal(),
        'date': _dateToString(selectedDate),
        'time': _timeToString(selectedTime),
        'location': _addressController.text.trim(),
        'vehicleType': selectedVehicle,
        'status': 'pending',
        'customerName': customerName,
        'customerEmail': customerEmail,
        'providerName': providerName,
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booked. You can follow it in Tracking.')),
        );
        customerTab.value = 1;
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  /// Format date as string
  String _dateToString(DateTime? date) {
    if (date == null) return '';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Format time as string
  String _timeToString(TimeOfDay? time) {
    if (time == null) return '';
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  /// Check if customer has active booking
  Future<bool> _hasActiveBooking() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      final query = await FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .where('status', whereIn: BookingStatus.active)
          .get();

      return query.docs.isNotEmpty;
    } catch (e) {
      print("Error checking active booking: $e");
      return false;
    }
  }

  /// What's still missing, in the order the form asks for it.
  String? _missingStep() {
    if (!_wholeService && !selectedTasks.values.any((v) => v)) return 'Choose at least one task';
    if (selectedDate == null) return 'Choose a day';
    if (selectedTime == null) return 'Choose a time';
    if (_addressController.text.trim().isEmpty) return 'Add your address';
    return null;
  }

  bool _slotPassed(int hour) {
    final d = selectedDate;
    if (d == null) return false;
    final now = DateTime.now();
    final sameDay = d.year == now.year && d.month == now.month && d.day == now.day;
    // Need at least an hour's notice for today's slots.
    return sameDay && hour <= now.hour;
  }

  @override
  Widget build(BuildContext context) {
    final serviceName = (widget.serviceData['name'] as String?) ?? (widget.serviceData['serviceName'] as String?) ?? 'Service';
    final description = (widget.serviceData['description'] as String?) ?? (widget.serviceData['serviceDescription'] as String?) ?? '';
    final checklist = _checklist.whereType<Map<String, dynamic>>().toList();
    final total = _calculateTotal();
    final missing = _missingStep();
    final today = DateUtils.dateOnly(DateTime.now());
    final days = List.generate(7, (i) => today.add(Duration(days: i)));

    return Scaffold(
      appBar: AppBar(title: const Text('Book a wash')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(serviceName, style: Theme.of(context).textTheme.headlineSmall),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(description, style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
          ],

          if (!_wholeService) ...[
            const _SectionLabel('What should we do?'),
            Card(
              child: Column(
                children: [
                  for (final (i, task) in checklist.indexed) ...[
                    if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                    CheckboxListTile(
                      value: selectedTasks[i] ?? false,
                      onChanged: (v) => setState(() => selectedTasks[i] = v ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text((task['task'] as String?) ?? 'Task ${i + 1}'),
                      secondary: Text('₱${_safeDoubleValue(task['price']).toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const _SectionLabel('Day'),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final day = days[i];
                final selected = selectedDate != null && DateUtils.isSameDay(selectedDate, day);
                return _DayChip(
                  top: i == 0 ? 'Today' : DateFormat('EEE').format(day),
                  bottom: DateFormat('d MMM').format(day),
                  selected: selected,
                  onTap: () => setState(() {
                    selectedDate = day;
                    if (selectedTime != null && _slotPassed(selectedTime!.hour)) selectedTime = null;
                  }),
                );
              },
            ),
          ),

          const _SectionLabel('Time'),
          if (selectedDate == null)
            const Text('Pick a day first.', style: TextStyle(color: AppColors.textSecondary))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final h in _slotHours)
                  ChoiceChip(
                    label: Text(TimeOfDay(hour: h, minute: 0).format(context)),
                    selected: selectedTime?.hour == h,
                    onSelected: _slotPassed(h) ? null : (_) => setState(() => selectedTime = TimeOfDay(hour: h, minute: 0)),
                  ),
              ],
            ),

          const _SectionLabel('Where?'),
          TextField(
            controller: _addressController,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.words,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'House no., street, barangay, city',
              prefixIcon: Icon(Icons.place_outlined),
            ),
          ),

          const _SectionLabel('Vehicle'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final v in vehicleTypes)
                ChoiceChip(
                  label: Text(v),
                  selected: selectedVehicle == v,
                  onSelected: (_) => setState(() => selectedVehicle = v),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE8EDF2))),
          ),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  Text('₱${total.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textMain)),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  onPressed: missing == null && !isLoading ? _submitBooking : null,
                  child: isLoading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Text(missing ?? 'Book'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 10),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}

class _DayChip extends StatelessWidget {
  final String top;
  final String bottom;
  final bool selected;
  final VoidCallback onTap;
  const _DayChip({required this.top, required this.bottom, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryBlue : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? AppColors.primaryBlue : const Color(0xFFDCE3EA)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 68,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(top, style: TextStyle(fontSize: 12, color: selected ? Colors.white70 : AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(bottom,
                  style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.textMain)),
            ],
          ),
        ),
      ),
    );
  }
}
