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

  // Personal info
  final _nameCtrl =
      TextEditingController(text: 'Reema Saleh');
  final _emailCtrl =
      TextEditingController(text: 'reema.saleh@gmail.com');
  final _phoneCtrl =
      TextEditingController(text: '+966 55 987 6543');
  final _passwordCtrl = TextEditingController(text: '*******');

  // Business info
  final _truckNameCtrl =
      TextEditingController(text: 'Reema\'s Kitchen');
  final _addressCtrl =
      TextEditingController(text: '15 King Fahd Rd, Riyadh');

  final List<String> _allTruckTypes = [
    'Tacos',
    'Pizza',
    'BBQ',
    'Seafood',
    'Desserts',
    'Sandwiches',
    'Asian',
    'Burgers',
  ];
  final Set<String> _selectedTypes = {'Tacos', 'BBQ'};

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _truckNameCtrl.dispose();
    _addressCtrl.dispose();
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
                    MaterialPageRoute(
                        builder: (_) => const ContactUsScreen()),
                  ),
                  child: const Icon(Icons.headset_outlined,
                      color: AppColors.sageDark, size: 26),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              children: [
                // ── Personal Info ───────────────────────────────────
                _buildCard(
                  title: 'Personal Information',
                  children: [
                    _buildField('Name', _nameCtrl),
                    const SizedBox(height: 14),
                    _buildField('Email', _emailCtrl),
                    const SizedBox(height: 14),
                    _buildField('Phone Number', _phoneCtrl),
                  ],
                ),
                const SizedBox(height: 14),

                // ── Business Info ───────────────────────────────────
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
                const SizedBox(height: 14),

                // ── Login & Security ────────────────────────────────
                _buildCard(
                  title: 'Login & Security',
                  children: [
                    _buildField('Password', _passwordCtrl,
                        obscure: true),
                  ],
                ),
                const SizedBox(height: 28),

                // ── Save Changes ────────────────────────────────────
                _ActionBtn(
                  label: 'Save Changes',
                  color: AppColors.sageDark,
                  onTap: () =>
                      ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Changes saved!'),
                      backgroundColor: AppColors.sageDark,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // ── Log Out ─────────────────────────────────────────
                _ActionBtn(
                  label: 'Log Out',
                  color: const Color(0xFF7B3B3B),
                  onTap: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const WelcomeScreen()),
                    (_) => false,
                  ),
                ),
                const SizedBox(height: 10),

                // ── Sign Out ────────────────────────────────────────
                _ActionBtn(
                  label: 'Sign Out',
                  color: const Color(0xFFD93B3B),
                  onTap: () =>
                      setState(() => _showSignOutDialog = true),
                ),
              ],
            ),
          ),
        ),

        // ── Sign Out overlay ──────────────────────────────────────────
        if (_showSignOutDialog)
          Positioned.fill(
            child: GestureDetector(
              onTap: () =>
                  setState(() => _showSignOutDialog = false),
              child: Container(
                  color: Colors.black.withValues(alpha: 0.30)),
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
                MaterialPageRoute(
                    builder: (_) => const WelcomeScreen()),
                (_) => false,
              ),
            ),
          ),
      ],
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
      {bool obscure = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textGray)),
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
                  controller: ctrl,
                  obscureText: obscure,
                  style: const TextStyle(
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
                color: AppColors.sageDark, size: 20),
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
  final VoidCallback onTap;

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

// ── Sign Out card ──────────────────────────────────────────────────────────────

class _SignOutCard extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _SignOutCard(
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
                  fontSize: 14,
                  color: AppColors.titleDark,
                  height: 1.4),
            ),
            const SizedBox(height: 8),
            const Text(
              'This process cannot be undone after clicking "Sign Out".',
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
