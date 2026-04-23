import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/owner_notifications.dart';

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

class BookingHistoryContent extends StatefulWidget {
  const BookingHistoryContent({super.key});

  @override
  State<BookingHistoryContent> createState() => _BookingHistoryContentState();
}

class _BookingHistoryContentState extends State<BookingHistoryContent> {
  late final Stream<QuerySnapshot> _bookingsStream;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _bookingsStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('customerId', isEqualTo: uid)
        .snapshots();
  }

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
            stream: _bookingsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.sageDark));
              }

              final docs = snapshot.data?.docs ?? [];
              docs.sort((a, b) {
                final aTime = (a.data() as Map)['createdAt'] as Timestamp?;
                final bTime = (b.data() as Map)['createdAt'] as Timestamp?;
                if (aTime == null || bTime == null) return 0;
                return bTime.compareTo(aTime);
              });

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
                separatorBuilder: (_, _) => const SizedBox(height: 14),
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
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cancel Booking',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.titleDark)),
        content: const Text(
            'Are you sure you want to cancel this booking?',
            style: TextStyle(color: AppColors.textGray)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No',
                style: TextStyle(color: AppColors.textGray)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(docId)
          .update({'status': 'cancelled'});

      final ownerId = data['ownerId'] as String?;
      if (ownerId != null) {
        await OwnerNotif.send(
          ownerId,
          type: 'booking_cancelled',
          title: 'Booking Cancelled',
          body: '${data['clientName']} cancelled their booking for ${data['eventName']} on ${data['date']}.',
          bookingId: docId,
        );
      }
    }
  }

  void _showPaymentSheet(BuildContext context) {
    final truckName = data['truckName'] as String? ?? 'Food Truck';
    final estimatedPrice = data['estimatedPrice'] as int?;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => _PaymentSheet(
        truckName: truckName,
        estimatedPrice: estimatedPrice,
        onPay: () async {
          await FirebaseFirestore.instance
              .collection('bookings')
              .doc(docId)
              .update({'paymentStatus': 'paid'});

          final ownerId = data['ownerId'] as String?;
          if (ownerId != null) {
            await OwnerNotif.send(
              ownerId,
              type: 'booking_paid',
              title: 'Payment Received',
              body: '${data['clientName']} paid SAR ${data['estimatedPrice']} for their ${data['eventName']} booking on ${data['date']}.',
              bookingId: docId,
            );
          }
          if (context.mounted) {
            Navigator.pop(sheetCtx);
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: const Text('Payment Successful!',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.sageDark)),
                content: const Text(
                    'Thank you for your payment!\nAn invoice has been sent to your email.',
                    style: TextStyle(
                        color: AppColors.textGray, height: 1.5)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Done',
                        style: TextStyle(
                            color: AppColors.sageDark,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'pending';
    final paymentStatus = data['paymentStatus'] as String?;
    final truckName = data['truckName'] as String? ?? 'Food Truck';
    final truckPhotoUrl = data['truckPhotoUrl'] as String? ?? '';
    final eventName = data['eventName'] as String? ?? '';
    final date = data['date'] as String? ?? '';
    final time = data['time'] as String? ?? '';
    final location = data['location'] as String? ?? '';
    final guestCount = data['guestCount'] as int? ?? 0;
    final notes = data['notes'] as String? ?? '';
    final ownerNote = data['ownerNote'] as String? ?? '';
    final estimatedPrice = data['estimatedPrice'] as int?;

    final isPaid = paymentStatus == 'paid';
    final isAwaitingPayment =
        status == 'accepted' && paymentStatus == 'awaiting_payment';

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
          // ── Truck photo + name + status badge ─────────────────────
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: truckPhotoUrl.isNotEmpty
                    ? Image.network(truckPhotoUrl,
                        width: 48, height: 48, fit: BoxFit.cover)
                    : Container(
                        width: 48,
                        height: 48,
                        color: AppColors.background,
                        child: const Icon(Icons.storefront_outlined,
                            size: 28, color: AppColors.sageDark),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  truckName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
              ),
              _StatusBadge(status: status, isPaid: isPaid),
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
          if (estimatedPrice != null) ...[
            const SizedBox(height: 6),
            _infoRow(Icons.payments_outlined, 'SAR $estimatedPrice (estimated)'),
          ],

          // Customer's own notes
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Your Note:',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.titleDark)),
            const SizedBox(height: 2),
            Text(notes,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textGray, height: 1.4)),
          ],

          // Owner's note (shown on decline or accept)
          if (ownerNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Message from owner:',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.titleDark)),
            const SizedBox(height: 2),
            Text(ownerNote,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textGray, height: 1.4)),
          ],

          // Completed message
          if (isPaid) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.sageDark.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$truckName can\'t wait to serve you!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.sageDark,
                ),
              ),
            ),
          ],

          // Action buttons
          if (status == 'pending' || isAwaitingPayment) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: () => _cancel(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE87B9A),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                ),
                if (isAwaitingPayment) ...[
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _showPaymentSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.sageDark,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('Pay Now',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),
                  ),
                ],
              ],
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
              style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
        ),
      ],
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  final bool isPaid;

  const _StatusBadge({required this.status, required this.isPaid});

  @override
  Widget build(BuildContext context) {
    if (isPaid) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFE6F4EC),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text('Completed',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2E7D4F))),
      );
    }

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
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

// ── Payment bottom sheet ──────────────────────────────────────────────────────

class _PaymentSheet extends StatefulWidget {
  final String truckName;
  final int? estimatedPrice;
  final Future<void> Function() onPay;

  const _PaymentSheet({
    required this.truckName,
    required this.estimatedPrice,
    required this.onPay,
  });

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  bool _submitting = false;

  Future<void> _pay() async {
    setState(() => _submitting = true);
    await widget.onPay();
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 24, 20, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset('assets/images/logo.png',
                    width: 44, height: 44, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.truckName,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.titleDark)),
                    const Text('Booking Payment',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textGray)),
                    if (widget.estimatedPrice != null)
                      Text('SAR ${widget.estimatedPrice}',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.sageDark)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 16),
          const Text('Payment Method',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleDark)),
          const SizedBox(height: 20),

          // Apple Pay
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : _pay,
              icon: const Icon(Icons.apple, size: 24),
              label: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Pay',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Row(
            children: [
              Expanded(child: Divider(color: AppColors.divider)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('or pay using',
                    style:
                        TextStyle(color: AppColors.textGray, fontSize: 13)),
              ),
              Expanded(child: Divider(color: AppColors.divider)),
            ],
          ),
          const SizedBox(height: 20),

          // Visa + Mastercard
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _submitting ? null : _pay,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inputBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('VISA',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A1F71),
                          fontStyle: FontStyle.italic,
                          letterSpacing: 1)),
                ),
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: _submitting ? null : _pay,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inputBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SizedBox(
                    width: 52,
                    height: 32,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          left: 0,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                                color: Color(0xFFEB001B),
                                shape: BoxShape.circle),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                                color: const Color(0xFFF79E1B)
                                    .withValues(alpha: 0.9),
                                shape: BoxShape.circle),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
