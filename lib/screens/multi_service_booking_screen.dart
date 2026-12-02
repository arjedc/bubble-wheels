import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';

/// Modular Checklist Booking Screen
/// Customers select individual tasks (checklist items) from services with dynamic pricing
class MultiServiceBookingScreen extends StatefulWidget {
  final String providerId;
  
  const MultiServiceBookingScreen({required this.providerId, super.key});

  @override
  State<MultiServiceBookingScreen> createState() => _MultiServiceBookingScreenState();
}

class _MultiServiceBookingScreenState extends State<MultiServiceBookingScreen> {
  // Track selected tasks: {taskKey: {serviceName, taskName, price}}
  final Map<String, Map<String, dynamic>> _selectedTasks = {};
  
  // Booking details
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

  /// Calculate total price from selected tasks
  void _updateTotal() {
    double total = 0.0;
    _selectedTasks.forEach((_, taskData) {
      final price = taskData['price'];
      if (price is num) {
        total += price.toDouble();
      }
    });
    setState(() => _totalPrice = total);
  }

  /// Toggle task selection with null-safety
  void _toggleTask(String taskKey, String serviceName, String taskName, double taskPrice) {
    setState(() {
      if (_selectedTasks.containsKey(taskKey)) {
        _selectedTasks.remove(taskKey);
      } else {
        _selectedTasks[taskKey] = {
          'serviceName': serviceName,
          'taskName': taskName,
          'price': taskPrice,
        };
      }
      _updateTotal();
    });
  }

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

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _confirmBooking() async {
    final timeLabel = _selectedTime?.format(context) ?? '00:00';
    // Validation with null-safety
    if (_selectedTasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one task')),
      );
      return;
    }

