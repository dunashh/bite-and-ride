import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_colors.dart';
import 'contact_us_screen.dart';
import 'customer_reviews_screen.dart';
import 'location_picker_screen.dart';
import 'welcome_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _showSignOutDialog = false;
  bool _isLoading = true;
  bool _isSaving  = false;

  List<Map<String, dynamic>> _myReviews = [];

  final _nameController    = TextEditingController();
  final _emailController   = TextEditingController();
  final _phoneController   = TextEditingController();
  final _addressController = TextEditingController();
  LatLng? _pickedLocation;

  // Original values to detect unsaved changes
  String _origName    = '';
  String _origPhone   = '';
  String _origAddress = '';

  bool get _hasUnsavedChanges =>
      _nameController.text.trim()    != _origName    ||
      _phoneController.text.trim()   != _origPhone   ||
      _addressController.text.trim() != _origAddress;

  static const Color _orange = Color(0xFFE87B3A);

  @override
  void initState() {
    super.initState();
    _loadCustomerData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomerData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Load profile + reviews in parallel
      final results = await Future.wait([
        FirebaseFirestore.instance.collection('customers').doc(user.uid).get(),
        FirebaseFirestore.instance
            .collection('reviews')
            .where('customerId', isEqualTo: user.uid)
            .get(),
      ]);

      if (!mounted) return;

      final doc = results[0] as DocumentSnapshot;
      final reviewsSnap = results[1] as QuerySnapshot;

      final data = (doc as DocumentSnapshot<Map<String, dynamic>>).data() ?? {};
      _nameController.text    = data['name']    ?? '';
      _emailController.text   = data['email']   ?? user.email ?? '';
      _phoneController.text   = data['phone']   ?? '';
      _addressController.text = data['address'] ?? '';

      _origName    = _nameController.text.trim();
      _origPhone   = _phoneController.text.trim();
      _origAddress = _addressController.text.trim();
      final lat = (data['latitude'] as num?)?.toDouble();
      final lng = (data['longitude'] as num?)?.toDouble();
      if (lat != null && lng != null) _pickedLocation = LatLng(lat, lng);

      // For each review, fetch the truck name
      final reviews = <Map<String, dynamic>>[];
      for (final rev in reviewsSnap.docs) {
        final revData = rev.data() as Map<String, dynamic>;
        final ownerId = revData['ownerId'] as String? ?? '';
        String truckName = 'Food Truck';
        String truckPhotoUrl = '';
        if (ownerId.isNotEmpty) {
          final ownerDoc = await FirebaseFirestore.instance
              .collection('owners')
              .doc(ownerId)
              .get();
          truckName = ownerDoc.data()?['foodTruckName'] as String? ?? 'Food Truck';
          truckPhotoUrl = ownerDoc.data()?['photoUrl'] as String? ?? '';
        }
        reviews.add({
          ...revData,
          'docId': rev.id,
          'truckName': truckName,
          'truckPhotoUrl': truckPhotoUrl,
        });
      }

      // Sort newest first
      reviews.sort((a, b) {
        final aTs = a['createdAt'];
        final bTs = b['createdAt'];
        if (aTs == null || bTs == null) return 0;
        return (bTs as Timestamp).compareTo(aTs as Timestamp);
      });

      if (mounted) setState(() => _myReviews = reviews);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveChanges() async {
    if (!_hasUnsavedChanges) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('No changes to save.'),
          backgroundColor: AppColors.textGray,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);

    try {
      await FirebaseFirestore.instance
          .collection('customers')
          .doc(user.uid)
          .update({
        'name':    _nameController.text.trim(),
        'phone':   _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        if (_pickedLocation != null) ...{
          'latitude':  _pickedLocation!.latitude,
          'longitude': _pickedLocation!.longitude,
        },
      });

      if (!mounted) return;
      // Update originals so back button no longer warns
      _origName    = _nameController.text.trim();
      _origPhone   = _phoneController.text.trim();
      _origAddress = _addressController.text.trim();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Changes saved!'),
          backgroundColor: AppColors.sageDark,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Change Password',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.titleDark),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(
                controller: currentPassCtrl,
                hint: 'Current password',
                obscure: obscureCurrent,
                onToggle: () =>
                    setDialogState(() => obscureCurrent = !obscureCurrent),
              ),
              const SizedBox(height: 12),
              _dialogField(
                controller: newPassCtrl,
                hint: 'New password',
                obscure: obscureNew,
                onToggle: () =>
                    setDialogState(() => obscureNew = !obscureNew),
              ),
              const SizedBox(height: 12),
              _dialogField(
                controller: confirmPassCtrl,
                hint: 'Confirm new password',
                obscure: obscureConfirm,
                onToggle: () =>
                    setDialogState(() => obscureConfirm = !obscureConfirm),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 8),
                Text(errorText!,
                    style: const TextStyle(
                        color: Colors.redAccent, fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel',
                  style: TextStyle(color: AppColors.placeholder)),
            ),
            TextButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final current = currentPassCtrl.text;
                      final newPass = newPassCtrl.text;
                      final confirm = confirmPassCtrl.text;

                      if (current.isEmpty ||
                          newPass.isEmpty ||
                          confirm.isEmpty) {
                        setDialogState(
                            () => errorText = 'Please fill all fields.');
                        return;
                      }
                      if (newPass.length < 6) {
                        setDialogState(() => errorText =
                            'New password must be at least 6 characters.');
                        return;
                      }
                      if (newPass != confirm) {
                        setDialogState(
                            () => errorText = 'Passwords do not match.');
                        return;
                      }

                      setDialogState(() {
                        errorText = null;
                        isSaving  = true;
                      });

                      try {
                        final user = FirebaseAuth.instance.currentUser!;
                        final cred = EmailAuthProvider.credential(
                          email: user.email!,
                          password: current,
                        );
                        final messenger = ScaffoldMessenger.of(context);
                        await user.reauthenticateWithCredential(cred);
                        await user.updatePassword(newPass);

                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          SnackBar(
                            content: const Text('Password updated successfully!'),
                            backgroundColor: AppColors.sageDark,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      } on FirebaseAuthException catch (e) {
                        final msg = e.code == 'wrong-password' ||
                                e.code == 'invalid-credential'
                            ? 'Current password is incorrect.'
                            : 'Failed to update password. Try again.';
                        setDialogState(() {
                          errorText = msg;
                          isSaving  = false;
                        });
                      }
                    },
              child: Text(
                'Update',
                style: TextStyle(
                    color: _orange, fontWeight: FontWeight.w700),
              ),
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
          hintStyle:
              TextStyle(color: AppColors.placeholder, fontSize: 14),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          suffixIcon: GestureDetector(
            onTap: onToggle,
            child: Icon(
              obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: AppColors.iconGray,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleBack() async {
    if (!_hasUnsavedChanges) {
      Navigator.pop(context);
      return;
    }
    final navigator = Navigator.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Unsaved Changes',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.titleDark)),
        content: const Text(
            'You have unsaved changes. Are you sure you want to discard them?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: TextStyle(color: AppColors.sageDark)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (discard ?? false) {
      navigator.pop();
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
      final user = FirebaseAuth.instance.currentUser!;
      // Delete Firestore document first
      await FirebaseFirestore.instance
          .collection('customers')
          .doc(user.uid)
          .delete();
      // Delete Firebase Auth account
      await user.delete();

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (_) => false,
      );
    } on FirebaseAuthException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please log out and log back in before deleting your account.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: AppColors.titleDark),
              onPressed: _handleBack,
            ),
            title: Text(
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
                    MaterialPageRoute(
                        builder: (_) => const ContactUsScreen()),
                  ),
                  child: Icon(Icons.headset_outlined,
                      color: _orange, size: 26),
                ),
              ),
            ],
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Column(
                    children: [
                      // ── Personal Information ──────────────────────
                      _buildCard(
                        title: 'Personal Information',
                        children: [
                          _buildField(
                              label: 'Name',
                              controller: _nameController),
                          const SizedBox(height: 14),
                          _buildField(
                            label: 'Email',
                            controller: _emailController,
                            readOnly: true,
                          ),
                          const SizedBox(height: 14),
                          _buildField(
                              label: 'Phone Number',
                              controller: _phoneController,
                              keyboardType: TextInputType.phone),
                          const SizedBox(height: 14),
                          _buildField(
                              label: 'Address',
                              controller: _addressController,
                              hint: 'Add your address'),
                          const SizedBox(height: 10),
                          _buildMapPickerButton(),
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
                      const SizedBox(height: 14),

                      // ── My Reviews ────────────────────────────────
                      _buildMyReviewsCard(),
                      const SizedBox(height: 14),

                      // ── Save Changes ──────────────────────────────
                      _ActionButton(
                        label: _isSaving ? 'Saving...' : 'Save Changes',
                        color: _orange,
                        onTap: _isSaving ? null : _saveChanges,
                      ),
                      const SizedBox(height: 10),

                      // ── Log Out ───────────────────────────────────
                      _ActionButton(
                        label: 'Log Out',
                        color: const Color(0xFF7B3B3B),
                        onTap: _logOut,
                      ),
                      const SizedBox(height: 10),

                      // ── Sign Out (delete account) ─────────────────
                      _ActionButton(
                        label: 'Sign Out',
                        color: const Color(0xFFD93B3B),
                        onTap: () =>
                            setState(() => _showSignOutDialog = true),
                      ),
                    ],
                  ),
                ),
        ),

        // ── Sign Out confirmation overlay ─────────────────────────────
        if (_showSignOutDialog)
          Positioned.fill(
            child: GestureDetector(
              onTap: () =>
                  setState(() => _showSignOutDialog = false),
              child: Container(
                color: Colors.black.withValues(alpha: 0.30),
              ),
            ),
          ),
        if (_showSignOutDialog)
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.of(context).size.height * 0.22,
            child: _SignOutCard(
              onCancel: () =>
                  setState(() => _showSignOutDialog = false),
              onConfirm: _deleteAccount,
            ),
          ),
      ],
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                    ? 'Location set — tap to change'
                    : 'Pin your location on the map',
                style: TextStyle(
                  fontSize: 13,
                  color: hasLocation ? AppColors.sageDark : AppColors.textGray,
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

  Widget _buildMyReviewsCard() {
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
          Row(
            children: [
              const Text(
                'My Reviews',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleDark,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.sageDark.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_myReviews.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.sageDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_myReviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'You haven\'t written any reviews yet.\nTap on a truck\'s rating to leave one!',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textGray,
                  height: 1.5,
                ),
              ),
            )
          else
            ...(_myReviews.map((rev) {
              final truckName = rev['truckName'] as String;
              final truckPhotoUrl = rev['truckPhotoUrl'] as String;
              final ownerId = rev['ownerId'] as String? ?? '';
              final rating = (rev['rating'] as num?)?.toInt() ?? 0;
              final comment = rev['comment'] as String? ?? '';
              final ts = rev['createdAt'];
              String dateStr = '';
              if (ts is Timestamp) {
                final d = ts.toDate();
                dateStr = '${d.day}/${d.month}/${d.year}';
              }

              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomerReviewsScreen(
                      ownerId: ownerId,
                      truckName: truckName,
                      truckPhotoUrl: truckPhotoUrl,
                    ),
                  ),
                ).then((_) => _loadCustomerData()),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.sageDark.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipOval(
                            child: SizedBox(
                              width: 36,
                              height: 36,
                              child: truckPhotoUrl.isNotEmpty
                                  ? Image.network(truckPhotoUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _TruckAvatar())
                                  : _TruckAvatar(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              truckName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.titleDark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            dateStr,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: List.generate(5, (i) => Icon(
                          i < rating ? Icons.star : Icons.star_outline,
                          size: 14,
                          color: const Color(0xFFF5C518),
                        )),
                      ),
                      if (comment.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          comment,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            })),
        ],
      ),
    );
  }

  Widget _buildCard(
      {required String title, required List<Widget> children}) {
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
            style: TextStyle(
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

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    bool readOnly = false,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style:
                TextStyle(fontSize: 13, color: AppColors.textGray)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: readOnly
                      ? const Color(0xFFF5F5F5)
                      : AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.inputBorder, width: 1.2),
                ),
                child: TextField(
                  controller: controller,
                  readOnly: readOnly,
                  keyboardType: keyboardType,
                  style: TextStyle(
                      fontSize: 14, color: AppColors.titleDark),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: TextStyle(
                        color: AppColors.placeholder, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            readOnly
                ? const SizedBox(width: 20)
                : const Icon(Icons.edit_outlined,
                    color: Color(0xFFE87B3A), size: 20),
          ],
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Password',
            style:
                TextStyle(fontSize: 13, color: AppColors.textGray)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.inputBorder, width: 1.2),
                ),
                child: TextField(
                  readOnly: true,
                  obscureText: true,
                  controller:
                      TextEditingController(text: '••••••••'),
                  style: TextStyle(
                      fontSize: 14, color: AppColors.titleDark),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _showChangePasswordDialog,
              child: const Icon(Icons.edit_outlined,
                  color: Color(0xFFE87B3A), size: 20),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Truck avatar placeholder ──────────────────────────────────────────────────

class _TruckAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.sageDark.withValues(alpha: 0.15),
      child: const Icon(Icons.storefront_outlined,
          color: AppColors.sageDark, size: 20),
    );
  }
}

// ── Action button ──────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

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

// ── Sign Out confirmation card ─────────────────────────────────────────────────

class _SignOutCard extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _SignOutCard({required this.onCancel, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 0,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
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
            Text(
              'Warning! Signing out means permanently terminating and deleting your account.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.titleDark,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This process can not be undone after clicking "Sign Out"',
              style:
                  TextStyle(fontSize: 13, color: AppColors.textGray),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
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
            ),
          ],
        ),
      ),
    );
  }
}
