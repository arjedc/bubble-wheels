import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../constants/booking_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'customer_home.dart';

class BookingScreen extends StatefulWidget {
  final String serviceId;
  final String serviceName;
  final String providerId;
  final double price;

  const BookingScreen({
    required this.serviceId,
    required this.serviceName,
    required this.providerId,
    required this.price,
    super.key,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  String selectedService = "Standard Wash";
  final TextEditingController _locationController = TextEditingController();
  bool _isLoading = false;

  // Date & Time & Vehicle Selection
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  String selectedVehicle = "Sedan";

  final List<String> serviceTypes = [
    "Standard Wash",
    "Interior Clean",
    "Engine Wash",
    "Full Detail",
    "Premium Combo"
  ];

  final List<String> vehicleTypes = [
    "Sedan",
    "Hatchback",
    "MPV (Multi-Purpose Vehicle)",
    "SUV (Sport Utility Vehicle)",
    "Crossover",
    "Pickup Truck",
    "Van",
    "Luxury Car",
    "Electric Car (EV)",
    "Hybrid Car",
  ];

  Future<void> _pickDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => selectedDate = picked);
  }

  Future<void> _pickTime() async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => selectedTime = picked);
  }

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

  Future<void> _confirmBooking() async {
    if (_locationController.text.isEmpty || selectedDate == null || selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all details (location, date, and time)")),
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

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("User not logged in");
      }

      // Get customer name
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      String customerName = userDoc.data()?['name'] ?? user.email ?? 'Customer';

      // Format date and time for display (null-safe)
      String formattedDate = selectedDate != null
          ? "${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}"
          : '';
      if (!mounted) return;
      String formattedTime = selectedTime != null ? selectedTime!.format(context) : '';

      // Create booking
      await FirebaseFirestore.instance.collection('bookings').add({
        'serviceName': widget.serviceName,
        'serviceType': selectedService,
        'vehicleType': selectedVehicle,
        'location': _locationController.text,
        'date': formattedDate,
        'bookingTime': formattedTime,
        'status': 'pending',
        'time': FieldValue.serverTimestamp(),
        'userId': user.uid,
        'customerName': customerName,
        'providerId': widget.providerId,
        'serviceId': widget.serviceId,
        'amount': widget.price,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✓ Booking confirmed! Tracking your wash now."),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // Navigate to tracking tab
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const CustomerHomeScreen(initialIndex: 1),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e))),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text("Book a Wash", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textMain),
        titleTextStyle: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      body: SafeArea(top: false, child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.serviceName,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Base Price", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      Text(
                        "₱${widget.price.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Service Type Selection
            const Text("Select Service Type", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: serviceTypes.map((type) {
                bool isSelected = selectedService == type;
                return FilterChip(
                  label: Text(type, style: TextStyle(color: isSelected ? Colors.white : Colors.black87)),
                  selected: isSelected,
                  backgroundColor: Colors.white,
                  selectedColor: AppColors.primaryBlue,
                  side: BorderSide(
                    color: isSelected ? AppColors.primaryBlue : Colors.grey[300]!,
                  ),
                  onSelected: (val) => setState(() => selectedService = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),

            // Location Input
            const Text("Your Location", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: _locationController,
              decoration: InputDecoration(
                hintText: "Enter house number, street, and landmark",
                prefixIcon: const Icon(Icons.location_on, color: AppColors.primaryBlue),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.white,
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 28),

            // Date Selection
            const Text("Select Date", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, color: AppColors.primaryBlue, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          selectedDate == null
                              ? "Pick a date"
                              : "${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}",
                          style: TextStyle(
                            fontSize: 14,
                            color: selectedDate == null ? Colors.grey : Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Time Selection
            const Text("Select Time", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.access_time, color: AppColors.primaryBlue, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          selectedTime == null ? "Pick a time" : selectedTime!.format(context),
                          style: TextStyle(
                            fontSize: 14,
                            color: selectedTime == null ? Colors.grey : Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Vehicle Type Selection
            const Text("Vehicle Type", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButton<String>(
                value: selectedVehicle,
                isExpanded: true,
                underline: const SizedBox(),
                items: vehicleTypes.map((vehicle) {
                  return DropdownMenuItem<String>(
                    value: vehicle,
                    child: Text(vehicle, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedVehicle = value);
                  }
                },
              ),
            ),
            const SizedBox(height: 40),

            // Confirm Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _confirmBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        "BOOK NOW",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
              ),
            ),
          ],
        ),
      )),
    );
  }
}