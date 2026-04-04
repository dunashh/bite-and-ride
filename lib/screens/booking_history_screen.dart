import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class BookingHistoryScreen extends StatelessWidget {
  const BookingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: const SafeArea(child: BookingHistoryContent()),
    );
  }
}

class BookingHistoryContent extends StatelessWidget {
  const BookingHistoryContent({super.key});

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Booking History',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'View all your past and upcoming bookings',
                style: TextStyle(fontSize: 13, color: AppColors.textGray),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('bookings')
                .where('customerId', isEqualTo: _uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.sageDark));
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 56, color: AppColors.inputBorder),
                      const SizedBox(height: 12),
                      Text(
                        'No bookings yet.\nTap "Book" on any food truck to get started.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.textGray,
                            fontSize: 14,
                            height: 1.5),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (_, i) {
                  final doc = docs[i];
                  final data = doc.data() as Map<String, dynamic>;
                  return _BookingCard(docId: doc.id, data: data);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Booking card ──────────────────────────────────────────────────────────────

class _BookingCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;

  const _BookingCard({required this.docId, required this.data});

  Future<void> _cancel(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cancel Booking',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.titleDark)),
        content: const Text('Are you sure you want to cancel this booking?',
            style: TextStyle(color: AppColors.textGray)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No',
                style: TextStyle(color: AppColors.textGray)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Yes', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(docId)
          .update({'status': 'cancelled'});
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'pending';
    final truckName = data['truckName'] as String? ?? 'Food Truck';
    final eventName = data['eventName'] as String? ?? '';
    final date = data['date'] as String? ?? '';
    final time = data['time'] as String? ?? '';
    final location = data['location'] as String? ?? '';
    final guestCount = data['guestCount'] as int? ?? 0;
    final notes = data['notes'] as String? ?? '';

    return Container(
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Truck name + status badge
          Row(
            children: [
              const Icon(Icons.storefront_outlined,
                  size: 32, color: AppColors.sageDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  truckName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
              ),
              _StatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: AppColors.divider, height: 1),
          const SizedBox(height: 10),

          if (eventName.isNotEmpty) ...[
            _infoRow(Icons.celebration_outlined, eventName),
            const SizedBox(height: 6),
          ],

          _infoRow(Icons.calendar_today_outlined, '$date  •  $time'),
          const SizedBox(height: 6),

          _infoRow(Icons.location_on_outlined, location),
          const SizedBox(height: 6),

          _infoRow(Icons.group_outlined, '$guestCount Guests'),

          if (notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Notes:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.titleDark,
                )),
            const SizedBox(height: 2),
            Text(notes,
                style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                    height: 1.4)),
          ],

          // Cancel button — only for pending bookings
          if (status == 'pending') ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => _cancel(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 22, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE87B9A),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.iconGray),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style:
                  TextStyle(fontSize: 12, color: AppColors.textGray)),
        ),
      ],
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'accepted':
        bg = const Color(0xFFE6F4EC);
        fg = const Color(0xFF2E7D4F);
        label = 'Accepted';
        break;
      case 'declined':
        bg = const Color(0xFFFFEBEE);
        fg = Colors.redAccent;
        label = 'Declined';
        break;
      case 'cancelled':
        bg = const Color(0xFFF5F5F5);
        fg = AppColors.textGray;
        label = 'Cancelled';
        break;
      default:
        bg = const Color(0xFFFFF8E1);
        fg = const Color(0xFFE87B3A);
        label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
