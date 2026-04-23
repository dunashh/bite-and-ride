import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_colors.dart';
import 'customer_login_screen.dart';
import 'customer_home_screen.dart';
import 'location_picker_screen.dart';

class CustomerSignupScreen extends StatefulWidget {
  const CustomerSignupScreen({super.key});

  @override
  State<CustomerSignupScreen> createState() => _CustomerSignupScreenState();
}

class _CustomerSignupScreenState extends State<CustomerSignupScreen> {
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _selectedGender;
  bool _isLoading = false;

  String? _nameError;
  String? _emailError;
  String? _phoneError;
  String? _passwordError;
  String? _confirmError;
  String? _genderError;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _addressController = TextEditingController();
  LatLng? _pickedLocation;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  bool _validate() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    setState(() {
      _nameError = _nameController.text.trim().isEmpty ? 'Please enter your full name.' : null;
      _emailError = email.isEmpty
          ? 'Please enter your email.'
          : !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)
              ? 'Please enter a valid email address.'
              : null;
      final phone = _phoneController.text.trim();
      _phoneError = phone.isEmpty
          ? 'Please enter your phone number.'
          : !RegExp(r'^(\d{10}|966\d{9})$').hasMatch(phone)
              ? 'Enter 10 digits (e.g. 0501234567) or 966XXXXXXXXX.'
              : null;
      _passwordError = password.isEmpty
          ? 'Please enter a password.'
          : password.length < 6
              ? 'Password must be at least 6 characters.'
              : null;
      _confirmError = _confirmPasswordController.text.isEmpty
          ? 'Please confirm your password.'
          : _confirmPasswordController.text != password
              ? 'Passwords do not match.'
              : null;
      _genderError = _selectedGender == null ? 'Please select your gender.' : null;
    });
    return _nameError == null && _emailError == null && _phoneError == null &&
        _passwordError == null && _confirmError == null && _genderError == null;
  }

  Future<void> _signUp() async {
    if (!_validate()) return;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await FirebaseFirestore.instance.collection('customers').doc(credential.user!.uid).set({
        'name': name,
        'email': email,
        'phone': phone,
        'gender': _selectedGender,
        'address': _addressController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        if (_pickedLocation != null) ...{
          'latitude':  _pickedLocation!.latitude,
          'longitude': _pickedLocation!.longitude,
        },
      });
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const CustomerHomeScreen()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message;
      if (e.code == 'email-already-in-use') {
        message = 'This email is already registered.';
      } else if (e.code == 'weak-password') {
        message = 'Password must be at least 6 characters.';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      } else {
        message = 'Something went wrong. Please try again.';
      }
      _showError(message);
    } catch (e) {
      _showError('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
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
          onPressed: () => Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const CustomerLoginScreen()),
            (_) => false,
          ),
        ),
        title: const Text(
          'Customer Sign Up',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: AppColors.titleDark,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const SizedBox(height: 20),

              // Full Name
              _buildLabel('Full Name'),
              _buildInputField(
                controller: _nameController,
                icon: Icons.person_outline,
                hint: 'Enter your full name',
                errorText: _nameError,
                onChanged: () => setState(() => _nameError = null),
              ),
              const SizedBox(height: 14),

              // Email Address
              _buildLabel('Email Address'),
              _buildInputField(
                controller: _emailController,
                icon: Icons.email_outlined,
                hint: 'Enter your email address',
                keyboardType: TextInputType.emailAddress,
                errorText: _emailError,
                onChanged: () => setState(() => _emailError = null),
              ),
              const SizedBox(height: 14),

              // Phone Number
              _buildLabel('Phone Number'),
              _buildInputField(
                controller: _phoneController,
                icon: Icons.phone_outlined,
                hint: '05XXXXXXXX or 966XXXXXXXXX',
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                errorText: _phoneError,
                onChanged: () => setState(() => _phoneError = null),
              ),
              const SizedBox(height: 14),

              // Password
              _buildLabel('Password'),
              _buildPasswordField(
                controller: _passwordController,
                hint: 'Create a strong password',
                obscure: _obscurePassword,
                onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                errorText: _passwordError,
                onChanged: () => setState(() => _passwordError = null),
              ),
              const SizedBox(height: 14),

              // Confirm Password
              _buildLabel('Confirm Password'),
              _buildPasswordField(
                controller: _confirmPasswordController,
                hint: 'Re-enter your password',
                obscure: _obscureConfirm,
                onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
                errorText: _confirmError,
                onChanged: () => setState(() => _confirmError = null),
              ),
              const SizedBox(height: 14),

              // Gender
              _buildLabel('Gender'),
              _buildGenderDropdown(),
              const SizedBox(height: 14),

              // Address
              _buildLabel('Address (optional)'),
              _buildMapPickerButton(),
              const SizedBox(height: 20),

              // Sign Up Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.buttonYellow,
                        AppColors.buttonYellowEnd,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.buttonYellowEnd.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _signUp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Sign Up',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.titleDark,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Already have an account?
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Already have an account? ',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textGray,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CustomerLoginScreen(),
                      ),
                    ),
                    child: Text(
                      'Log In',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.sageDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMapPickerButton() {
    final hasLocation = _pickedLocation != null;
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push<LocationPickerResult>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                LocationPickerScreen(initialLocation: _pickedLocation),
          ),
        );
        if (result != null && mounted) {
          setState(() {
            _pickedLocation = result.location;
            _addressController.text = result.address;
          });
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: hasLocation
              ? AppColors.sageDark.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasLocation ? AppColors.sageDark : AppColors.inputBorder,
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              hasLocation ? Icons.location_on : Icons.add_location_alt_outlined,
              color: hasLocation ? AppColors.sageDark : AppColors.iconGray,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                hasLocation
                    ? _addressController.text
                    : 'Pin your location on the map',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  color: hasLocation
                      ? AppColors.sageDark
                      : AppColors.placeholder,
                  fontWeight:
                      hasLocation ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.iconGray, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.labelDark,
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? errorText,
    VoidCallback? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: errorText != null ? Colors.redAccent : AppColors.inputBorder,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            onChanged: (_) { if (onChanged != null) onChanged(); },
            style: const TextStyle(fontSize: 14, color: AppColors.titleDark),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: AppColors.iconGray, size: 20),
              hintText: hint,
              hintStyle: const TextStyle(color: AppColors.placeholder, fontSize: 14),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(errorText, style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
          ),
      ],
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    String? errorText,
    VoidCallback? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: errorText != null ? Colors.redAccent : AppColors.inputBorder,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            obscureText: obscure,
            onChanged: (_) { if (onChanged != null) onChanged(); },
            style: const TextStyle(fontSize: 14, color: AppColors.titleDark),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.lock_outline, color: AppColors.iconGray, size: 20),
              suffixIcon: GestureDetector(
                onTap: onToggle,
                child: Icon(
                  obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppColors.iconGray,
                  size: 20,
                ),
              ),
              hintText: hint,
              hintStyle: const TextStyle(color: AppColors.placeholder, fontSize: 14),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(errorText, style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
          ),
      ],
    );
  }

  Widget _buildGenderDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _genderError != null ? Colors.redAccent : AppColors.inputBorder,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedGender,
              hint: const Text('Select Option',
                  style: TextStyle(color: AppColors.placeholder, fontSize: 14)),
              isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down, color: AppColors.iconGray),
              style: const TextStyle(fontSize: 14, color: AppColors.titleDark),
              items: const [
                DropdownMenuItem(value: 'male', child: Text('Male')),
                DropdownMenuItem(value: 'female', child: Text('Female')),
              ],
              onChanged: (value) => setState(() {
                _selectedGender = value;
                _genderError = null;
              }),
            ),
          ),
        ),
        if (_genderError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(_genderError!, style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
          ),
      ],
    );
  }
}
