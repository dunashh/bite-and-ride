import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'owner_notifications_screen.dart';
import 'owner_subscription_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final void Function(int)? onTabSwitch;
  final void Function({int subTab})? onSwitchBookingsTab;
  final int reloadKey;

  const OwnerDashboardScreen({super.key, this.onTabSwitch, this.onSwitchBookingsTab, this.reloadKey = 0});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  Map<String, dynamic>? _ownerData;
  int _menuItemCount = 0;
  int _reviewCount = 0;
  int _bookingCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(OwnerDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadKey != oldWidget.reloadKey) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final ownerDoc = await FirebaseFirestore.instance
        .collection('owners')
        .doc(uid)
        .get();

    final menuSnap = await FirebaseFirestore.instance
        .collection('owners')
        .doc(uid)
        .collection('menu')
        .get();

    final reviewSnap = await FirebaseFirestore.instance
        .collection('reviews')
        .where('ownerId', isEqualTo: uid)
        .get();

    final bookingSnap = await FirebaseFirestore.instance
        .collection('bookings')
        .where('ownerId', isEqualTo: uid)
        .get();

    if (mounted) {
      setState(() {
        _ownerData     = ownerDoc.data();
        _menuItemCount = menuSnap.docs.length;
        _reviewCount   = reviewSnap.docs.length;
        _bookingCount  = bookingSnap.docs.length;
        _loading       = false;
      });
    }

    _checkSubscriptionExpiry(uid, ownerDoc.data());
  }

  Future<void> _checkSubscriptionExpiry(String uid, Map<String, dynamic>? data) async {
    final sub = data?['subscription'] as Map<String, dynamic>?;
    if (sub == null || sub['status'] != 'active') return;

    final expiresAt = sub['expiresAt'];
    if (expiresAt is! Timestamp) return;

    final daysLeft = expiresAt.toDate().difference(DateTime.now()).inDays;
    if (daysLeft > 7) return;

    // Use a fixed doc ID so we don't create duplicate warnings
    final docId = 'expiry_warning_${expiresAt.seconds}';
    final existing = await FirebaseFirestore.instance
        .collection('owner_notifications')
        .doc(uid)
        .collection('items')
        .doc(docId)
        .get();
    if (existing.exists) return;

    await FirebaseFirestore.instance
        .collection('owner_notifications')
        .doc(uid)
        .collection('items')
        .doc(docId)
        .set({
      'type': 'subscription',
      'title': 'Subscription Expiring Soon',
      'body': 'Your ${sub['plan']} plan expires in $daysLeft day${daysLeft == 1 ? '' : 's'}. Renew to stay visible to customers.',
      'isRead': false,
      'issuedAt': FieldValue.serverTimestamp(),
    });
  }

  String get _subscriptionStatus {
    final sub = _ownerData?['subscription'];
    if (sub == null) return 'None';
    final status = sub['status'] as String? ?? 'none';
    switch (status) {
      case 'active':  return 'Active';
      case 'pending': return 'Pending';
      case 'expired': return 'Expired';
      default:        return 'None';
    }
  }

  Color get _subscriptionColor {
    switch (_subscriptionStatus) {
      case 'Active':  return AppColors.green;
      case 'Pending': return const Color(0xFFF59E0B);
      case 'Expired': return AppColors.error;
      default:        return AppColors.textGray;
    }
  }

  String get _subscriptionSubtitle {
    final sub = _ownerData?['subscription'];
    if (sub == null) return 'No plan selected';
    if (sub['status'] == 'pending') return 'Awaiting confirmation';
    final exp = sub['expiresAt'];
    if (exp is Timestamp) {
      final d = exp.toDate();
      return '${sub['plan']} · Expires ${d.day}/${d.month}/${d.year}';
    }
    return sub['label'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final name = _ownerData?['fullName'] ?? '';
    final address = _ownerData?['operatingAddress'] ?? 'Not set';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 42, height: 42),
            const SizedBox(width: 10),
            const Text(
              'Bite & Ride',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.titleDark,
              ),
            ),
          ],
        ),
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseAuth.instance.currentUser == null
                ? null
                : FirebaseFirestore.instance
                    .collection('owner_notifications')
                    .doc(FirebaseAuth.instance.currentUser!.uid)
                    .collection('items')
                    .where('isRead', isEqualTo: false)
                    .snapshots(),
            builder: (context, snap) {
              final unread = snap.data?.docs.length ?? 0;
              return IconButton(
                icon: Stack(
                  children: [
                    const Icon(Icons.notifications_outlined,
                        color: AppColors.titleDark, size: 26),
                    if (unread > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              unread > 9 ? '9+' : '$unread',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OwnerNotificationsScreen(
                      onTabSwitch: widget.onTabSwitch,
                      onSwitchBookingsTab: widget.onSwitchBookingsTab,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.sageDark))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Greeting ──────────────────────────────────────────
                  const Text(
                    'Hello,',
                    style: TextStyle(fontSize: 15, color: AppColors.textGray),
                  ),
                  Text(
                    name.isNotEmpty ? name : 'Owner',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleDark,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Status Cards ──────────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const OwnerSubscriptionScreen(),
                            ),
                          ).then((_) => _loadData()),
                          child: _StatusCard(
                            icon: Icons.credit_card_outlined,
                            title: 'Subscription',
                            value: _subscriptionStatus,
                            valueColor: _subscriptionColor,
                            subtitle: _subscriptionSubtitle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatusCard(
                          icon: Icons.location_on_outlined,
                          title: 'Location',
                          value: address.length > 16
                              ? '${address.substring(0, 16)}…'
                              : address,
                          valueColor: AppColors.sageDark,
                          subtitle: _ownerData?['foodTruckName'] ?? '',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Quick Actions ─────────────────────────────────────
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleDark,
                    ),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      _QuickActionTile(
                        icon: Icons.restaurant_menu_outlined,
                        label: 'Manage\nMenu',
                        onTap: () => widget.onTabSwitch?.call(1),
                      ),
                      const SizedBox(width: 12),
                      _QuickActionTile(
                        icon: Icons.calendar_today_outlined,
                        label: 'Bookings',
                        onTap: () => widget.onTabSwitch?.call(2),
                      ),
                      const SizedBox(width: 12),
                      _QuickActionTile(
                        icon: Icons.star_outline,
                        label: 'Reviews',
                        onTap: () => widget.onTabSwitch?.call(4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Today's Summary ───────────────────────────────────
                  const Text(
                    "Today's Summary",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SummaryCard(
                    items: [
                      _SummaryItem(
                          label: 'Menu Items',
                          value: '$_menuItemCount',
                          icon: Icons.fastfood),
                      _SummaryItem(
                          label: 'Bookings', value: '$_bookingCount', icon: Icons.event_note),
                      _SummaryItem(
                          label: 'Reviews', value: '$_reviewCount', icon: Icons.star),
                    ],
                  ),

                  if (_menuItemCount == 0) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.visibility_off_outlined,
                              color: Color(0xFFF59E0B), size: 20),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Your food truck is not visible to customers because you have no menu items. Add menu items to make your truck available.',
                              style: TextStyle(
                                  fontSize: 13, color: Color(0xFF92400E)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

// ── Status Card ───────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color valueColor;
  final String subtitle;

  const _StatusCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.valueColor,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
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
              Icon(icon, color: AppColors.sageDark, size: 20),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textGray,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ── Quick Action Tile ─────────────────────────────────────────────────────────

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.sageDark.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.sageDark, size: 24),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.titleDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Summary Card ──────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final List<_SummaryItem> items;

  const _SummaryCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((item) {
          return Column(
            children: [
              Icon(item.icon, color: AppColors.sageDark, size: 22),
              const SizedBox(height: 6),
              Text(
                item.value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleDark,
                ),
              ),
              Text(
                item.label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textGray,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _SummaryItem {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryItem(
      {required this.label, required this.value, required this.icon});
}
