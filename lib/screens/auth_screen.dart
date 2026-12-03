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

  final _emailController = TextEditingController();
  bool _showPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _resetPassword() async {
    final address = _emailController.text.trim();
    if (!address.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email above first, then tap "Forgot password?" again.')),
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: address);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('If $address has an account, a reset link is on its way.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset('assets/images/logo.jpg', height: 112, width: 112, fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Bubble Wheels',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.textMain, letterSpacing: -0.4)),
                      const SizedBox(height: 28),
                      Text(isLogin ? 'Sign in' : 'Create your account',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.textMain)),
                      const SizedBox(height: 4),
                      Text(
                        isLogin ? 'Book a wash, track it, and see your history.' : 'Takes less than a minute.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
                      ),
                      const SizedBox(height: 28),
                      if (!isLogin) ...[
                        _buildRoleSelector(),
                        const SizedBox(height: 20),
                        _field(
                          label: 'Full name',
                          icon: Icons.person_outline,
                          autofill: const [AutofillHints.name],
                          capitalization: TextCapitalization.words,
                          validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null,
                          onSaved: (v) => name = v!.trim(),
                        ),
                        const SizedBox(height: 14),
                        if (role == 'provider') ...[
                          _field(
                            label: 'Phone number',
                            icon: Icons.phone_outlined,
                            keyboard: TextInputType.phone,
                            autofill: const [AutofillHints.telephoneNumber],
                            validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10
                                ? 'Enter a valid mobile number'
                                : null,
                            onSaved: (v) => phone = v!.trim(),
                          ),
                          const SizedBox(height: 14),
                        ],
                      ],
                      _field(
                        label: 'Email',
                        icon: Icons.mail_outline,
                        controller: _emailController,
                        keyboard: TextInputType.emailAddress,
                        autofill: const [AutofillHints.email],
                        validator: (v) {
                          final t = (v ?? '').trim();
                          if (t.isEmpty) return 'Enter your email';
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return "That email doesn't look right";
                          return null;
                        },
                        onSaved: (v) => email = v!.trim(),
                      ),
                      const SizedBox(height: 14),
                      _field(
                        label: 'Password',
                        icon: Icons.lock_outline,
                        obscure: !_showPassword,
                        autofill: [isLogin ? AutofillHints.password : AutofillHints.newPassword],
                        action: TextInputAction.done,
                        onSubmitted: (_) => _isLoading ? null : _submit(),
                        suffix: IconButton(
                          tooltip: _showPassword ? 'Hide password' : 'Show password',
                          icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                        validator: (v) {
                          if ((v ?? '').isEmpty) return 'Enter your password';
                          if (!isLogin && v!.length < 6) return 'Use at least 6 characters';
                          return null;
                        },
                        onSaved: (v) => password = v!,
                      ),
                      if (isLogin)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading ? null : _resetPassword,
                            child: const Text('Forgot password?'),
                          ),
                        )
                      else
                        const SizedBox(height: 20),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: _isLoading ? null : _submit,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : Text(isLogin ? 'Sign in' : 'Create account'),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(isLogin ? 'New here?' : 'Already have an account?',
                              style: const TextStyle(color: AppColors.textSecondary)),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : () {
                                    _formKey.currentState?.reset();
                                    setState(() => isLogin = !isLogin);
                                  },
                            child: Text(isLogin ? 'Create an account' : 'Sign in'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required IconData icon,
    required FormFieldValidator<String> validator,
    required FormFieldSetter<String> onSaved,
    TextEditingController? controller,
    TextInputType? keyboard,
    Iterable<String>? autofill,
    TextCapitalization capitalization = TextCapitalization.none,
    TextInputAction action = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
    bool obscure = false,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      autofillHints: autofill,
      textCapitalization: capitalization,
      textInputAction: action,
      onFieldSubmitted: onSubmitted,
      autocorrect: false,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), suffixIcon: suffix),
      validator: validator,
      onSaved: onSaved,
    );
  }

  Widget _buildRoleSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('I want to', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textMain)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'customer', label: Text('Book washes'), icon: Icon(Icons.directions_car_outlined)),
            ButtonSegment(value: 'provider', label: Text('Offer washes'), icon: Icon(Icons.storefront_outlined)),
          ],
          selected: {role},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => role = v.first),
        ),
        if (role == 'provider') ...[
          const SizedBox(height: 10),
          const Text(
            'Owner accounts are reviewed by an admin before you can take jobs. We\'ll let you know once it\'s approved.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
          ),
        ],
      ],
    );
  }
}
