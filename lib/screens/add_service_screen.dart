import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';

/// Owner Service Creation & Management Screen
/// Allows service owners to:
/// - Create new services with dynamic task list
/// - Edit existing services
/// - Manage service types (tasks) and pricing
/// 
/// BULLETPROOF SCHEMA: checklist: [{task: String, price: double}, ...] (MANDATORY - never null)
class AddServiceScreen extends StatefulWidget {
  final DocumentSnapshot? editDoc;

  const AddServiceScreen({super.key, this.editDoc});

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final _serviceNameController = TextEditingController();
  final _descriptionController = TextEditingController();

  // Predefined task templates for quick selection
  final List<String> standardTasks = [
    'Exterior Wash',
    'Interior Vacuum',
    'Engine Detailing',
    'Waxing',
    'Interior Wipe Down',
    'Tire Cleaning',
    'Window Cleaning',
    'Undercarriage Wash',
    'Air Freshener',
    'Floor Mats Cleaning',
  ];

  // Dynamic checklist array (MANDATORY - never null, always array)
  List<Map<String, dynamic>> serviceTypes = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    // Load existing service if editing
    if (widget.editDoc != null) {
      var data = widget.editDoc?.data() as Map<String, dynamic>?;
      if (data != null) {
        _serviceNameController.text =
            (data['serviceName'] as String?) ?? '';
        _descriptionController.text =
            (data['serviceDescription'] as String?) ?? '';

        // Load existing checklist with null safety (try both field names for backwards compatibility)
        final existing = (data['checklist'] as List?) ?? (data['serviceTypes'] as List?) ?? [];
        for (var item in existing) {
          if (item is Map<String, dynamic>) {
            serviceTypes.add({
              'task': (item['task'] as String?) ?? '',
              'price': _safeDoubleValue(item['price']),
              'estimatedTime': ((item['estimatedTime'] as num?) ?? 30).toInt(),
            });
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _serviceNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Add new service type (task)
  void _addServiceType() {
    showDialog(
      context: context,
      builder: (context) => _ServiceTypeDialog(
        onAdd: (task, price, estimatedTime) {
          setState(() {
            serviceTypes.add({
              'task': task,
              'price': price,
              'estimatedTime': estimatedTime,
            });
          });
          Navigator.pop(context);
        },
        standardTasks: standardTasks,
      ),
    );
  }

  /// Remove service type by index
  void _removeServiceType(int index) {
    setState(() => serviceTypes.removeAt(index));
  }

  /// Save service to Firestore
  Future<void> _saveService() async {
    // Validation
    if (_serviceNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Service name is required')),
      );
      return;
    }

    if (serviceTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one task')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User not authenticated'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Calculate total price from all service types
      double totalPrice = 0.0;
      for (var type in serviceTypes) {
        final price = _safeDoubleValue(type['price']);
        totalPrice += price;
      }

      // Build service data with BULLETPROOF SCHEMA
      // checklist is MANDATORY - always array, never null
      Map<String, dynamic> serviceData = {
        'serviceName': _serviceNameController.text.trim(),
        'serviceDescription': _descriptionController.text.trim(),
        'providerId': currentUser.uid,
        'checklist': serviceTypes,  // MANDATORY - never null, always array
        'totalPrice': totalPrice,
        'isAvailable': true,
        'rating': 4.5,
        'duration': 45,
        'imageType': 'sedan',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (widget.editDoc == null) {
        // Create new service
        final docRef = await FirebaseFirestore.instance
            .collection('services')
            .add(serviceData);

        print(
            '✓ Service created: ${docRef.id} with ${serviceTypes.length} tasks');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ Service created successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          await Future.delayed(const Duration(milliseconds: 500));
          if (!mounted) return;
          Navigator.pop(context, true);
        }
      } else {
        // Update existing service
        final Map<String, dynamic> updateData = Map.from(serviceData);
        updateData.remove('createdAt');
        updateData['updatedAt'] = FieldValue.serverTimestamp();

        if (widget.editDoc != null) {
          await widget.editDoc!.reference.update(updateData);
          print('✓ Service updated: ${widget.editDoc?.id ?? 'unknown'}');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ Service updated successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          await Future.delayed(const Duration(milliseconds: 500));
          if (!mounted) return;
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      print('❌ Error saving service: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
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
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        title: Text(
          widget.editDoc == null ? 'Create Service' : 'Edit Service',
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
            // Service Name
            TextField(
              controller: _serviceNameController,
              decoration: InputDecoration(
                labelText: 'Service Name',
                hintText: 'e.g., Premium Car Wash',
                prefixIcon: const Icon(Icons.business),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),

            // Description
            TextField(
              controller: _descriptionController,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Describe your service...',
                prefixIcon: const Icon(Icons.description),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(height: 24),

            // Service Types Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Service Tasks',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    Text(
                      '${serviceTypes.length} task${serviceTypes.length != 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _addServiceType,
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text('Add Task', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Service Types List
            if (serviceTypes.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300] ?? Colors.grey),
                ),
                child: Column(
                  children: [
                    Icon(Icons.task_outlined, size: 40, color: Colors.grey[400]),
                    const SizedBox(height: 12),
                    Text(
                      'No tasks added yet',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Click "Add Task" to get started',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: List.generate(serviceTypes.length, (index) {
                  final type = serviceTypes[index];
                  final task = (type['task'] as String?) ?? '';
                  final price = _safeDoubleValue(type['price']);
                  final estimatedTime = (type['estimatedTime'] as int?) ?? 30;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300] ?? Colors.grey),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMain,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      '₱${price.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Icon(Icons.access_time, size: 12, color: Colors.grey[600]),
                                    const SizedBox(width: 4),
                                    Text(
                                      '~${estimatedTime}min',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _removeServiceType(index),
                            icon: const Icon(Icons.delete, color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            const SizedBox(height: 24),

            // Total Price Summary
            if (serviceTypes.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryBlue, width: 2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Price (All Tasks)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMain,
                      ),
                    ),
                    Text(
                      '₱${serviceTypes.fold<double>(0.0, (sum, type) => sum + _safeDoubleValue(type['price'])).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveService,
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
                    : Text(
                        widget.editDoc == null ? 'Create Service' : 'Update Service',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      )),
    );
  }
}

/// Dialog for adding a new service type
class _ServiceTypeDialog extends StatefulWidget {
  final Function(String task, double price, int estimatedTime) onAdd;
  final List<String> standardTasks;

  const _ServiceTypeDialog({
    required this.onAdd,
    required this.standardTasks,
  });

  @override
  State<_ServiceTypeDialog> createState() => _ServiceTypeDialogState();
}

class _ServiceTypeDialogState extends State<_ServiceTypeDialog> {
  late TextEditingController _taskController;
  late TextEditingController _priceController;
  late TextEditingController _timeController;
  String? _selectedStandardTask;

  @override
  void initState() {
    super.initState();
    _taskController = TextEditingController();
    _priceController = TextEditingController();
    _timeController = TextEditingController(text: '30');
  }

  @override
  void dispose() {
    _taskController.dispose();
    _priceController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  void _submit() {
    final task = _selectedStandardTask ?? _taskController.text.trim();
    final priceText = _priceController.text.trim();
    final timeText = _timeController.text.trim();

    if (task.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a task name')),
      );
      return;
    }

    if (priceText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a price')),
      );
      return;
    }

    if (timeText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter estimated time')),
      );
      return;
    }

    try {
      final price = double.parse(priceText);
      final time = int.parse(timeText);
      
      if (time <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estimated time must be greater than 0')),
        );
        return;
      }
      
      widget.onAdd(task, price, time);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid input format')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: const Text('Add Service Task'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Standard Tasks Dropdown (Optional)
            const Text(
              'Quick Select (Optional)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedStandardTask,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('None'),
                ),
                ...widget.standardTasks
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    ,
              ],
              onChanged: (v) => setState(() => _selectedStandardTask = v),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            const SizedBox(height: 16),

            // Custom Task Name
            const Text(
              'Task Name',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _taskController,
              enabled: _selectedStandardTask == null,
              decoration: InputDecoration(
                hintText: 'Enter task name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            const SizedBox(height: 16),

            // Price
            const Text(
              'Price (₱)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                hintText: 'e.g., 150.00',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            const SizedBox(height: 16),

            // Estimated Time
            const Text(
              'Estimated Time (minutes)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _timeController,
              keyboardType: const TextInputType.numberWithOptions(signed: false),
              decoration: InputDecoration(
                hintText: 'e.g., 30',
                suffixText: 'min',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Add Task',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
