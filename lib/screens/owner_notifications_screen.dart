import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class OwnerNotificationsScreen extends StatelessWidget {
  const OwnerNotificationsScreen({super.key});

  static const List<_NotifData> _items = [
    _NotifData(
      category: 'System Update',
      icon: Icons.campaign_outlined,
      title: 'Scheduled Maintenance Notice',
      body:
          'Our services will undergo essential maintenance on December 20th, from 2 AM to 4 AM UTC.',
      time: 'Just now',
    ),
    _NotifData(
      category: 'Booking Request',
      icon: Icons.event_note_outlined,
      title: 'New Booking Request',
      body:
          'You have received a new booking request from Lina Yousef for a wedding reception on Dec 22.',
      time: '1hr ago',
    ),
    _NotifData(
      category: 'Upcoming Event',
      icon: Icons.celebration_outlined,
      title: 'Riyadh Food Festival 2025',
      body:
          'Join the Riyadh Food Festival at King Abdullah Park this weekend! Register your truck now.',
      time: '1 Day ago',
    ),
  ];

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
          'Notifications Center',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.titleDark,
          ),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _NotifCard(data: _items[i]),
      ),
    );
  }
}

// ── Notification card ─────────────────────────────────────────────────────────

class _NotifCard extends StatelessWidget {
  final _NotifData data;

  const _NotifCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(data.icon, color: AppColors.sageDark, size: 18),
              const SizedBox(width: 6),
              Text(
                data.category,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.sageDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            data.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.body,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textGray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              data.time,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.iconGray),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _NotifData {
  final String category;
  final IconData icon;
  final String title;
  final String body;
  final String time;

  const _NotifData({
    required this.category,
    required this.icon,
    required this.title,
    required this.body,
    required this.time,
  });
}