    if (_locationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide your location')),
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

    // Check for active booking with null-safety
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not logged in')),
        );
        return;
      }

      // Check existing active booking with defensive implementation
      final existingBooking = await FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .where('status', whereIn: BookingStatus.active)
          .limit(1)
          .get();

      if (existingBooking.docs.isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have an active booking. Complete it first'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      setState(() => _isLoading = true);

      // Create booking datetime with null checking
      final DateTime bookingDateTime = DateTime(
        _selectedDate?.year ?? DateTime.now().year,
        _selectedDate?.month ?? DateTime.now().month,
        _selectedDate?.day ?? DateTime.now().day,
        _selectedTime?.hour ?? DateTime.now().hour,
        _selectedTime?.minute ?? DateTime.now().minute,
      );

      // Build tasks array with full safety
      final List<Map<String, dynamic>> tasksList = _selectedTasks.entries.map((e) {
        final taskData = e.value;
        return {
          'taskKey': e.key,
          'serviceName': (taskData['serviceName'] as String?) ?? 'Service',
          'taskName': (taskData['taskName'] as String?) ?? 'Task',
          'price': _safeDoubleValue(taskData['price']),
        };
      }).toList();

      // Get customer name with null-safety
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      final String customerName = 
          (userDoc.data()?['name'] as String?) ?? 
          user.displayName ?? 
          user.email ?? 
          'Customer';
      
      final String customerEmail = user.email ?? '';
      final String customerPhone = (userDoc.data()?['phone'] as String?) ?? '';

      // Create booking document with comprehensive null-safety
      final bookingRef = FirebaseFirestore.instance.collection('bookings').doc();
      
      await bookingRef.set({
        'bookingId': bookingRef.id,
        'userId': user.uid,
        'providerId': widget.providerId,
        'customerName': customerName,
        'customerEmail': customerEmail,
        'customerPhone': customerPhone,
        'selectedTasks': tasksList,
        'totalAmount': _totalPrice,
        'vehicleType': _selectedVehicle,
        'location': _locationController.text.trim(),
        'date': bookingDateTime.toString().split(' ')[0],
        'bookingTime': timeLabel,
        'status': 'pending',
        'time': bookingDateTime,
        'lastStatusUpdate': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Booking confirmed! Check tracking for live updates'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate back to customer home (tracking tab)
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

  /// Safe double value extraction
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
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        title: const Text(
          'Select Your Tasks',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(top: false, child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Services List with Checklists
            _buildServicesChecklistList(),
            const SizedBox(height: 24),

            // Booking Details Section
            if (_selectedTasks.isNotEmpty) ...[
              _buildBookingDetailsSection(),
              const SizedBox(height: 24),

              // Total Price Footer
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryBlue, width: 2),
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
                          '${_selectedTasks.length}',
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

              // Confirm Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _confirmBooking,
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
                          'Schedule Booking',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ] else
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(Icons.checklist, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text(
                        'Select tasks to continue',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      )),
    );
  }

  /// Build services with their checklists - MODULAR CHECKLIST SYSTEM
  Widget _buildServicesChecklistList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available Services & Tasks',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('services')
              .where('providerId', isEqualTo: widget.providerId)
              .where('active', isEqualTo: true)
              .snapshots(),
          builder: (context, snapshot) {
            // Error handling with null-safety
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('Error loading services. ${friendlyError(snapshot.error)}',
                    style: TextStyle(color: Colors.red[600]),
                  ),
                ),
              );
            }

            // Loading state
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              );
            }

            // Safe data extraction
            final docs = snapshot.data?.docs ?? [];
            
            if (docs.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.store_outlined, size: 60, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      Text(
                        'No services available from this provider',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: docs.map((serviceDoc) {
                final serviceData = serviceDoc.data() as Map<String, dynamic>?;
                
                // Null-safety guard
                if (serviceData == null) return const SizedBox();
                
                // Safe field extraction with dual-key support
                final String serviceName = (serviceData['name'] as String?) ?? (serviceData['serviceName'] as String?) ?? 'Service';
                final String serviceId = serviceDoc.id;
                final List<dynamic> checklistRaw = (serviceData['checklist'] as List?) ?? [];
                final String description = (serviceData['description'] as String?) ?? (serviceData['serviceDescription'] as String?) ?? '';

                // Convert checklist with type-safety
                final List<Map<String, dynamic>> checklist = 
                    checklistRaw.whereType<Map<String, dynamic>>().toList();

                return _buildServiceChecklistCard(
                  serviceId,
                  serviceName,
                  description,
                  checklist,
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  /// Build individual service card with checklist tasks
  Widget _buildServiceChecklistCard(
    String serviceId,
    String serviceName,
    String description,
    List<Map<String, dynamic>> checklist,
  ) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Service Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  serviceName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          // Checklist Tasks - CONDITIONAL UI for null-safety
          if (checklist.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: checklist.asMap().entries.map((entry) {
                  final int taskIndex = entry.key;
                  final Map<String, dynamic> taskData = entry.value;

                  // Safe field extraction with null-coalescing
                  final String taskName = (taskData['name'] as String?) ?? 'Task ${taskIndex + 1}';
                  final double taskPrice = _safeDoubleValue(taskData['price']);
                  final String taskKey = '$serviceId:$taskIndex:${taskName.hashCode}';
                  final bool isSelected = _selectedTasks.containsKey(taskKey);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => _toggleTask(taskKey, serviceName, taskName, taskPrice),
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
                              onChanged: (_) =>
                                  _toggleTask(taskKey, serviceName, taskName, taskPrice),
                              activeColor: AppColors.primaryBlue,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    taskName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMain,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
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
                }).toList(),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 40, color: Colors.orange[600]),
                  const SizedBox(height: 8),
                  Text(
                    'No tasks available for this service',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.orange[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This is a legacy service. Please ask the provider to update it.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Build booking details form with null-safety
  Widget _buildBookingDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Booking Details',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 12),

        // Location Input
        TextField(
          controller: _locationController,
          decoration: InputDecoration(
            labelText: 'Location',
            hintText: 'Enter your address',
            prefixIcon: const Icon(Icons.location_on),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        const SizedBox(height: 12),

        // Vehicle Type Selection
        DropdownButtonFormField<String>(
          initialValue: _selectedVehicle,
          items: _vehicleTypes
              .map((v) => DropdownMenuItem(value: v, child: Text(v)))
              .toList(),
          onChanged: (v) => setState(() => _selectedVehicle = v ?? 'Sedan'),
          decoration: InputDecoration(
            labelText: 'Vehicle Type',
            prefixIcon: const Icon(Icons.directions_car),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        const SizedBox(height: 12),

        // Date Selection (null-safe)
        InkWell(
          onTap: _pickDate,
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Preferred Date',
              prefixIcon: const Icon(Icons.calendar_today),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: Text(
              _selectedDate != null
                  ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                  : 'Select date',
              style: TextStyle(
                color: _selectedDate != null ? Colors.black : Colors.grey[400],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Time Selection (null-safe)
        InkWell(
          onTap: _pickTime,
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Preferred Time',
              prefixIcon: const Icon(Icons.access_time),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: Text(
              _selectedTime != null ? _selectedTime!.format(context) : 'Select time',
              style: TextStyle(
                color: _selectedTime != null ? Colors.black : Colors.grey[400],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
