import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:carwash_app/colors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _businessNameController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    _nameController.text = user?.displayName ?? '';
    _emailController.text = user?.email ?? '';

    // Load additional data from Firestore
    if (user != null) {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        var data = userDoc.data() as Map<String, dynamic>;
        setState(() {
          _phoneController.text = data['phone'] ?? '';
          _businessNameController.text = data['businessName'] ?? '';
        });
      }
    }
  }

  void _updateProfile() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Name cannot be empty")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      // Update Firebase Auth fields
      if (_nameController.text.isNotEmpty && _nameController.text != user?.displayName) {
        await user?.updateDisplayName(_nameController.text);
      }

      // Update Firebase Auth password if new password provided
      if (_passwordController.text.isNotEmpty) {
        if (_passwordController.text.length < 6) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Password must be at least 6 characters")),
          );
          setState(() => _isLoading = false);
          return;
        }
        await user?.updatePassword(_passwordController.text);
      }

      // Update Firestore user document
      await FirebaseFirestore.instance.collection('users').doc(user?.uid).update({
        'name': _nameController.text,
        'phone': _phoneController.text,
        'businessName': _businessNameController.text,
        'updatedAt': Timestamp.now(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile Updated Successfully!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e)), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _businessNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text("Edit Profile"),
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
            // Full Name Field
            const Text("Full Name", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain)),
            const SizedBox(height: 8),
            _buildTextField(_nameController, "Full Name", Icons.person),
            const SizedBox(height: 20),

            // Email Field (Read-only)
            const Text("Email", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain)),
            const SizedBox(height: 8),
            _buildTextField(_emailController, "Email", Icons.email, readOnly: true),
            const SizedBox(height: 20),

            // Phone Field
            const Text("Phone Number", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain)),
            const SizedBox(height: 8),
            _buildTextField(_phoneController, "Phone Number", Icons.phone),
            const SizedBox(height: 20),

            // Business Name (for providers)
            const Text("Business Name", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain)),
            const SizedBox(height: 8),
            _buildTextField(_businessNameController, "Business Name", Icons.store),
            const SizedBox(height: 20),

            // New Password Field (Optional)
            const Text("Change Password", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain)),
            const SizedBox(height: 8),
            _buildTextField(
              _passwordController,
              "New Password (min 6 characters)",
              Icons.lock,
              isPassword: true,
              optional: true,
            ),
            const SizedBox(height: 30),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _updateProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  disabledBackgroundColor: AppColors.primaryBlue.withValues(alpha: 0.5),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        "Save Changes",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      )),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isPassword = false,
    bool readOnly = false,
    bool optional = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.2)),
      ),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        obscureText: isPassword,
        decoration: InputDecoration(
          labelText: optional ? "$label (optional)" : label,
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          prefixIcon: Icon(icon, color: AppColors.primaryBlue),
        ),
        style: const TextStyle(color: AppColors.textMain, fontWeight: FontWeight.w500),
      ),
    );
  }
}
