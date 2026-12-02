import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';

/// Customer Booking Detail Page
/// Displays a single service with its service types (tasks)
/// Allows customer to:
/// - View service details
/// - Select individual service types (tasks) via checkboxes
/// - Pick date and time (mandatory)
/// - See live total price
/// - Confirm booking
class ServiceDetailBookingPage extends StatefulWidget {
  final String serviceId;
  final String providerId;
  final Map<String, dynamic> serviceData;

  const ServiceDetailBookingPage({
    required this.serviceId,
    required this.providerId,
    required this.serviceData,
    super.key,
  });

  @override
  State<ServiceDetailBookingPage> createState() =>
      _ServiceDetailBookingPageState();
}

class _ServiceDetailBookingPageState extends State<ServiceDetailBookingPage> {
  // Booking state
  final Map<int, bool> _selectedTasks = {};
  final TextEditingController _locationController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _selectedVehicle = 'Sedan';
  bool _isLoading = false;
  double _totalPrice = 0.0;

  final List<String> _vehicleTypes = [
    'Sedan',
    'Hatchback',
    'MPV (Multi-Purpose Vehicle)',
    'SUV (Sport Utility Vehicle)',
    'Crossover',
    'Pickup Truck',
    'Van',
    'Luxury Car',
    'Electric Car (EV)',
    'Hybrid Car',
  ];

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  /// Calculate total from selected tasks
  void _updateTotal() {
    double total = 0.0;
    final checklist = (widget.serviceData['checklist'] as List?) ?? (widget.serviceData['serviceTypes'] as List?) ?? [];

    for (int i = 0; i < checklist.length; i++) {
      if (_selectedTasks[i] == true) {
        final taskData = checklist[i] as Map<String, dynamic>?;
        if (taskData != null) {
          final price = _safeDoubleValue(taskData['price']);
          total += price;
        }
      }
    }

    setState(() => _totalPrice = total);
  }

  /// Toggle task selection
  void _toggleTask(int index) {
    setState(() {
      _selectedTasks[index] = !(_selectedTasks[index] ?? false);
      _updateTotal();
    });
  }

  /// Date picker
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  /// Time picker
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  /// Confirm booking with validation
  Future<void> _confirmBooking() async {
    final timeLabel = _selectedTime?.format(context) ?? '00:00';
    // Validation checks
    if (_selectedTasks.isEmpty || !_selectedTasks.containsValue(true)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one task')),
      );
      return;
    }

