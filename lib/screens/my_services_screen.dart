import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carwash_app/colors.dart';
import 'package:carwash_app/constants/service_images.dart';
import 'package:carwash_app/screens/add_service_screen.dart';

class MyServicesScreen extends StatelessWidget {
  const MyServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.primaryBlue,
        title: const Text("My Services", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
      body: _buildServicesList(currentUser?.uid ?? ''),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryBlue,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddServiceScreen()),
          );
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Add Service", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildServicesList(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('services')
          .where('providerId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
        }

        if ((snapshot.data?.docs.isEmpty ?? true)) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.restaurant_menu_outlined, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 15),
                const Text("No services yet", style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
                const SizedBox(height: 10),
                const Text("Use the + button to add your first service", style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data?.docs.length ?? 0,
          itemBuilder: (context, index) {
            var doc = (snapshot.data?.docs ?? [])[index];
            var data = doc.data() as Map<String, dynamic>;
            return _buildServiceCard(context, doc, data);
          },
        );
      },
    );
  }

  Widget _buildServiceCard(BuildContext context, DocumentSnapshot doc, Map<String, dynamic> data) {
    String vehicleType = data['imageType'] ?? 'car';
    bool waterAvailable = data['requiresWater'] ?? true;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          // BIG AUTOMATIC VEHICLE IMAGE
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Image.asset(
              ServiceImages.getImage(vehicleType),
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 140,
                color: Colors.grey[300],
                child: const Icon(Icons.local_car_wash, size: 40, color: Colors.grey),
              ),
            ),
          ),
          ListTile(
            title: Text((data['name'] as String?) ?? (data['serviceName'] as String?) ?? 'Service', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Text("₱${(data['price'] as num?) ?? (data['totalPrice'] as num?) ?? 0}", style: const TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.bold)),
            trailing: IconButton(
              icon: const Icon(Icons.edit_outlined, color: AppColors.primaryBlue),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AddServiceScreen(editDoc: doc)),
                );
              },
            ),
          ),
          // WATER REQUIREMENT CHIP
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.opacity, size: 14, color: waterAvailable ? Colors.blue : Colors.grey),
                const SizedBox(width: 5),
                Text(
                  waterAvailable ? "Water Needed" : "Dry Wash Option",
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const Spacer(),
                Text(
                  ServiceImages.getLabel(vehicleType),
                  style: const TextStyle(fontSize: 11, color: Colors.blue, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
