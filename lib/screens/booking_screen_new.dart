import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'customer_home.dart' show customerTab;

/// New Bulletproof Booking Screen
/// Customers select individual tasks from a service and book with mandatory date/time
/// All data is NULL-SAFE with proper fallbacks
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
  
  // Vehicle selection
  String selectedVehicle = 'Sedan';
  final List<String> vehicleTypes = [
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

  /// Date picker - future dates only
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    
    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  /// Time picker - any time
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    
    if (picked == null) return;
    setState(() => selectedTime = picked);
    if (_timeHasPassed() && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That time has already passed today. Pick a later time.')),
      );
    }
  }

  bool _timeHasPassed() {
    final d = selectedDate, t = selectedTime;
    if (d == null || t == null) return false;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute).isBefore(DateTime.now());
  }

  /// Validate booking before submission
  bool _canBook() {
    // Must select at least one task
    final hasSelectedTask = _wholeService || selectedTasks.values.any((selected) => selected);
    // Must select date
    final hasDate = selectedDate != null;
    // Must select time
    final hasTime = selectedTime != null && !_timeHasPassed();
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
          const SnackBar(
            content: Text('✓ Booking confirmed!'),
            backgroundColor: Colors.green,
          ),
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

  @override
  Widget build(BuildContext context) {
    final serviceName = (widget.serviceData['name'] as String?) ?? (widget.serviceData['serviceName'] as String?) ?? 'Service';
    final description = (widget.serviceData['description'] as String?) ?? (widget.serviceData['serviceDescription'] as String?) ?? '';
    final checklistRaw = (widget.serviceData['checklist'] as List?) ?? [];
    final checklist = checklistRaw.whereType<Map<String, dynamic>>().toList();
    final totalPrice = _calculateTotal();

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
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Tasks Selection Header
            Text(
              'Select Tasks (${selectedTasks.values.where((v) => v).length} selected)',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 12),

            // BULLETPROOF: Show tasks or empty state
            if (checklist.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Icon(Icons.task_alt_outlined, size: 48, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      Text(
                        'This service is booked as a whole',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                )
              )
            else
              Column(
                children: List.generate(checklist.length, (index) {
                  final taskData = checklist[index] as Map<String, dynamic>?;
                  if (taskData == null) return const SizedBox();

                  final taskName = (taskData['task'] as String?) ?? 'Task $index';
                  final taskPrice = _safeDoubleValue(taskData['price']);
                  final isSelected = selectedTasks[index] ?? false;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: CheckboxListTile(
                      value: isSelected,
                      onChanged: (value) {
                        setState(() {
                          selectedTasks[index] = value ?? false;
                        });
                      },
                      title: Text(
                        taskName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isSelected ? AppColors.primaryBlue : AppColors.textMain,
                        ),
                      ),
                      subtitle: Text(
                        '₱${taskPrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            const SizedBox(height: 24),

            // Date & Time Selection
            Text(
              'Schedule Your Booking',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 12),

            // Date Picker
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: selectedDate != null ? AppColors.primaryBlue : Colors.grey[300] ?? Colors.grey,
                    width: selectedDate != null ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, color: AppColors.primaryBlue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Date',
                            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            selectedDate != null
                                ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                                : 'Tap to choose',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: selectedDate != null ? AppColors.textMain : Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward,
                      color: selectedDate != null ? AppColors.primaryBlue : Colors.grey[400],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Time Picker
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: selectedTime != null ? AppColors.primaryBlue : Colors.grey[300] ?? Colors.grey,
                    width: selectedTime != null ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.schedule, color: AppColors.primaryBlue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Time',
                            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            selectedTime != null
                                ? selectedTime!.format(context)
                                : 'Tap to choose',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: selectedTime != null ? AppColors.textMain : Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward,
                      color: selectedTime != null ? AppColors.primaryBlue : Colors.grey[400],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Address Input Field
            TextField(
              controller: _addressController,
              // Rebuild so the Book button enables as soon as an address is typed.
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Service Address',
                hintText: 'Enter your complete address',
                prefixIcon: const Icon(Icons.location_on, color: AppColors.primaryBlue),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300] ?? Colors.grey, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primaryBlue, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              maxLines: 2,
              minLines: 1,
            ),
            const SizedBox(height: 24),

            // Vehicle Type Selection
            Text(
              'Vehicle Type',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300] ?? Colors.grey, width: 1),
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
              ),
              child: DropdownButton<String>(
                value: selectedVehicle,
                isExpanded: true,
                underline: const SizedBox(),
                items: vehicleTypes.map((String vehicle) {
                  return DropdownMenuItem<String>(
                    value: vehicle,
                    child: Text(vehicle),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() => selectedVehicle = newValue);
                  }
                },
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Amount',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '₱${totalPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Book Button - DISABLED until all mandatory fields selected
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _canBook() && !isLoading ? _submitBooking : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _canBook() ? AppColors.primaryBlue : Colors.grey[400],
                  disabledBackgroundColor: Colors.grey[400],
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : Text(
                        _canBook()
                            ? 'Confirm Booking'
                            : 'Select date, time & tasks',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _canBook() ? Colors.white : Colors.grey[600],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      )),
    );
  }
}
