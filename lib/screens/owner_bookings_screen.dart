import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/owner_notifications.dart';
import '../services/customer_notifications.dart';
import '../services/local_notifications.dart';

class OwnerBookingsScreen extends StatefulWidget {
  final int initialTab;
  const OwnerBookingsScreen({super.key, this.initialTab = 0});

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;
  late final Stream<QuerySnapshot> _allBookingsStream;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _allBookingsStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('ownerId', isEqualTo: _uid)
        .snapshots();
  }

  @override
  void didUpdateWidget(OwnerBookingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      _tabController.animateTo(widget.initialTab);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showActionDialog(String docId, String action, Map<String, dynamic> data) {
    final noteCtrl = TextEditingController();
    final isAccept = action == 'accepted';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isAccept ? 'Accept Booking' : 'Decline Booking',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: isAccept ? AppColors.green : Colors.redAccent,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAccept
                  ? 'You can add an optional note for the customer.'
                  : 'You can add an optional reason for declining.',
              style: const TextStyle(fontSize: 13, color: AppColors.textGray),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: TextField(
                controller: noteCtrl,
                maxLines: 3,
                style: const TextStyle(fontSize: 14, color: AppColors.titleDark),
                decoration: const InputDecoration(
                  hintText: 'Optional note...',
                  hintStyle: TextStyle(color: AppColors.placeholder, fontSize: 14),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textGray)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await FirebaseFirestore.instance
                  .collection('bookings')
                  .doc(docId)
                  .update({
                'status': action,
                if (isAccept) 'paymentStatus': 'awaiting_payment',
                if (noteCtrl.text.trim().isNotEmpty)
                  'ownerNote': noteCtrl.text.trim(),
              });
              final customerId = data['customerId'] as String?;
              if (customerId != null) {
                final ownerDoc = await FirebaseFirestore.instance
                    .collection('owners')
                    .doc(_uid)
                    .get();
                final ownerData = ownerDoc.data() ?? {};
                final truckName = ownerData['foodTruckName'] as String? ?? '';
                final truckPhotoUrl = ownerData['photoUrl'] as String? ?? '';
                await CustomerNotif.send(
                  customerId,
                  type: isAccept ? 'booking_accepted' : 'booking_declined',
                  title: isAccept ? 'Booking Accepted!' : 'Booking Declined',
                  body: isAccept
                      ? 'Your booking for ${data['eventName'] ?? 'your event'} with $truckName has been accepted. Please proceed with payment.'
                      : 'Your booking for ${data['eventName'] ?? 'your event'} with $truckName was declined.${noteCtrl.text.trim().isNotEmpty ? ' Reason: ${noteCtrl.text.trim()}' : ''}',
                  bookingId: docId,
                  ownerId: _uid,
                  truckName: truckName,
                  truckPhotoUrl: truckPhotoUrl,
                );
              }
            },
            child: Text(
              isAccept ? 'Accept' : 'Decline',
              style: TextStyle(
                color: isAccept ? AppColors.green : Colors.redAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showReminderDialog(BuildContext context, String docId, Map<String, dynamic> data) {
    final noteCtrl = TextEditingController();
    String reminderDate = '';
    TimeOfDay? reminderTime;
    bool submitted = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Row(
                  children: [
                    const Text(
                      'Reminder',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFE8B83A),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.notifications_outlined,
                        color: Color(0xFFE8B83A), size: 24),
                  ],
                ),
                const SizedBox(height: 16),

                // Date
                const Text('Date:',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleDark)),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      builder: (c, child) => Theme(
                        data: Theme.of(c).copyWith(
                          colorScheme: const ColorScheme.light(
                              primary: Color(0xFFE8B83A)),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        reminderDate =
                            '${picked.year}/${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}';
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: submitted && reminderDate.isEmpty
                            ? Colors.redAccent
                            : AppColors.inputBorder,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined,
                            size: 16, color: AppColors.iconGray),
                        const SizedBox(width: 8),
                        Text(
                          reminderDate.isEmpty ? 'yyyy/mm/dd' : reminderDate,
                          style: TextStyle(
                            fontSize: 14,
                            color: reminderDate.isEmpty
                                ? AppColors.placeholder
                                : AppColors.titleDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Time
                const Text('Time:',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleDark)),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.now(),
                      builder: (c, child) => Theme(
                        data: Theme.of(c).copyWith(
                          colorScheme: const ColorScheme.light(
                              primary: Color(0xFFE8B83A)),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setDialogState(() => reminderTime = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: submitted && reminderTime == null
                            ? Colors.redAccent
                            : AppColors.inputBorder,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_outlined,
                            size: 16, color: AppColors.iconGray),
                        const SizedBox(width: 8),
                        Text(
                          reminderTime == null
                              ? ''
                              : reminderTime!.format(ctx),
                          style: TextStyle(
                            fontSize: 14,
                            color: reminderTime == null
                                ? AppColors.placeholder
                                : AppColors.titleDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Note
                const Text('Note:',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleDark)),
                const SizedBox(height: 6),
                Container(
                  height: 90,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: submitted && noteCtrl.text.trim().isEmpty
                          ? Colors.redAccent
                          : AppColors.inputBorder,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: noteCtrl,
                          maxLines: null,
                          style: const TextStyle(
                              fontSize: 14, color: AppColors.titleDark),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.all(12),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.edit_note_outlined,
                            color: AppColors.iconGray, size: 20),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            color: AppColors.textGray,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text('Cancel',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          if (reminderDate.isEmpty ||
                              reminderTime == null ||
                              noteCtrl.text.trim().isEmpty) {
                            setDialogState(() => submitted = true);
                            return;
                          }
                          final formattedTime = reminderTime?.format(context) ?? '';
                          final messenger = ScaffoldMessenger.of(context);
                          Navigator.pop(ctx);
                          await FirebaseFirestore.instance
                              .collection('bookings')
                              .doc(docId)
                              .update({
                            'reminder': {
                              'date': reminderDate,
                              'time': formattedTime,
                              'note': noteCtrl.text.trim(),
                            }
                          });
                          await OwnerNotif.send(
                            _uid,
                            type: 'reminder',
                            title: 'Reminder Set',
                            body: 'Reminder for ${data['eventName']} (${data['clientName']}) on $reminderDate at $formattedTime. Note: ${noteCtrl.text.trim()}',
                            bookingId: docId,
                          );

                          // Schedule the local device notification
                          final parts = reminderDate.split('/');
                          if (parts.length == 3 && reminderTime != null) {
                            final scheduledDate = DateTime(
                              int.parse(parts[0]),
                              int.parse(parts[1]),
                              int.parse(parts[2]),
                              reminderTime!.hour,
                              reminderTime!.minute,
                            );
                            await LocalNotifService.scheduleReminder(
                              id: docId,
                              title: 'Reminder: ${data['eventName']}',
                              body: '${data['clientName']} — $formattedTime. ${noteCtrl.text.trim()}',
                              scheduledDate: scheduledDate,
                            );
                          }
                          if (mounted) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Reminder set!'),
                                backgroundColor: AppColors.sageDark,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            color: AppColors.green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text('Save',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCancelDialog(String docId, Map<String, dynamic> data) {
    final reasonCtrl = TextEditingController();
    bool hasError = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Cancel Booking',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: Colors.redAccent)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Please provide a reason for cancellation.',
                  style:
                      TextStyle(fontSize: 13, color: AppColors.textGray)),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: hasError ? Colors.redAccent : AppColors.inputBorder,
                  ),
                ),
                child: TextField(
                  controller: reasonCtrl,
                  maxLines: 3,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.titleDark),
                  decoration: const InputDecoration(
                    hintText: 'Reason for cancellation...',
                    hintStyle: TextStyle(
                        color: AppColors.placeholder, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(12),
                  ),
                ),
              ),
              if (hasError)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Please write a reason.',
                      style: TextStyle(
                          color: Colors.redAccent, fontSize: 12)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Back',
                  style: TextStyle(color: AppColors.textGray)),
            ),
            TextButton(
              onPressed: () async {
                if (reasonCtrl.text.trim().isEmpty) {
                  setDialogState(() => hasError = true);
                  return;
                }
                Navigator.pop(ctx);
                await FirebaseFirestore.instance
                    .collection('bookings')
                    .doc(docId)
                    .update({
                  'status': 'cancelled',
                  'ownerNote': reasonCtrl.text.trim(),
                });
                final customerId = data['customerId'] as String?;
                if (customerId != null) {
                  final ownerDoc = await FirebaseFirestore.instance
                      .collection('owners')
                      .doc(_uid)
                      .get();
                  final ownerData = ownerDoc.data() ?? {};
                  final truckName = ownerData['foodTruckName'] as String? ?? '';
                  final truckPhotoUrl = ownerData['photoUrl'] as String? ?? '';
                  await CustomerNotif.send(
                    customerId,
                    type: 'booking_cancelled',
                    title: 'Booking Cancelled',
                    body: 'Your booking for ${data['eventName'] ?? 'your event'} with $truckName was cancelled by the owner. Reason: ${reasonCtrl.text.trim()}',
                    bookingId: docId,
                    ownerId: _uid,
                    truckName: truckName,
                    truckPhotoUrl: truckPhotoUrl,
                  );
                }
              },
              child: const Text('Confirm Cancel',
                  style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_today_outlined,
              size: 64, color: AppColors.inputBorder),
          const SizedBox(height: 16),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 15, color: AppColors.textGray, height: 1.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Bookings',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.titleDark),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.sageDark,
          labelColor: AppColors.sageDark,
          unselectedLabelColor: AppColors.textGray,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          tabs: const [
            Tab(text: 'Manage Bookings'),
            Tab(text: 'View Bookings'),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _allBookingsStream,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.sageDark));
          }

          final allDocs = snap.data?.docs ?? [];
          allDocs.sort((a, b) {
            final aTime = (a.data() as Map)['createdAt'] as Timestamp?;
            final bTime = (b.data() as Map)['createdAt'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });

          final pending = allDocs
              .where((d) => (d.data() as Map)['status'] == 'pending')
              .toList();
          final others = allDocs
              .where((d) => (d.data() as Map)['status'] != 'pending')
              .toList();

          return TabBarView(
            controller: _tabController,
            children: [
              // ── Manage Bookings (pending) ──────────────────────────
              pending.isEmpty
                  ? _emptyState(
                      'No pending bookings.\nNew requests from customers will appear here.')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      itemCount: pending.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final doc = pending[i];
                        final data = doc.data() as Map<String, dynamic>;
                        return _BookingCard(
                          docId: doc.id,
                          data: data,
                          onAccept: () =>
                              _showActionDialog(doc.id, 'accepted', data),
                          onDecline: () =>
                              _showActionDialog(doc.id, 'declined', data),
                          onReminder: null,
                          onCancel: null,
                        );
                      },
                    ),

              // ── View Bookings (accepted / declined) ────────────────
              others.isEmpty
                  ? _emptyState(
                      'No bookings yet.\nAccepted and declined bookings will appear here.')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      itemCount: others.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final doc = others[i];
                        final data = doc.data() as Map<String, dynamic>;
                        final bookingStatus = data['status'] as String? ?? '';
                        final isPaid = data['paymentStatus'] == 'paid';
                        final isAwaitingPayment =
                            data['paymentStatus'] == 'awaiting_payment' &&
                            bookingStatus == 'accepted';
                        return _BookingCard(
                          docId: doc.id,
                          data: data,
                          onAccept: null,
                          onDecline: null,
                          onReminder: isPaid
                              ? () => _showReminderDialog(context, doc.id, data)
                              : null,
                          onCancel: isAwaitingPayment
                              ? () => _showCancelDialog(doc.id, data)
                              : null,
                        );
                      },
                    ),
            ],
          );
        },
      ),
    );
  }
}

