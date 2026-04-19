import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'customer_reviews_screen.dart';

class NotificationsScreen extends StatefulWidget {
  final void Function(int)? onTabSwitch;

  const NotificationsScreen({super.key, this.onTabSwitch});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference? get _col => _uid == null
      ? null
      : FirebaseFirestore.instance
          .collection('customer_notifications')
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
    final snap = await col.where('isRead', isEqualTo: false).get();
    for (final doc in snap.docs) {
      doc.reference.update({'isRead': true});
    }
  }

  Future<void> _handleTap(Map<String, dynamic> d) async {
    final type = d['type'] as String? ?? '';
    switch (type) {
      case 'booking_accepted':
      case 'booking_declined':
      case 'booking_cancelled':
      case 'reminder':
        Navigator.pop(context);
        widget.onTabSwitch?.call(2);
        break;
      case 'review_reply':
        final ownerId = d['ownerId'] as String? ?? '';
        final truckName = d['truckName'] as String? ?? '';
        final truckPhotoUrl = d['truckPhotoUrl'] as String? ?? '';
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => CustomerReviewsScreen(
            ownerId: ownerId,
            truckName: truckName,
            truckPhotoUrl: truckPhotoUrl,
          ),
        ));
        break;
      default:
        break;
    }
  }

  String _formatTime(dynamic ts) {
    if (ts is! Timestamp) return '';
    final d = ts.toDate();
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}hr ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${d.day}/${d.month}/${d.year}';
  }

  static bool _isNavigable(String type) =>
      type == 'booking_accepted' ||
      type == 'booking_declined' ||
      type == 'booking_cancelled' ||
      type == 'reminder' ||
      type == 'review_reply';

  static IconData _iconForType(String type) {
    switch (type) {
      case 'booking_accepted':  return Icons.check_circle_outline;
      case 'booking_declined':  return Icons.cancel_outlined;
      case 'booking_cancelled': return Icons.event_busy_outlined;
      case 'reminder':          return Icons.notifications_outlined;
      case 'review_reply':      return Icons.reply_outlined;
      case 'admin_broadcast':   return Icons.campaign_outlined;
      default:                  return Icons.notifications_outlined;
    }
  }

  static String _categoryForType(String type) {
    switch (type) {
      case 'booking_accepted':  return 'Booking Accepted';
      case 'booking_declined':  return 'Booking Declined';
      case 'booking_cancelled': return 'Booking Cancelled';
      case 'reminder':          return 'Reminder';
      case 'review_reply':      return 'New Reply';
      case 'admin_broadcast':   return 'Announcement';
      default:                  return 'Notice';
    }
  }

  static Color _accentForType(String type) {
    switch (type) {
      case 'booking_accepted': return const Color(0xFF2E7D4F);
      case 'booking_declined':
      case 'booking_cancelled': return Colors.redAccent;
      case 'review_reply':      return AppColors.sageDark;
      default:                  return AppColors.sageDark;
    }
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
          'Notifications',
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
                      child: CircularProgressIndicator(color: AppColors.sageDark));
                }
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }

                final docs = List.of(snap.data?.docs ?? [])
                  ..removeWhere((d) =>
                      (d.data() as Map)['isDismissed'] == true)
                  ..sort((a, b) {
                    final at = (a.data() as Map)['issuedAt'];
                    final bt = (b.data() as Map)['issuedAt'];
                    if (at is Timestamp && bt is Timestamp) {
                      return bt.compareTo(at);
                    }
                    return 0;
                  });

                if (docs.isEmpty) {
                  return const Center(
                    child: Text('No notifications yet.',
                        style: TextStyle(color: AppColors.textGray)),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: docs.map((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final type = d['type'] as String? ?? '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _NotifCard(
                        icon: _iconForType(type),
                        category: _categoryForType(type),
                        accentColor: _accentForType(type),
                        title: d['title'] ?? '',
                        body: d['body'] ?? '',
                        time: _formatTime(d['issuedAt']),
                        onDismiss: () =>
                            doc.reference.update({'isDismissed': true}),
                        onTap: _isNavigable(type)
                            ? () => _handleTap(d)
                            : null,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
    );
  }
}

// ── Notification card ─────────────────────────────────────────────────────────

class _NotifCard extends StatelessWidget {
  final String category, title, body, time;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;

  const _NotifCard({
    required this.category,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.body,
    required this.time,
    required this.onDismiss,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
                Icon(icon, color: accentColor, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    category,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right, size: 18, color: AppColors.iconGray),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(time,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.iconGray)),
                GestureDetector(
                  onTap: onDismiss,
                  child: const Text(
                    'Dismiss',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textGray,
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
