import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/error_text.dart';
import '../widgets/field_label.dart';
import '../widgets/section_header.dart';
import 'owner_main_screen.dart';

class OwnerSignupScreen extends StatefulWidget {
  const OwnerSignupScreen({super.key});

  @override
  State<OwnerSignupScreen> createState() => _OwnerSignupScreenState();
}

class _OwnerSignupScreenState extends State<OwnerSignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController         = TextEditingController();
  final _emailController            = TextEditingController();
  final _phoneController            = TextEditingController();
  final _passwordController         = TextEditingController();
  final _confirmPasswordController  = TextEditingController();
  final _foodTruckNameController    = TextEditingController();
  final _foodTruckNumberController  = TextEditingController();
  final _operatingAddressController = TextEditingController();
  final _photoUrlController         = TextEditingController();

  bool _obscurePassword        = true;
  bool _obscureConfirmPassword = true;
  bool _passwordMismatch       = false;
  bool _emailInvalid           = false;
  bool _isLoading              = false;

  final Set<String> _selectedTruckTypes = {};

  final List<Map<String, dynamic>> _truckTypes = [
    {'label': 'Tacos',      'icon': Icons.local_dining},
    {'label': 'Fries',      'icon': Icons.fastfood},
    {'label': 'Pizza',      'icon': Icons.local_pizza},
    {'label': 'Tea',        'icon': Icons.emoji_food_beverage},
    {'label': 'Burger',     'icon': Icons.lunch_dining},
    {'label': 'Coffee',     'icon': Icons.coffee},
    {'label': 'Shawarma',   'icon': Icons.kebab_dining},
    {'label': 'Sushi',      'icon': Icons.set_meal},
    {'label': 'Desserts',   'icon': Icons.icecream},
    {'label': 'Smoothies',  'icon': Icons.local_bar},
    {'label': 'Sandwiches', 'icon': Icons.bakery_dining},
    {'label': 'Grills',     'icon': Icons.outdoor_grill},
  ];

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _foodTruckNameController.dispose();
    _foodTruckNumberController.dispose();
    _operatingAddressController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }

  void _validateEmail(String v) {
    setState(() {
      _emailInvalid = v.isNotEmpty &&
          !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v);
    });
  }

  void _validatePasswords() {
    setState(() {
      _passwordMismatch = _confirmPasswordController.text.isNotEmpty &&
          _passwordController.text != _confirmPasswordController.text;
    });
  }

  Future<void> _submit() async {
    _validatePasswords();
    if (_passwordMismatch || _emailInvalid) return;
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      await FirebaseFirestore.instance
          .collection('owners')
          .doc(credential.user!.uid)
          .set({
        'fullName':        _fullNameController.text.trim(),
        'email':           _emailController.text.trim(),
        'phone':           _phoneController.text.trim(),
        'foodTruckName':   _foodTruckNameController.text.trim(),
        'foodTruckNumber': _foodTruckNumberController.text.trim(),
        'truckTypes':      _selectedTruckTypes.toList(),
        'operatingAddress':_operatingAddressController.text.trim(),
        'photoUrl':        _photoUrlController.text.trim(),
        'role':            'owner',
        'createdAt':       FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const OwnerMainScreen()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Sign up failed. Please try again.';
      if (e.code == 'email-already-in-use') message = 'This email is already registered.';
      if (e.code == 'weak-password') message = 'Password must be at least 6 characters.';

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.titleDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Owner Sign Up',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: AppColors.titleDark,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Personal Information ───────────────────────────
              const SectionHeader('Personal Information'),
              const SizedBox(height: 12),

              FieldLabel('Full Name'),
              TextField(
                controller: _fullNameController,
                decoration: appInputDecoration(
                  hint: 'e.g. John Smith',
                  prefixIcon: Icons.person_outline,
                ),
              ),
              const SizedBox(height: 12),

              FieldLabel('Email Address'),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                onChanged: _validateEmail,
                decoration: appInputDecoration(
                  hint: 'e.g. owner@company.com',
                  prefixIcon: Icons.email_outlined,
                ),
              ),
              if (_emailInvalid) ErrorText('Please enter a valid email address.'),
              const SizedBox(height: 12),

              FieldLabel('Phone Number'),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: appInputDecoration(
                  hint: 'e.g. +966 50 000 0000',
                  prefixIcon: Icons.phone_outlined,
                ),
              ),
              const SizedBox(height: 12),

              FieldLabel('Profile Photo URL'),
              TextField(
                controller: _photoUrlController,
                keyboardType: TextInputType.url,
                decoration: appInputDecoration(
                  hint: 'https://example.com/photo.jpg',
                  prefixIcon: Icons.link_outlined,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Paste a link to your profile photo (optional)',
                style: TextStyle(fontSize: 11, color: AppColors.placeholder),
              ),
              const SizedBox(height: 12),

              FieldLabel('Password'),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                onChanged: (_) => _validatePasswords(),
                decoration: appInputDecoration(
                  hint: '••••••••',
                  prefixIcon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.iconGray,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              FieldLabel('Confirm Password'),
              TextField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                onChanged: (_) => _validatePasswords(),
                decoration: appInputDecoration(
                  hint: '••••••••',
                  prefixIcon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.iconGray,
                      size: 20,
                    ),
                    onPressed: () => setState(
                        () => _obscureConfirmPassword = !_obscureConfirmPassword),
                  ),
                ),
              ),
              if (_passwordMismatch) ErrorText('Passwords do not match.'),

              const SizedBox(height: 24),

              // ── Business Information ───────────────────────────
              const SectionHeader('Business Information', showAccent: true),
              const SizedBox(height: 12),

              FieldLabel('Food Truck Name'),
              TextField(
                controller: _foodTruckNameController,
                decoration: appInputDecoration(
                  hint: 'Enter your food truck name',
                  prefixIcon: Icons.storefront_outlined,
                ),
              ),
              const SizedBox(height: 12),

              FieldLabel('Food Truck Number'),
              TextField(
                controller: _foodTruckNumberController,
                decoration: appInputDecoration(
                  hint: 'e.g. MFT-00001',
                  prefixIcon: Icons.confirmation_number_outlined,
                ),
              ),
              const SizedBox(height: 12),

              FieldLabel('Truck Type'),
              const Text(
                'Select all that apply',
                style: TextStyle(fontSize: 11, color: AppColors.placeholder),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _truckTypes.map((item) {
                  final type     = item['label'] as String;
                  final icon     = item['icon'] as IconData;
                  final selected = _selectedTruckTypes.contains(type);
                  return GestureDetector(
                    onTap: () => setState(() {
                      if (selected) {
                        _selectedTruckTypes.remove(type);
                      } else {
                        _selectedTruckTypes.add(type);
                      }
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.sageDark : AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppColors.sageDark : AppColors.inputBorder,
                        ),
                        boxShadow: selected
                            ? [BoxShadow(
                                color: AppColors.sageDark.withValues(alpha: 0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              )]
                            : [],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon,
                              size: 15,
                              color: selected ? AppColors.white : AppColors.iconGray),
                          const SizedBox(width: 6),
                          Text(
                            type,
                            style: TextStyle(
                              color: selected ? AppColors.white : AppColors.textGray,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              FieldLabel('Operating Address'),
              TextField(
                controller: _operatingAddressController,
                decoration: appInputDecoration(
                  hint: 'e.g. King Fahd Road, Riyadh',
                  prefixIcon: Icons.location_on_outlined,
                ),
              ),
              const SizedBox(height: 28),

              // ── Submit ─────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.buttonYellow, AppColors.buttonYellowEnd],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: AppColors.titleDark,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: AppColors.titleDark)
                        : const Text(
                            'Create Owner Account',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppColors.titleDark,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(color: AppColors.textGray, fontSize: 13),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Text(
                        'Log In',
                        style: TextStyle(
                          color: AppColors.sageDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
