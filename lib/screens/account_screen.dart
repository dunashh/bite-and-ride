import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'contact_us_screen.dart';
import 'customer_login_screen.dart';
import 'welcome_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _showSignOutDialog = false;

  final _nameController =
      TextEditingController(text: 'Noor Alotaibi');
  final _emailController =
      TextEditingController(text: 'Noor.A@gmail.com');
  final _phoneController =
      TextEditingController(text: '+966 55 123 4567');
  final _addressController =
      TextEditingController(text: '15 King Fahd Rd, Riyadh');
  final _passwordController =
      TextEditingController(text: '*******');

  static const Color _orange = Color(0xFFE87B3A);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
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
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: AppColors.titleDark),
              onPressed: () => Navigator.pop(context),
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
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              children: [
                // ── Personal Information ──────────────────────────────
                _buildCard(
                  title: 'Personal Information',
                  children: [
                    _buildField(
                        label: 'Name', controller: _nameController),
                    const SizedBox(height: 14),
                    _buildField(
                        label: 'Email', controller: _emailController),
                    const SizedBox(height: 14),
                    _buildField(
                        label: 'Phone Number',
                        controller: _phoneController),
                    const SizedBox(height: 14),
                    _buildField(
                        label: 'Address',
                        controller: _addressController),
                  ],
                ),
                const SizedBox(height: 14),

                // ── Login & Security ──────────────────────────────────
                _buildCard(
                  title: 'Login & Security',
                  children: [
                    _buildField(
                      label: 'Password',
                      controller: _passwordController,
                      obscure: true,
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // ── Save Changes ──────────────────────────────────────
                _ActionButton(
                  label: 'Save Changes',
                  color: _orange,
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Changes saved!'),
                      backgroundColor: AppColors.sageDark,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // ── Log Out ───────────────────────────────────────────
                _ActionButton(
                  label: 'Log Out',
                  color: const Color(0xFF7B3B3B),
                  onTap: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CustomerLoginScreen()),
                    (_) => false,
                  ),
                ),
                const SizedBox(height: 10),

                // ── Sign Out ──────────────────────────────────────────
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
              onConfirm: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
              (_) => false,
            ),
            ),
          ),
      ],
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────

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
    bool obscure = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: AppColors.textGray),
        ),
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
                  controller: controller,
                  obscureText: obscure,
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
            const Icon(Icons.edit_outlined,
                color: Color(0xFFE87B3A), size: 20),
          ],
        ),
      ],
    );
  }
}

// ── Action button ──────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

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
          color: color,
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
              style: TextStyle(fontSize: 13, color: AppColors.textGray),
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
