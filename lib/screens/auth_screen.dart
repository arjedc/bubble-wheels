import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../colors.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  bool isLogin = true;
  bool _isLoading = false;
  String email = '';
  String password = '';
  String name = '';
  String phone = '';
  String role = 'customer';

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    try {
      if (isLogin) {
        // Sign in existing user
        final UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        if (userCredential.user != null && mounted) {
          // Check if account is enabled by admin
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(userCredential.user!.uid)
              .get();
          
          final userData = userDoc.data();
          final isAccountEnabled = userData?['accountEnabled'] ?? true;
          
          if (!isAccountEnabled) {
            // Sign out the user immediately
            await FirebaseAuth.instance.signOut();
            
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Your account has been disabled by admin. Please contact support.'),
                  backgroundColor: Colors.red,
                  duration: Duration(seconds: 3),
                ),
              );
            }
            setState(() => _isLoading = false);
            return;
          }
          
          // User logged in successfully and account is enabled
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/');
        }
      } else {
        // Sign up new user with role assignment
        final UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        if (userCredential.user != null) {
          // Update display name
          await userCredential.user!.updateDisplayName(name);

          // For providers/owners, create a pending request
          if (role == 'provider') {
            // Create user document with pending status
            await FirebaseFirestore.instance
                .collection('users')
                .doc(userCredential.user!.uid)
                .set({
              'uid': userCredential.user!.uid,
              'email': email,
              'name': name,
              'displayName': name,
              'role': role,
              'accountStatus': 'pending',
              'accountEnabled': false,
              'createdAt': Timestamp.now(),
              'lastLogin': Timestamp.now(),
              'profileComplete': false,
            }, SetOptions(merge: true));

            // Create owner request document
            await FirebaseFirestore.instance.collection('owner_requests').add({
              'userId': userCredential.user!.uid,
              'email': email,
              'businessName': name,
              'phone': phone,
              'status': 'pending',
              'createdAt': Timestamp.now(),
              'message': 'New owner account request',
            });

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Welcome, $name! Your account is pending admin approval. Please check your email for updates.'),
                  backgroundColor: Colors.amber[700],
                  duration: const Duration(seconds: 4),
                ),
              );

              // Navigate to pending approval screen
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) {
                  Navigator.pushReplacementNamed(context, '/');
                }
              });
            }
          } else if (role == 'customer') {
            // For customers, also create pending account for admin approval
            await FirebaseFirestore.instance
                .collection('users')
                .doc(userCredential.user!.uid)
                .set({
              'uid': userCredential.user!.uid,
              'email': email,
              'name': name,
              'displayName': name,
              'role': role,
              'accountStatus': 'pending',
              'accountEnabled': false,
              'createdAt': Timestamp.now(),
              'lastLogin': Timestamp.now(),
              'profileComplete': false,
            }, SetOptions(merge: true));

            // Create customer request document
            await FirebaseFirestore.instance.collection('customer_requests').add({
              'userId': userCredential.user!.uid,
              'email': email,
              'fullName': name,
              'status': 'pending',
              'userType': 'customer',
              'createdAt': Timestamp.now(),
            });

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Welcome, $name! Your account is pending admin approval. Please check your email for updates.'),
                  backgroundColor: Colors.amber[700],
                  duration: const Duration(seconds: 4),
                ),
              );

              // Navigate to splash screen which will route based on role
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) {
                  Navigator.pushReplacementNamed(context, '/');
                }
              });
            }
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        // Covers 'invalid-credential', which newer Firebase projects return
        // for both a wrong password and an unknown email.
        final errorMessage = friendlyError(e);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red[700],
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cardBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 60),
                Image.asset(
                  'assets/images/logo.jpg',
                  height: 80,
                  width: 80,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 20),
                Text(
                  isLogin ? "Welcome Back" : "Let's Get Started",
                  style: const TextStyle(
                    fontSize: 28, 
                    fontWeight: FontWeight.bold, 
                    color: AppColors.textMain,
                    letterSpacing: -0.5
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isLogin ? "Sign in to continue" : "Create your account",
                  style: const TextStyle(fontSize: 16, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 50),
                if (!isLogin) ...[
                  const Text("What are you?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textMain)),
                  const SizedBox(height: 15),
                  _buildRoleSelector(),
                  const SizedBox(height: 30),
                  _buildProfessionalField("Full Name", Icons.person_outline, false, (val) => name = val!),
                  const SizedBox(height: 20),
                  if (role == 'provider') ...[_buildProfessionalField("Phone Number", Icons.phone_outlined, false, (val) => phone = val!), const SizedBox(height: 20),],
                ],
                _buildProfessionalField("Email Address", Icons.email_outlined, false, (val) => email = val!),
                const SizedBox(height: 20),
                _buildProfessionalField("Password", Icons.lock_outline, true, (val) => password = val!),
                
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      elevation: 3,
                      shadowColor: AppColors.primaryBlue.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      disabledBackgroundColor: AppColors.primaryBlue.withValues(alpha: 0.5),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            isLogin ? "Log In" : "Sign Up",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: _isLoading ? null : () => setState(() => isLogin = !isLogin),
                  child: Text(
                    isLogin ? "New user? Create account" : "Already have an account? Log In",
                    style: const TextStyle(color: AppColors.primaryBlue),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfessionalField(String label, IconData icon, bool isPass, Function(String?) onSave) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: TextFormField(
        obscureText: isPass,
        style: const TextStyle(color: AppColors.textMain),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: AppColors.textSecondary),
          hintText: label,
          hintStyle: const TextStyle(color: AppColors.textSecondary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        ),
        keyboardType: label.contains('Email') ? TextInputType.emailAddress : (label.contains('Phone') ? TextInputType.phone : null),
        autocorrect: false,
        validator: (v) {
          final t = (v ?? '').trim();
          if (t.isEmpty) return 'Enter your ${label.toLowerCase()}';
          if (label.contains('Email') && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
            return "That email doesn't look right";
          }
          if (isPass && !isLogin && t.length < 6) return 'Use at least 6 characters';
          return null;
        },
        onSaved: onSave,
      ),
    );
  }

  // Role Selector for Signup
  Widget _buildRoleSelector() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => role = 'customer'),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: role == 'customer' ? AppColors.primaryBlue : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: role == 'customer' ? AppColors.primaryBlue : Colors.grey[300]!,
                      width: 2,
                    ),
                    boxShadow: role == 'customer'
                        ? [BoxShadow(color: AppColors.primaryBlue.withValues(alpha: 0.3), blurRadius: 10)]
                        : [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5)],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.person,
                        size: 32,
                        color: role == 'customer' ? Colors.white : AppColors.primaryBlue,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Customer",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: role == 'customer' ? Colors.white : AppColors.textMain,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => role = 'provider'),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: role == 'provider' ? AppColors.primaryBlue : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: role == 'provider' ? AppColors.primaryBlue : Colors.grey[300]!,
                      width: 2,
                    ),
                    boxShadow: role == 'provider'
                        ? [BoxShadow(color: AppColors.primaryBlue.withValues(alpha: 0.3), blurRadius: 10)]
                        : [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5)],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.storefront,
                        size: 32,
                        color: role == 'provider' ? Colors.white : AppColors.primaryBlue,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Owner",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: role == 'provider' ? Colors.white : AppColors.textMain,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        // Show notification for owner role
        if (role == 'provider') ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber[50],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.amber[200]!,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_rounded,
                  color: Colors.amber[700],
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Admin Approval Required',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber[900],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your account requires admin approval. You\'ll be notified once it\'s approved.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.amber[800],
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

