import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_colors.dart';
import 'location_picker_screen.dart';
import 'welcome_screen.dart';
import 'contact_us_screen.dart';

class OwnerAccountScreen extends StatefulWidget {
  final VoidCallback? onGoHome;
  const OwnerAccountScreen({super.key, this.onGoHome});

  @override
  State<OwnerAccountScreen> createState() => _OwnerAccountScreenState();
}

class _OwnerAccountScreenState extends State<OwnerAccountScreen> {
  bool _showSignOutDialog = false;
  bool _loading = true;
  bool _saving = false;

  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _truckNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  String _currentPhotoUrl = '';
  Uint8List? _newPhotoBytes;
  String?    _newPhotoName;

  // Original values to detect unsaved changes
  String _origName     = '';
  String _origPhone    = '';
  String _origTruckName = '';
  String _origAddress  = '';
  Set<String> _origSelectedTypes = {};

  bool get _hasUnsavedChanges =>
      _nameCtrl.text.trim()     != _origName     ||
      _phoneCtrl.text.trim()    != _origPhone     ||
      _truckNameCtrl.text.trim() != _origTruckName ||
      _addressCtrl.text.trim()  != _origAddress   ||
      _newPhotoBytes != null     ||
      !_setEquals(_selectedTypes, _origSelectedTypes);

