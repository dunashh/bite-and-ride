import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AdminDashboardTab extends StatelessWidget {
  final void Function(int index) onNavigate;

  const AdminDashboardTab({super.key, required this.onNavigate});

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
          _DashCard(
            iconData: Icons.credit_card_outlined,
            iconColor: AppColors.blue,
            title: 'Subscription Plans',
            description:
                'View and manage active food truck subscriptions plans.',
            buttonLabel: 'Manage Subscriptions',
            onTap: () => onNavigate(1),
          ),
          const SizedBox(height: 14),
          _DashCard(
            iconData: Icons.flag_outlined,
            iconColor: Colors.red,
            title: 'Handle Violations',
            description:
                'Review and address reported violations from owners.',
            buttonLabel: 'Review Violations',
            onTap: () => onNavigate(2),
          ),
          const SizedBox(height: 14),
          _DashCard(
            iconData: Icons.campaign_outlined,
            iconColor: AppColors.adminOrange,
            title: 'Advertisements Management',
            description:
                'Manage ads, platform updates, and important announcments.',
            buttonLabel: 'Manage Advertisements',
            onTap: () => onNavigate(3),
          ),
          const SizedBox(height: 14),
          _DashCard(
            iconData: Icons.group_outlined,
            iconColor: const Color(0xFF6B3FA0),
            title: 'Accounts Management',
            description:
                'Oversee customer and food truck owner accounts.',
            buttonLabel: 'Manage Accounts',
            onTap: () => onNavigate(4),
          ),
          const SizedBox(height: 14),
          _DashCard(
            iconData: Icons.headset_mic_outlined,
            iconColor: AppColors.sageDark,
            title: 'Support Messages',
            description:
                'View and respond to support messages from customers and owners.',
            buttonLabel: 'Manage Support',
            onTap: () => onNavigate(5),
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
          // Icon box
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
