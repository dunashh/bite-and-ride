import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_colors.dart';
import '../widgets/section_header.dart';
import 'location_picker_screen.dart';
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
  Uint8List? _pickedPhotoBytes;
  String?    _pickedPhotoName;

  bool _obscurePassword        = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading              = false;

  String? _nameError;
  String? _emailError;
  String? _phoneError;
  String? _passwordError;
  String? _confirmError;
  String? _truckNameError;
  String? _truckNumberError;
  String? _addressError;
  String? _logoError;

  final Set<String> _selectedTruckTypes = {};
  LatLng? _pickedLocation;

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
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (picked != null && mounted) {
      final bytes = await picked.readAsBytes();
      setState(() { _pickedPhotoBytes = bytes; _pickedPhotoName = picked.name; });
    }
  }

  Future<String> _uploadPhoto() async {
    final ref = FirebaseStorage.instance
        .ref()
        .child('owner_photos/${DateTime.now().millisecondsSinceEpoch}_$_pickedPhotoName');
    await ref.putData(_pickedPhotoBytes!);
    return await ref.getDownloadURL();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool _validate() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    setState(() {
      _nameError = _fullNameController.text.trim().isEmpty ? 'Please enter your full name.' : null;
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
      _truckNameError = _foodTruckNameController.text.trim().isEmpty
          ? 'Please enter your food truck name.'
          : null;
      _truckNumberError = null;
      _addressError = _operatingAddressController.text.trim().isEmpty
          ? 'Please enter your operating address.'
          : null;
      _logoError = _pickedPhotoBytes == null ? 'Please upload a food truck logo.' : null;
    });
    return _nameError == null && _emailError == null && _phoneError == null &&
        _passwordError == null && _confirmError == null &&
        _truckNameError == null && _addressError == null &&
        _logoError == null;
  }

  Future<void> _submit() async {
    if (!_validate()) return;

    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;
    final foodTruckName = _foodTruckNameController.text.trim();

    setState(() => _isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await FirebaseFirestore.instance
          .collection('owners')
          .doc(credential.user!.uid)
          .set({
        'fullName':         fullName,
        'email':            email,
        'phone':            phone,
        'foodTruckName':    foodTruckName,
        'foodTruckNumber':  _foodTruckNumberController.text.trim(),
        'truckTypes':       _selectedTruckTypes.toList(),
        'operatingAddress': _operatingAddressController.text.trim(),
        'photoUrl':         _pickedPhotoBytes != null ? await _uploadPhoto() : '',
        'role':             'owner',
        'createdAt':        FieldValue.serverTimestamp(),
        if (_pickedLocation != null) ...{
          'latitude':  _pickedLocation!.latitude,
          'longitude': _pickedLocation!.longitude,
        },
      });

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const OwnerMainScreen()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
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
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Personal Information ───────────────────────────
              const SectionHeader('Personal Information'),
              const SizedBox(height: 12),

              _buildLabel('Full Name'),
              _buildInputField(
                controller: _fullNameController,
                icon: Icons.person_outline,
                hint: 'e.g. John Smith',
                errorText: _nameError,
                onClearError: () => setState(() => _nameError = null),
              ),
              const SizedBox(height: 14),

              _buildLabel('Email Address'),
              _buildInputField(
                controller: _emailController,
                icon: Icons.email_outlined,
                hint: 'e.g. owner@company.com',
                keyboardType: TextInputType.emailAddress,
                errorText: _emailError,
                onClearError: () => setState(() => _emailError = null),
              ),
              const SizedBox(height: 14),

              _buildLabel('Phone Number'),
              _buildInputField(
                controller: _phoneController,
                icon: Icons.phone_outlined,
                hint: '05XXXXXXXX or 966XXXXXXXXX',
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                errorText: _phoneError,
                onClearError: () => setState(() => _phoneError = null),
              ),
              const SizedBox(height: 14),

              _buildLabel('Food Truck Logo'),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickPhoto,
                child: Container(
                  width: double.infinity,
                  height: _pickedPhotoBytes != null ? 180 : 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _pickedPhotoBytes != null
                          ? AppColors.sageDark.withValues(alpha: 0.4)
                          : Colors.transparent,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _pickedPhotoBytes != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(_pickedPhotoBytes!, fit: BoxFit.cover),
                            Positioned(
                              top: 8, right: 8,
                              child: GestureDetector(
                                onTap: () => setState(() { _pickedPhotoBytes = null; _pickedPhotoName = null; }),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8, right: 8,
                              child: GestureDetector(
                                onTap: _pickPhoto,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text('Change', style: TextStyle(color: Colors.white, fontSize: 12)),
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined, size: 20, color: AppColors.sageDark),
                            SizedBox(width: 8),
                            Text('Upload logo', style: TextStyle(color: AppColors.placeholder, fontSize: 14)),
                          ],
                        ),
                ),
              ),
              if (_logoError != null) ...[
                const SizedBox(height: 4),
                Text(_logoError!, style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
              ],
              const SizedBox(height: 14),

              _buildLabel('Password'),
              _buildPasswordField(
                controller: _passwordController,
                hint: '••••••••',
                obscure: _obscurePassword,
                onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                errorText: _passwordError,
                onClearError: () => setState(() => _passwordError = null),
              ),
              const SizedBox(height: 14),

              _buildLabel('Confirm Password'),
              _buildPasswordField(
                controller: _confirmPasswordController,
                hint: '••••••••',
                obscure: _obscureConfirmPassword,
                onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                errorText: _confirmError,
                onClearError: () => setState(() => _confirmError = null),
              ),

              const SizedBox(height: 24),

              // ── Business Information ───────────────────────────
              const SectionHeader('Business Information', showAccent: true),
              const SizedBox(height: 12),

              _buildLabel('Food Truck Name'),
              _buildInputField(
                controller: _foodTruckNameController,
                icon: Icons.storefront_outlined,
                hint: 'Enter your food truck name',
                errorText: _truckNameError,
                onClearError: () => setState(() => _truckNameError = null),
              ),
              const SizedBox(height: 14),

              _buildLabel('Food Truck Number (optional)'),
              _buildInputField(
                controller: _foodTruckNumberController,
                icon: Icons.confirmation_number_outlined,
                hint: 'e.g. MFT-00001',
                errorText: _truckNumberError,
                onClearError: () => setState(() => _truckNumberError = null),
              ),
              const SizedBox(height: 12),

              _buildLabel('Truck Type'),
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

              _buildLabel('Operating Address'),
              _buildInputField(
                controller: _operatingAddressController,
                icon: Icons.location_on_outlined,
                hint: 'e.g. King Fahd Road, Riyadh',
                errorText: _addressError,
                onClearError: () => setState(() => _addressError = null),
              ),
              const SizedBox(height: 10),
              _buildMapPickerButton(),
              const SizedBox(height: 28),

              // ── Submit ─────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.buttonYellow, AppColors.buttonYellowEnd],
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
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: AppColors.titleDark,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: AppColors.titleDark)
                        : const Text(
                            'Sign Up',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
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
            _operatingAddressController.text = result.address;
            _addressError = null;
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
                    ? 'Location set — tap to change'
                    : 'Pin your location on the map',
                style: TextStyle(
                  fontSize: 14,
                  color: hasLocation ? AppColors.sageDark : AppColors.placeholder,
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
        style: const TextStyle(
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
    ValueChanged<String>? onChanged,
    List<TextInputFormatter>? inputFormatters,
    String? errorText,
    VoidCallback? onClearError,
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
            onChanged: (v) {
              if (onClearError != null) onClearError();
              if (onChanged != null) onChanged(v);
            },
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
    ValueChanged<String>? onChanged,
    String? errorText,
    VoidCallback? onClearError,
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
            onChanged: (v) {
              if (onClearError != null) onClearError();
              if (onChanged != null) onChanged(v);
            },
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
}
