import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'package:carwash_app/screens/add_service_screen.dart';
import 'package:carwash_app/constants/service_images.dart';

/// Clean Services Management Screen
/// Owners can view, edit, and create service offerings
class OwnerServicesScreen extends StatelessWidget {
  const OwnerServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    // Guard: Redirect to login if user is not authenticated
    if (currentUser == null) {
      return const Scaffold(
        body: SafeArea(child: Center(
          child: Text("Please log in"),
        )),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "My Services",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Manage your service offerings",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Services List
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('services')
                .where('providerId', isEqualTo: currentUser.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: CircularProgressIndicator(color: AppColors.primaryBlue),
                    ),
                  ),
                );
              }

              if (!snapshot.hasData || (snapshot.data?.docs.isEmpty ?? true)) {
                return SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        children: [
                          Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          const Text(
                            "No services yet",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Create your first service offering",
                            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AddServiceScreen()),
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text("Add Service"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.builder(
                  itemCount: (snapshot.data?.docs.length ?? 0) + 1,
                  itemBuilder: (context, index) {
                    // Add Service button at end
                    if (index == (snapshot.data?.docs.length ?? 0)) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 16, bottom: 32),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AddServiceScreen()),
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text("Add Another Service"),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.primaryBlue, width: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    var doc = (snapshot.data?.docs ?? [])[index];
                    return _buildServiceCard(context, doc);
                  },
                ),
              );
            },
          ),
        ],
      )),
    );
  }

  /// Safe double value extraction with fallback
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

  Widget _buildServiceCard(BuildContext context, DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>?;
    
    // NULL-SAFE: All field extraction with dual-key support for backwards compatibility
    final String serviceName = (data?['name'] as String?) ?? (data?['serviceName'] as String?) ?? 'Service';
    final String description = (data?['description'] as String?) ?? (data?['serviceDescription'] as String?) ?? 'No description';
    final double price = _safeDoubleValue(data?['price'] ?? data?['totalPrice']);
    final String imageType = (data?['imageType'] as String?) ?? 'sedan';
    
    // BULLETPROOF: Checklist is MANDATORY - if missing, show empty list
    final List<dynamic> checklistRaw = (data?['checklist'] as List?) ?? [];
    final List<Map<String, dynamic>> checklist = 
        checklistRaw.whereType<Map<String, dynamic>>().toList();
    
    // Calculate total estimated time from all tasks
    int totalEstimatedTime = 0;
    for (var task in checklist) {
      final taskTime = ((task['estimatedTime'] as num?) ?? 30).toInt();
      totalEstimatedTime += taskTime;
    }
    
    final bool isAvailable = (data?['isAvailable'] as bool?) ?? true;

      return Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.only(bottom: 16),
        elevation: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Image (Bulletproof with fallback container)
            Container(
              height: 140,
              width: double.infinity,
              color: Colors.grey[200],
              child: Image.asset(
                ServiceImages.imageMap[imageType] ?? ServiceImages.imageMap['sedan'] ?? 'assets/images/default_car.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey[300],
                  child: const Icon(Icons.local_car_wash, color: Colors.grey, size: 40),
                ),
              ),
            ),
            // Service Info
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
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
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "₱${price.toStringAsFixed(0)}",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Metadata Row with Real-time Rating and Calculated Time
                  Row(
                    children: [
                      Icon(Icons.schedule, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text('~${totalEstimatedTime}min', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                      const SizedBox(width: 12),
                      // Real-time Rating
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('bookings')
                            .where('serviceId', isEqualTo: doc.id)
                            .snapshots(),
                        builder: (context, ratingSnapshot) {
                          if (!ratingSnapshot.hasData || ratingSnapshot.data!.docs.isEmpty) {
                            return Row(
                              children: [
                                Icon(Icons.star_outline, size: 14, color: Colors.grey[400]),
                                const SizedBox(width: 4),
                                Text('No ratings', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                              ],
                            );
                          }

                          double totalRating = 0;
                          int ratingCount = 0;
                          for (var ratingDoc in ratingSnapshot.data!.docs) {
                            try {
                              final ratingData = ratingDoc.data() as Map<String, dynamic>;
                              if (ratingData.containsKey('rating') && ratingData['rating'] != null) {
                                final rating = (ratingData['rating'] as num?)?.toDouble() ?? 0;
                                if (rating > 0) {
                                  totalRating += rating;
                                  ratingCount++;
                                }
                              }
                            } catch (e) {
                              continue;
                            }
                          }
                          
                          if (ratingCount == 0) {
                            return Row(
                              children: [
                                Icon(Icons.star_outline, size: 14, color: Colors.grey[400]),
                                const SizedBox(width: 4),
                                Text('No ratings', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                              ],
                            );
                          }
                          
                          double avgRating = totalRating / ratingCount;

                          return Row(
                            children: [
                              Icon(Icons.star, size: 14, color: Colors.amber),
                              const SizedBox(width: 4),
                              Text(
                                '${avgRating.toStringAsFixed(1)} ($ratingCount)',
                                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isAvailable ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isAvailable ? 'Available' : 'Unavailable',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isAvailable ? Colors.green : Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Checklist preview
                  if (checklist.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[200] ?? Colors.grey),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${checklist.length} tasks included",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...checklist.take(3).map((task) {
                            var taskData = task as Map<String, dynamic>?;
                            final taskName = (taskData?['task'] as String?) ?? 'Task';
                            final taskPrice = _safeDoubleValue(taskData?['price']);
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle, size: 14, color: Colors.green),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      taskName,
                                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '₱${taskPrice.toStringAsFixed(0)}',
                                    style: TextStyle(fontSize: 11, color: AppColors.primaryBlue, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            );
                          }),
                          if (checklist.length > 3)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                "+${checklist.length - 3} more tasks",
                                style: TextStyle(fontSize: 11, color: Colors.grey[600], fontStyle: FontStyle.italic),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddServiceScreen(editDoc: doc),
                            ),
                          ),
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text("Edit"),
                          style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showDeleteConfirmation(context, doc.id),
                        icon: const Icon(Icons.delete, size: 16),
                        label: const Text("Delete"),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, String serviceId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Service?"),
        content: const Text("This action cannot be undone. Are you sure?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('services').doc(serviceId).delete();
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}


