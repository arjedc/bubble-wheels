import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:carwash_app/colors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _nameController.text = user?.displayName ?? "";
  }

  Future<void> _updateInfo() async {
    try {
      if (_nameController.text.isNotEmpty) {
        // Update Firebase Auth & Firestore
        await user?.updateDisplayName(_nameController.text);
        await FirebaseFirestore.instance.collection('users').doc(user!.uid).update({
          'name': _nameController.text,
        });
      }
      
      if (_passwordController.text.isNotEmpty && _passwordController.text.length >= 6) {
        await user?.updatePassword(_passwordController.text);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile Updated!")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true, // Crucial
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text("Account Settings"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea( // Adds a buffer at the top/bottom
        child: SingleChildScrollView(
          // BouncingScrollPhysics makes it feel smoother when the keyboard pops up
          physics: const BouncingScrollPhysics(), 
          padding: EdgeInsets.only(
            left: 25,
            right: 25,
            top: 30,
            bottom: MediaQuery.of(context).viewInsets.bottom + 50, // Dynamic padding when keyboard appears
          ),
          child: Column(
            children: [
              _buildInputLabel("Full Name"),
              TextField(
                controller: _nameController,
                decoration: _inputStyle("Enter your full name"),
              ),
              const SizedBox(height: 20),
              
              _buildInputLabel("Email (Username)"),
              TextField(
                enabled: false, // Email usually stays fixed for security
                decoration: _inputStyle(user?.email ?? ""),
              ),
              const SizedBox(height: 20),
              
              _buildInputLabel("New Password"),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: _inputStyle("Leave blank to keep current"),
              ),
              const SizedBox(height: 40),
              
              ElevatedButton(
                onPressed: _updateInfo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text("Update Account", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8.0, left: 4),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
      ),
    );
  }

  InputDecoration _inputStyle(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    );
  }
}