  static bool _setEquals(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  LatLng? _pickedLocation;

  final List<String> _allTruckTypes = [
    'Tacos', 'Fries', 'Pizza', 'Tea', 'Burger', 'Coffee',
    'Shawarma', 'Sushi', 'Desserts', 'Smoothies', 'Sandwiches', 'Grills',
  ];
  final Set<String> _selectedTypes = {};

  @override
  void initState() {
    super.initState();
    _loadOwnerData();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _truckNameCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadOwnerData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('owners')
        .doc(uid)
        .get();

    final data = doc.data();
    if (data == null) return;

    if (mounted) {
      setState(() {
        _nameCtrl.text    = data['fullName'] ?? '';
        _emailCtrl.text   = data['email'] ?? '';
        _phoneCtrl.text   = data['phone'] ?? '';
        _truckNameCtrl.text = data['foodTruckName'] ?? '';
        _addressCtrl.text = data['operatingAddress'] ?? '';
        _currentPhotoUrl = data['photoUrl'] ?? '';
        final types = data['truckTypes'];
        if (types is List) {
          _selectedTypes.addAll(types.cast<String>());
        }
        // Store originals for change detection
        _origName      = _nameCtrl.text.trim();
        _origPhone     = _phoneCtrl.text.trim();
        _origTruckName = _truckNameCtrl.text.trim();
        _origAddress   = _addressCtrl.text.trim();
        _origSelectedTypes = Set<String>.from(_selectedTypes);
        final lat = (data['latitude'] as num?)?.toDouble();
        final lng = (data['longitude'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          _pickedLocation = LatLng(lat, lng);
        }
        _loading = false;
      });
    }
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (picked != null && mounted) {
      final bytes = await picked.readAsBytes();
      setState(() { _newPhotoBytes = bytes; _newPhotoName = picked.name; });
    }
  }

  Future<void> _saveChanges() async {
    if (!_hasUnsavedChanges) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('No changes to save.'),
          backgroundColor: AppColors.textGray,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _saving = true);

    try {
      await FirebaseFirestore.instance
          .collection('owners')
          .doc(uid)
          .update({
        'fullName':        _nameCtrl.text.trim(),
        'phone':           _phoneCtrl.text.trim(),
        'foodTruckName':   _truckNameCtrl.text.trim(),
        'operatingAddress': _addressCtrl.text.trim(),
        'photoUrl':        _newPhotoBytes != null
            ? await () async {
                final ref = FirebaseStorage.instance.ref()
                    .child('owner_photos/${DateTime.now().millisecondsSinceEpoch}_$_newPhotoName');
                await ref.putData(_newPhotoBytes!);
                final url = await ref.getDownloadURL();
                _currentPhotoUrl = url;
                return url;
              }()
            : _currentPhotoUrl,
        'truckTypes':      _selectedTypes.toList(),
        if (_pickedLocation != null) ...{
          'latitude':  _pickedLocation!.latitude,
          'longitude': _pickedLocation!.longitude,
        },
      });

      if (!mounted) return;
      // Update originals so back button no longer warns
      _origName      = _nameCtrl.text.trim();
      _origPhone     = _phoneCtrl.text.trim();
      _origTruckName = _truckNameCtrl.text.trim();
      _origAddress   = _addressCtrl.text.trim();
      _newPhotoBytes = null;
      _newPhotoName  = null;
      _origSelectedTypes = Set<String>.from(_selectedTypes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Changes saved!'),
          backgroundColor: AppColors.sageDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save. Please try again.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const Color _orange = Color(0xFFE87B3A);

  void _showChangePasswordDialog() {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl     = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew     = true;
    bool obscureConfirm = true;
    String? errorText;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Change Password',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.titleDark)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(controller: currentPassCtrl, hint: 'Current password',
                  obscure: obscureCurrent,
                  onToggle: () => setDialogState(() => obscureCurrent = !obscureCurrent)),
              const SizedBox(height: 12),
              _dialogField(controller: newPassCtrl, hint: 'New password',
                  obscure: obscureNew,
                  onToggle: () => setDialogState(() => obscureNew = !obscureNew)),
              const SizedBox(height: 12),
              _dialogField(controller: confirmPassCtrl, hint: 'Confirm new password',
                  obscure: obscureConfirm,
                  onToggle: () => setDialogState(() => obscureConfirm = !obscureConfirm)),
              if (errorText != null) ...[
                const SizedBox(height: 8),
                Text(errorText!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: AppColors.placeholder)),
            ),
            TextButton(
              onPressed: isSaving ? null : () async {
                final current = currentPassCtrl.text;
                final newPass = newPassCtrl.text;
                final confirm = confirmPassCtrl.text;
                if (current.isEmpty || newPass.isEmpty || confirm.isEmpty) {
                  setDialogState(() => errorText = 'Please fill all fields.');
                  return;
                }
                if (newPass.length < 6) {
                  setDialogState(() => errorText = 'New password must be at least 6 characters.');
                  return;
                }
                if (newPass != confirm) {
                  setDialogState(() => errorText = 'Passwords do not match.');
                  return;
                }
                setDialogState(() { errorText = null; isSaving = true; });
                try {
                  final user = FirebaseAuth.instance.currentUser!;
                  final cred = EmailAuthProvider.credential(
                      email: user.email!, password: current);
                  final messenger = ScaffoldMessenger.of(context);
                  await user.reauthenticateWithCredential(cred);
                  await user.updatePassword(newPass);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  messenger.showSnackBar(SnackBar(
                    content: const Text('Password updated successfully!'),
                    backgroundColor: AppColors.sageDark,
                    behavior: SnackBarBehavior.floating,
                  ));
                } on FirebaseAuthException catch (e) {
                  final msg = e.code == 'wrong-password' || e.code == 'invalid-credential'
                      ? 'Current password is incorrect.'
                      : 'Failed to update password. Try again.';
                  setDialogState(() { errorText = msg; isSaving = false; });
                }
              },
              child: Text('Update',
                  style: TextStyle(color: _orange, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.inputBorder, width: 1.2),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        style: TextStyle(fontSize: 14, color: AppColors.titleDark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppColors.placeholder, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          suffixIcon: GestureDetector(
            onTap: onToggle,
            child: Icon(
              obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: AppColors.iconGray, size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Password', style: TextStyle(fontSize: 13, color: AppColors.textGray)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.inputBorder, width: 1.2),
                ),
                child: TextField(
                  readOnly: true,
                  obscureText: true,
                  controller: TextEditingController(text: '••••••••'),
                  style: TextStyle(fontSize: 14, color: AppColors.titleDark),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _showChangePasswordDialog,
              child: const Icon(Icons.edit_outlined, color: Color(0xFFE87B3A), size: 20),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _handleBack() async {
    if (!_hasUnsavedChanges) {
      widget.onGoHome?.call();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Unsaved Changes',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.titleDark)),
        content: const Text(
            'You have unsaved changes. Are you sure you want to discard them?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: AppColors.sageDark)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if ((discard ?? false) && context.mounted) {
      setState(() {
        _nameCtrl.text      = _origName;
        _phoneCtrl.text     = _origPhone;
        _truckNameCtrl.text = _origTruckName;
        _addressCtrl.text   = _origAddress;
        _newPhotoBytes = null;
        _newPhotoName  = null;
        _selectedTypes
          ..clear()
          ..addAll(_origSelectedTypes);
      });
      widget.onGoHome?.call();
    }
  }

  Future<void> _logOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  Future<void> _deleteAccount() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        // Delete menu subcollection first (Firestore doesn't auto-delete subcollections)
        final menuSnap = await FirebaseFirestore.instance
            .collection('owners')
            .doc(uid)
            .collection('menu')
            .get();
        for (final doc in menuSnap.docs) {
          await doc.reference.delete();
        }
        await FirebaseFirestore.instance.collection('owners').doc(uid).delete();
        await FirebaseAuth.instance.currentUser?.delete();
      }
    } catch (_) {}

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        _handleBack();
      },
      child: Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: const Text(
              'My Account',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.titleDark,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ContactUsScreen()),
                  ),
                  child: const Icon(Icons.headset_outlined,
                      color: AppColors.sageDark, size: 26),
                ),
              ),
            ],
          ),
          body: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.sageDark))
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Column(
                    children: [
                      // ── Profile Photo ─────────────────────────────
                      const SizedBox(height: 8),
                      Center(
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: _newPhotoBytes != null
                                  ? Image.memory(_newPhotoBytes!, width: 110, height: 110, fit: BoxFit.cover)
                                  : _currentPhotoUrl.isNotEmpty
                                      ? Image.network(_currentPhotoUrl, width: 110, height: 110, fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => _placeholderAvatar())
                                      : _placeholderAvatar(),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Owner',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.titleDark),
                            ),
                            const SizedBox(height: 2),
                            Text(_emailCtrl.text, style: const TextStyle(fontSize: 13, color: AppColors.textGray)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Personal Info ─────────────────────────────
                      _buildCard(
                        title: 'Personal Information',
                        children: [
                          _buildField('Name', _nameCtrl),
                          const SizedBox(height: 14),
                          _buildField('Email', _emailCtrl, readOnly: true),
                          const SizedBox(height: 14),
                          _buildField('Phone Number', _phoneCtrl),
                          const SizedBox(height: 14),
                          const Text('Food Truck Logo',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textGray)),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: _pickPhoto,
                            child: Container(
                              width: double.infinity,
                              height: _newPhotoBytes != null ? 160 : 56,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _newPhotoBytes != null
                                      ? AppColors.sageDark.withValues(alpha: 0.4)
                                      : Colors.transparent,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: _newPhotoBytes != null
                                  ? Stack(fit: StackFit.expand, children: [
                                      Image.memory(_newPhotoBytes!, fit: BoxFit.cover),
                                      Positioned(top: 8, right: 8,
                                        child: GestureDetector(
                                          onTap: () => setState(() { _newPhotoBytes = null; _newPhotoName = null; }),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
                                            child: const Icon(Icons.close, size: 16, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                      Positioned(bottom: 8, right: 8,
                                        child: GestureDetector(
                                          onTap: _pickPhoto,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(20)),
                                            child: const Text('Change', style: TextStyle(color: Colors.white, fontSize: 12)),
                                          ),
                                        ),
                                      ),
                                    ])
                                  : _currentPhotoUrl.isNotEmpty
                                      ? Stack(fit: StackFit.expand, children: [
                                          Image.network(_currentPhotoUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                                          Positioned(bottom: 8, right: 8,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(20)),
                                              child: const Text('Change', style: TextStyle(color: Colors.white, fontSize: 12)),
                                            ),
                                          ),
                                        ])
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
                        ],
                      ),
                      const SizedBox(height: 14),

                      // ── Business Info ─────────────────────────────
                      _buildCard(
                        title: 'Business Information',
                        children: [
                          _buildField('Truck Name', _truckNameCtrl),
                          const SizedBox(height: 14),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Truck Type',
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.textGray),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _allTruckTypes.map((type) {
                              final selected = _selectedTypes.contains(type);
                              return GestureDetector(
                                onTap: () => setState(() {
                                  if (selected) {
                                    _selectedTypes.remove(type);
                                  } else {
                                    _selectedTypes.add(type);
                                  }
                                }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.sageDark
                                        : AppColors.background,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.sageDark
                                          : AppColors.inputBorder,
                                    ),
                                  ),
                                  child: Text(
                                    type,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: selected
                                          ? AppColors.white
                                          : AppColors.titleDark,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          _buildField('Operating Address', _addressCtrl),
                          const SizedBox(height: 10),
                          _buildLocationPickerButton(),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // ── Login & Security ──────────────────────────
                      _buildCard(
                        title: 'Login & Security',
                        children: [
                          _buildPasswordField(),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // ── Save Changes ──────────────────────────────
                      _ActionBtn(
                        label: _saving ? 'Saving…' : 'Save Changes',
                        color: const Color(0xFFE87B3A),
                        onTap: _saving ? null : _saveChanges,
                      ),
                      const SizedBox(height: 10),

                      // ── Log Out ───────────────────────────────────
                      _ActionBtn(
                        label: 'Log Out',
                        color: const Color(0xFF7B3B3B),
                        onTap: _logOut,
                      ),
                      const SizedBox(height: 10),

                      // ── Sign Out ──────────────────────────────────
                      _ActionBtn(
                        label: 'Sign Out',
                        color: const Color(0xFFD93B3B),
                        onTap: () => setState(() => _showSignOutDialog = true),
                      ),
                    ],
                  ),
                ),
        ),

        // ── Delete Account confirmation overlay ───────────────────────
        if (_showSignOutDialog)
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _showSignOutDialog = false),
              child: Container(color: Colors.black.withValues(alpha: 0.30)),
            ),
          ),
        if (_showSignOutDialog)
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.of(context).size.height * 0.22,
            child: _DeleteAccountCard(
              onCancel: () => setState(() => _showSignOutDialog = false),
              onConfirm: _deleteAccount,
            ),
          ),
      ],
      ),
    );
  }

  Widget _placeholderAvatar() {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        color: AppColors.inputBorder,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Icon(Icons.person_outline,
          size: 52, color: AppColors.iconGray),
    );
  }

  Widget _buildCard({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLocationPickerButton() {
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
            _addressCtrl.text = result.address;
          });
        }
      },
      child: Container(
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: hasLocation
              ? AppColors.sageDark.withValues(alpha: 0.08)
              : AppColors.white,
          borderRadius: BorderRadius.circular(10),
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
                    ? 'Location set on map  •  Tap to change'
                    : 'Pin your location on the map',
                style: TextStyle(
                  fontSize: 13,
                  color: hasLocation
                      ? AppColors.sageDark
                      : AppColors.textGray,
                  fontWeight: hasLocation
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ),
            Icon(Icons.chevron_right,
                color: AppColors.iconGray, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController ctrl,
      {bool readOnly = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13, color: AppColors.textGray)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: readOnly
                      ? AppColors.background
                      : AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: AppColors.inputBorder, width: 1.2),
                ),
                child: TextField(
                  controller: ctrl,
                  readOnly: readOnly,
                  style: TextStyle(
                      fontSize: 14,
                      color: readOnly
                          ? AppColors.textGray
                          : AppColors.titleDark),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                  ),
                ),
              ),
            ),
            if (!readOnly) ...[
              const SizedBox(width: 10),
              const Icon(Icons.edit_outlined,
                  color: AppColors.sageDark, size: 20),
            ],
          ],
        ),
      ],
    );
  }
}

// ── Action button ──────────────────────────────────────────────────────────────

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionBtn(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: onTap == null ? color.withValues(alpha: 0.5) : color,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Delete Account card ───────────────────────────────────────────────────────

class _DeleteAccountCard extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _DeleteAccountCard(
      {required this.onCancel, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 0,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Sign Out',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFFD93B3B),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Warning! Signing out means permanently terminating and deleting your account.',
              style: TextStyle(
                  fontSize: 14, color: AppColors.titleDark, height: 1.4),
            ),
            const SizedBox(height: 8),
            const Text(
              'This action cannot be undone.',
              style: TextStyle(fontSize: 13, color: AppColors.textGray),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: onCancel,
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textGray),
                  ),
                ),
                const SizedBox(width: 20),
                GestureDetector(
                  onTap: onConfirm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD93B3B),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Sign Out',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
