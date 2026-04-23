import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_colors.dart';

class AdminDashboardTab extends StatefulWidget {
  final void Function(int index) onNavigate;

  const AdminDashboardTab({super.key, required this.onNavigate});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  int? _customerCount;
  int? _ownerCount;
  int? _supportCount;
  int? _violationCount;
  int? _bookingCount;
  int? _reviewCount;
  int? _activeSubCount;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final db = FirebaseFirestore.instance;
    final results = await Future.wait([
      db.collection('customers').count().get(),
      db.collection('owners').count().get(),
      db.collection('contact_messages').count().get(),
      db.collection('violations').count().get(),
      db.collection('bookings').where('paymentStatus', isEqualTo: 'paid').count().get(),
      db.collection('reviews').count().get(),
      db.collection('owners').where('subscription.status', isEqualTo: 'active').count().get(),
    ]);
    if (!mounted) return;
    setState(() {
      _customerCount  = results[0].count ?? 0;
      _ownerCount     = results[1].count ?? 0;
      _supportCount   = results[2].count ?? 0;
      _violationCount = results[3].count ?? 0;
      _bookingCount   = results[4].count ?? 0;
      _reviewCount    = results[5].count ?? 0;
      _activeSubCount = results[6].count ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Admin Dashboard',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 20),

          // ── Platform Overview ──────────────────────────────────
          const Text(
            'Platform Overview',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Customers',
                  value: _customerCount,
                  icon: Icons.person_outline,
                  color: AppColors.sageDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Owners',
                  value: _ownerCount,
                  icon: Icons.storefront_outlined,
                  color: AppColors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Successful Bookings',
                  value: _bookingCount,
                  icon: Icons.calendar_today_outlined,
                  color: const Color(0xFF6B3FA0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Total Reviews',
                  value: _reviewCount,
                  icon: Icons.star_outline_rounded,
                  color: AppColors.adminOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Support Requests',
                  value: _supportCount,
                  icon: Icons.headset_mic_outlined,
                  color: AppColors.sageDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Violations Sent',
                  value: _violationCount,
                  icon: Icons.flag_outlined,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StatCard(
            label: 'Active Subscriptions',
            value: _activeSubCount,
            icon: Icons.verified_outlined,
            color: AppColors.blue,
            fullWidth: true,
          ),
          const SizedBox(height: 24),

          // ── Action Cards ───────────────────────────────────────
          _DashCard(
            iconData: Icons.credit_card_outlined,
            iconColor: AppColors.blue,
            title: 'Subscription Plans',
            description: 'View and manage active food truck subscriptions plans.',
            buttonLabel: 'Manage Subscriptions',
            onTap: () => widget.onNavigate(1),
          ),
          const SizedBox(height: 14),
          _DashCard(
            iconData: Icons.flag_outlined,
            iconColor: Colors.red,
            title: 'Handle Violations',
            description: 'Review and address reported violations from owners.',
            buttonLabel: 'Review Violations',
            onTap: () => widget.onNavigate(2),
          ),
          const SizedBox(height: 14),
          _DashCard(
            iconData: Icons.campaign_outlined,
            iconColor: AppColors.adminOrange,
            title: 'Advertisements Management',
            description: 'Manage ads, platform updates, and important announcments.',
            buttonLabel: 'Manage Advertisements',
            onTap: () => widget.onNavigate(3),
          ),
          const SizedBox(height: 14),
          _DashCard(
            iconData: Icons.group_outlined,
            iconColor: const Color(0xFF6B3FA0),
            title: 'Accounts Management',
            description: 'Oversee customer and food truck owner accounts.',
            buttonLabel: 'Manage Accounts',
            onTap: () => widget.onNavigate(4),
          ),
          const SizedBox(height: 14),
          _DashCard(
            iconData: Icons.headset_mic_outlined,
            iconColor: AppColors.sageDark,
            title: 'Support Messages',
            description: 'View and respond to support messages from customers and owners.',
            buttonLabel: 'Manage Support',
            onTap: () => widget.onNavigate(5),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int? value;
  final IconData icon;
  final Color color;
  final bool fullWidth;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: fullWidth
          ? const EdgeInsets.symmetric(horizontal: 20, vertical: 16)
          : const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: fullWidth
          ? Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    value == null
                        ? SizedBox(
                            height: 28,
                            width: 48,
                            child: LinearProgressIndicator(
                              color: color,
                              backgroundColor: color.withValues(alpha: 0.15),
                            ),
                          )
                        : Text(
                            '$value',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.titleDark,
                            ),
                          ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 12),
                value == null
                    ? SizedBox(
                        height: 28,
                        width: 48,
                        child: LinearProgressIndicator(
                          color: color,
                          backgroundColor: color.withValues(alpha: 0.15),
                        ),
                      )
                    : Text(
                        '$value',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.titleDark,
                        ),
                      ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
    );
  }
}

class _DashCard extends StatelessWidget {
  final IconData iconData;
  final Color iconColor;
  final String title, description, buttonLabel;
  final VoidCallback onTap;

  const _DashCard({
    required this.iconData,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(iconData, color: iconColor, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.titleDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textGray,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.inputBorder, width: 1.2),
                    ),
                    child: Center(
                      child: Text(
                        buttonLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.titleDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