// ── Booking Card ──────────────────────────────────────────────────────────────

class _BookingCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onReminder;
  final VoidCallback? onCancel;

  const _BookingCard({
    required this.docId,
    required this.data,
    required this.onAccept,
    required this.onDecline,
    required this.onReminder,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'pending';
    final paymentStatus = data['paymentStatus'] as String?;
    final clientName = data['clientName'] as String? ?? 'Customer';
    final clientPhone = data['clientPhone'] as String? ?? '';
    final eventName = data['eventName'] as String? ?? '';
    final date = data['date'] as String? ?? '';
    final time = data['time'] as String? ?? '';
    final location = data['location'] as String? ?? '';
    final guestCount = data['guestCount'] as int? ?? 0;
    final notes = data['notes'] as String? ?? '';
    final ownerNote = data['ownerNote'] as String? ?? '';
    final estimatedPrice = data['estimatedPrice'] as int?;

    final initials = clientName.trim().isNotEmpty
        ? clientName.trim().split(' ').map((e) => e[0]).take(2).join().toUpperCase()
        : '?';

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
          // ── Customer avatar + name + event type + status ──────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor:
                    AppColors.sageDark.withValues(alpha: 0.15),
                child: Text(initials,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.sageDark)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clientName.isNotEmpty
                          ? clientName[0].toUpperCase() + clientName.substring(1)
                          : clientName,
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.titleDark),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _StatusBadge(status: status),
                  if (status == 'accepted' && paymentStatus != null) ...[
                    const SizedBox(height: 4),
                    _PaymentBadge(paymentStatus: paymentStatus),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: AppColors.divider, height: 1),
          const SizedBox(height: 10),

          // ── Details ───────────────────────────────────────────────
          if (eventName.isNotEmpty || onReminder != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (eventName.isNotEmpty)
                  Text(eventName,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.titleDark)),
                if (onReminder != null)
                  GestureDetector(
                    onTap: onReminder,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE8B83A)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.notifications_outlined,
                              size: 14, color: Color(0xFFE8B83A)),
                          SizedBox(width: 4),
                          Text('Set Reminder',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFE8B83A))),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          _infoRow(Icons.calendar_today_outlined, '$date  •  $time'),
          const SizedBox(height: 5),
          _infoRow(Icons.location_on_outlined, location),
          const SizedBox(height: 5),
          _infoRow(Icons.group_outlined, '$guestCount Guests'),
          if (clientPhone.isNotEmpty) ...[
            const SizedBox(height: 5),
            _infoRow(Icons.phone_outlined, clientPhone),
          ],
          if (estimatedPrice != null) ...[
            const SizedBox(height: 5),
            _infoRow(Icons.payments_outlined, 'SAR $estimatedPrice (estimated)'),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Customer Note:',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.titleDark)),
            const SizedBox(height: 2),
            Text(notes,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textGray, height: 1.4)),
          ],
          if (ownerNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Your Note:',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.titleDark)),
            const SizedBox(height: 2),
            Text(ownerNote,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textGray, height: 1.4)),
          ],

          // ── Accept / Decline / Cancel actions ─────────────────────
          if (onAccept != null || onDecline != null || onCancel != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (onAccept != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: _ActionButton(
                        label: 'Accept',
                        color: AppColors.green,
                        onTap: onAccept!),
                  ),
                if (onDecline != null)
                  _ActionButton(
                      label: 'Decline',
                      color: Colors.redAccent,
                      onTap: onDecline!),
                if (onCancel != null)
                  _ActionButton(
                      label: 'Cancel Booking',
                      color: const Color(0xFFE87B9A),
                      onTap: onCancel!),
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
              style:
                  const TextStyle(fontSize: 13, color: AppColors.textGray)),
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
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

// ── Payment badge ─────────────────────────────────────────────────────────────

class _PaymentBadge extends StatelessWidget {
  final String paymentStatus;
  const _PaymentBadge({required this.paymentStatus});

  @override
  Widget build(BuildContext context) {
    final isPaid = paymentStatus == 'paid';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isPaid
            ? const Color(0xFFE6F4EC)
            : const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        isPaid ? 'Paid' : 'Awaiting Payment',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isPaid ? const Color(0xFF2E7D4F) : const Color(0xFFE87B3A),
        ),
      ),
    );
  }
}

// ── Action button ─────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
        child: Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
      ),
    );
  }
}
