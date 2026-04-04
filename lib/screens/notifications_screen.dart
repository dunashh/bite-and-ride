import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const Color _orange = Color(0xFFE87B3A);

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
      category: 'Upcoming Festival',
      icon: Icons.celebration_outlined,
      title: 'Riyadh Food Festival 2025',
      body:
          'Join us at King Abdullah Park this weekend! Over 50 food trucks featuring international cuisines.',
      time: '1hr ago',
    ),
    _NotifData(
      category: 'Upcoming Festival',
      icon: Icons.celebration_outlined,
      title: 'Street Food Night Market',
      body:
          'Experience diverse flavors at Diplomatic Quarter. Live music and entertainment.',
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
          icon: Icon(Icons.arrow_back, color: AppColors.titleDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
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
      bottomNavigationBar: _BottomNav(activeIndex: 0, context: context),
    );
  }
}

// ── Notification card ─────────────────────────────────────────────────────────

class _NotifCard extends StatelessWidget {
  final _NotifData data;

  const _NotifCard({required this.data});

  static const Color _orange = Color(0xFFE87B3A);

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
          // Category row
          Row(
            children: [
              Icon(data.icon, color: _orange, size: 18),
              const SizedBox(width: 6),
              Text(
                data.category,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Title
          Text(
            data.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 6),

          // Body
          Text(
            data.body,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textGray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),

          // Read More + timestamp
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Read More',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _orange,
                ),
              ),
              Text(
                data.time,
                style: TextStyle(fontSize: 12, color: AppColors.iconGray),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Bottom nav ────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int activeIndex;
  final BuildContext context;

  const _BottomNav({required this.activeIndex, required this.context});

  @override
  Widget build(BuildContext _) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.home_outlined, 'Home', activeIndex == 0),
          _navItem(Icons.person_outline, 'Account', activeIndex == 1),
          _navItem(
              Icons.calendar_month_outlined, 'Bookings', activeIndex == 2),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool selected) {
    final color =
        selected ? const Color(0xFFE87B3A) : AppColors.iconGray;
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                    selected ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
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
