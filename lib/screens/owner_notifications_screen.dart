import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class OwnerNotificationsScreen extends StatefulWidget {
  const OwnerNotificationsScreen({super.key});

  @override
  State<OwnerNotificationsScreen> createState() =>
      _OwnerNotificationsScreenState();
}

class _OwnerNotificationsScreenState
    extends State<OwnerNotificationsScreen> {
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference? get _col => _uid == null
      ? null
      : FirebaseFirestore.instance
          .collection('owner_notifications')
          .doc(_uid)
          .collection('items');

  @override
  void initState() {
    super.initState();
    _markAllRead();
  }

  Future<void> _markAllRead() async {
    final col = _col;
    if (col == null) return;
    final snap =
        await col.where('isRead', isEqualTo: false).get();
    for (final doc in snap.docs) {
      doc.reference.update({'isRead': true});
    }
  }

  String _formatTime(dynamic ts) {
    if (ts is! Timestamp) return '';
    final d   = ts.toDate();
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inMinutes < 1)  return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours   < 24) return '${diff.inHours}hr ago';
    if (diff.inDays    < 7)  return '${diff.inDays}d ago';
    return '${d.day}/${d.month}/${d.year}';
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
          'Notifications Center',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.titleDark,
          ),
        ),
      ),
      body: _col == null
          ? const Center(child: Text('Not logged in'))
          : StreamBuilder<QuerySnapshot>(
              stream: _col!.snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.sageDark));
                }
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }

                final docs = List.of(snap.data?.docs ?? [])
                  ..sort((a, b) {
                    final at = (a.data() as Map)['issuedAt'];
                    final bt = (b.data() as Map)['issuedAt'];
                    if (at is Timestamp && bt is Timestamp) {
                      return bt.compareTo(at);
                    }
                    return 0;
                  });

                // combine firestore + static items
                final staticItems = _staticItems;

                if (docs.isEmpty && staticItems.isEmpty) {
                  return const Center(
                    child: Text('No notifications yet.',
                        style: TextStyle(color: AppColors.textGray)),
                  );
                }

                return ListView(
                  padding:
                      const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    // Firestore notifications (violations etc.)
                    ...docs.map((doc) {
                      final d = doc.data() as Map<String, dynamic>;
                      final isViolation = d['type'] == 'violation';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _NotifCard(
                          category: d['category'] ?? 'Notice',
                          icon: isViolation
                              ? Icons.gavel_rounded
                              : Icons.notifications_outlined,
                          title: d['title'] ?? '',
                          body: d['body'] ?? '',
                          time: _formatTime(d['issuedAt']),
                          isViolation: isViolation,
                        ),
                      );
                    }),

                    // Static system notifications
                    ...staticItems.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _NotifCard(
                            category: item.category,
                            icon: item.icon,
                            title: item.title,
                            body: item.body,
                            time: item.time,
                            isViolation: false,
                          ),
                        )),
                  ],
                );
              },
            ),
    );
  }

  static final List<_StaticNotif> _staticItems = [
    _StaticNotif(
      category: 'System Update',
      icon: Icons.campaign_outlined,
      title: 'Scheduled Maintenance Notice',
      body: 'Our services will undergo essential maintenance on December 20th, from 2 AM to 4 AM UTC.',
      time: '1 Day ago',
    ),
    _StaticNotif(
      category: 'Booking Request',
      icon: Icons.event_note_outlined,
      title: 'New Booking Request',
      body: 'You have received a new booking request from Lina Yousef for a wedding reception on Dec 22.',
      time: '2 Days ago',
    ),
    _StaticNotif(
      category: 'Upcoming Event',
      icon: Icons.celebration_outlined,
      title: 'Riyadh Food Festival 2025',
      body: 'Join the Riyadh Food Festival at King Abdullah Park this weekend! Register your truck now.',
      time: '3 Days ago',
    ),
  ];
}

// ── Notification card ─────────────────────────────────────────────────────────

class _NotifCard extends StatelessWidget {
  final String category, title, body, time;
  final IconData icon;
  final bool isViolation;

  const _NotifCard({
    required this.category,
    required this.icon,
    required this.title,
    required this.body,
    required this.time,
    required this.isViolation,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor =
        isViolation ? const Color(0xFFF5A320) : AppColors.sageDark;
    final bgColor =
        isViolation ? const Color(0xFFFFF8E1) : AppColors.white;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: isViolation
            ? Border.all(
                color: const Color(0xFFF5A320).withValues(alpha: 0.4))
            : null,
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
              Icon(icon, color: accentColor, size: 18),
              const SizedBox(width: 6),
              Text(
                category,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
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
              time,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.iconGray),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Static notification model ─────────────────────────────────────────────────

class _StaticNotif {
  final String category, title, body, time;
  final IconData icon;
  const _StaticNotif({
    required this.category,
    required this.icon,
    required this.title,
    required this.body,
    required this.time,
  });
}