    if (_locationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your location')),
      );
      return;
    }

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a date')),
      );
      return;
    }

    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a time')),
      );
      return;
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not logged in')),
        );
        return;
      }

      // Check for active booking
      final existingBooking = await FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .where('status',
              whereIn: BookingStatus.active)
          .limit(1)
          .get();

      if (existingBooking.docs.isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have an active booking. Complete it first.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      setState(() => _isLoading = true);

      // Build selected tasks array
      final checklist = (widget.serviceData['checklist'] as List?) ?? (widget.serviceData['serviceTypes'] as List?) ?? [];
      final List<Map<String, dynamic>> selectedTasksList = [];

      for (int i = 0; i < checklist.length; i++) {
        if (_selectedTasks[i] == true) {
          final taskData = checklist[i] as Map<String, dynamic>?;
          if (taskData != null) {
            selectedTasksList.add({
              'taskIndex': i,
              'task': (taskData['task'] as String?) ?? 'Task ${i + 1}',
              'price': _safeDoubleValue(taskData['price']),
            });
          }
        }
      }

      // Get customer details
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final String customerName = (userDoc.data()?['name'] as String?) ??
          user.displayName ??
          user.email ??
          'Customer';
      final String customerEmail = user.email ?? '';
      final String customerPhone = (userDoc.data()?['phone'] as String?) ?? '';

      // Create booking document
      final bookingRef = FirebaseFirestore.instance.collection('bookings').doc();
      final String serviceName =
          (widget.serviceData['serviceName'] as String?) ?? 'Service';

      await bookingRef.set({
        'bookingId': bookingRef.id,
        'userId': user.uid,
        'providerId': widget.providerId,
        'customerName': customerName,
        'customerEmail': customerEmail,
        'customerPhone': customerPhone,
        'serviceName': serviceName,
        'serviceId': widget.serviceId,
        'selectedTasks': selectedTasksList,
        'totalAmount': _totalPrice,
        'vehicleType': _selectedVehicle,
        'location': _locationController.text.trim(),
        'date': _selectedDate.toString().split(' ')[0],
        'bookingTime': timeLabel,
        'status': 'pending',
        'time': DateTime(
          _selectedDate?.year ?? DateTime.now().year,
          _selectedDate?.month ?? DateTime.now().month,
          _selectedDate?.day ?? DateTime.now().day,
          _selectedTime?.hour ?? DateTime.now().hour,
          _selectedTime?.minute ?? DateTime.now().minute,
        ),
        'lastStatusUpdate': FieldValue.serverTimestamp(),
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Booking confirmed! Check tracking for updates'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.of(context).popUntil((route) => route.isFirst);
        Navigator.pushReplacementNamed(context, '/home');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
      print('Booking error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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

  @override
  Widget build(BuildContext context) {
    final String serviceName =
        (widget.serviceData['serviceName'] as String?) ?? 'Service';
    final String description =
        (widget.serviceData['serviceDescription'] as String?) ?? '';
    final checklist = (widget.serviceData['checklist'] as List?) ?? (widget.serviceData['serviceTypes'] as List?) ?? [];

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        title: Text(
          serviceName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(top: false, child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    serviceName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Service Types (Tasks) Selection
            Text(
              'Select Tasks',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 12),

            if (checklist.isNotEmpty)
              Column(
                children: List.generate(checklist.length, (index) {
                  final taskData = checklist[index] as Map<String, dynamic>?;
                  if (taskData == null) return const SizedBox();

                  final String taskName =
                      (taskData['task'] as String?) ?? 'Task ${index + 1}';
                  final double taskPrice = _safeDoubleValue(taskData['price']);
                  final bool isSelected = _selectedTasks[index] ?? false;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => _toggleTask(index),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryBlue.withValues(alpha: 0.1)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryBlue
                                : Colors.grey[300]!,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: isSelected,
                              onChanged: (_) => _toggleTask(index),
                              activeColor: AppColors.primaryBlue,
                            ),
                            Expanded(
                              child: Text(
                                taskName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ),
                            Text(
                              '₱${taskPrice.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              )
            else
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 40, color: Colors.orange[600]),
                    const SizedBox(height: 8),
                    Text(
                      'No tasks available for this service',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.orange[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

            if ((_selectedTasks.values.where((v) => v == true).isEmpty))
              const SizedBox(height: 0)
            else ...[
              const SizedBox(height: 24),

              // Booking Details
              Text(
                'Booking Details',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 12),

              // Location
              TextField(
                controller: _locationController,
                decoration: InputDecoration(
                  labelText: 'Location',
                  hintText: 'Enter your address',
                  prefixIcon: const Icon(Icons.location_on),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),

              // Vehicle Type
              DropdownButtonFormField<String>(
                initialValue: _selectedVehicle,
                items: _vehicleTypes
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedVehicle = v ?? 'Sedan'),
                decoration: InputDecoration(
                  labelText: 'Vehicle Type',
                  prefixIcon: const Icon(Icons.directions_car),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),

              // Date Picker (MANDATORY)
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Preferred Date *',
                    prefixIcon: const Icon(Icons.calendar_today),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    errorText: (_selectedDate == null)
                        ? 'Date is required'
                        : null,
                  ),
                  child: Text(
                    _selectedDate != null
                        ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                        : 'Select date',
                    style: TextStyle(
                      color: _selectedDate != null
                          ? Colors.black
                          : Colors.grey[400],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Time Picker (MANDATORY)
              InkWell(
                onTap: _pickTime,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Preferred Time *',
                    prefixIcon: const Icon(Icons.access_time),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    errorText: (_selectedTime == null)
                        ? 'Time is required'
                        : null,
                  ),
                  child: Text(
                    _selectedTime != null
                        ? _selectedTime!.format(context)
                        : 'Select time',
                    style: TextStyle(
                      color: _selectedTime != null
                          ? Colors.black
                          : Colors.grey[400],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Total Price Summary
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: AppColors.primaryBlue, width: 2),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Selected Tasks',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${_selectedTasks.values.where((v) => v == true).length}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Amount',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMain,
                          ),
                        ),
                        Text(
                          '₱${_totalPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Confirm Button (Disabled if date/time not selected)
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (_selectedDate == null || _selectedTime == null || _isLoading)
                      ? null
                      : _confirmBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    disabledBackgroundColor: Colors.grey[400],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Confirm Booking',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ],
        ),
      )),
    );
  }
}
