import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'welcome_screen.dart';
import 'contact_us_screen.dart';

class OwnerAccountScreen extends StatefulWidget {
  const OwnerAccountScreen({super.key});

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
  final _photoUrlCtrl = TextEditingController();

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
    _photoUrlCtrl.dispose();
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
        _photoUrlCtrl.text = data['photoUrl'] ?? '';
        final types = data['truckTypes'];
        if (types is List) {
          _selectedTypes.addAll(types.cast<String>());
        }
        _loading = false;
      });
    }
  }

  Future<void> _saveChanges() async {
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
        'photoUrl':        _photoUrlCtrl.text.trim(),
        'truckTypes':      _selectedTypes.toList(),
      });

      if (!mounted) return;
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
        const SnackBar(content: Text('Failed to save. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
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
    return Stack(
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
                              child: _photoUrlCtrl.text.trim().isNotEmpty
                                  ? Image.network(
                                      _photoUrlCtrl.text.trim(),
                                      width: 110,
                                      height: 110,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stack) =>
                                          _placeholderAvatar(),
                                    )
                                  : _placeholderAvatar(),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _nameCtrl.text.isNotEmpty
                                  ? _nameCtrl.text
                                  : 'Owner',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.titleDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _emailCtrl.text,
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.textGray),
                            ),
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
                          _buildField('Profile Photo URL', _photoUrlCtrl),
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
                        ],
                      ),
                      const SizedBox(height: 28),

                      // ── Save Changes ──────────────────────────────
                      _ActionBtn(
                        label: _saving ? 'Saving…' : 'Save Changes',
                        color: AppColors.sageDark,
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

                      // ── Delete Account ────────────────────────────
                      _ActionBtn(
                        label: 'Delete Account',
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
              'Delete Account',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFFD93B3B),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Warning! This will permanently delete your account and all your data.',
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
                      'Delete',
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
