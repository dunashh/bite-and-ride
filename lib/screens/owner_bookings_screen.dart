import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class OwnerBookingsScreen extends StatefulWidget {
  const OwnerBookingsScreen({super.key});

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot> _bookingsStream(String status) {
    return FirebaseFirestore.instance
        .collection('bookings')
        .where('ownerId', isEqualTo: _uid)
        .where('status', isEqualTo: status)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> _updateStatus(String docId, String status) async {
    await FirebaseFirestore.instance
        .collection('bookings')
        .doc(docId)
        .update({'status': status});
  }

  void _showReminderDialog(Map<String, dynamic> data) {
    final noteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Set Reminder',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                data['eventName'] ?? '',
                style: const TextStyle(fontSize: 14, color: AppColors.textGray),
              ),
              const SizedBox(height: 16),
              _infoRow(Icons.calendar_today_outlined, 'Date',
                  data['date'] ?? ''),
              const SizedBox(height: 10),
              _infoRow(
                  Icons.access_time_outlined, 'Time', data['time'] ?? ''),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.titleDark),
                decoration: InputDecoration(
                  hintText: 'Add a note...',
                  hintStyle: const TextStyle(
                      color: AppColors.placeholder, fontSize: 14),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.inputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                        color: AppColors.sageDark, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Reminder set successfully!')),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.sageDark,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Set Reminder',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.sageDark),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(fontSize: 13, color: AppColors.textGray)),
        const SizedBox(width: 6),
        Text(value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.titleDark,
            )),
      ],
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
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15, color: AppColors.textGray, height: 1.5),
          ),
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
            color: AppColors.titleDark,
          ),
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
            Tab(text: 'New Bookings'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── Manage Bookings (accepted) ─────────────────────────────
          StreamBuilder<QuerySnapshot>(
            stream: _bookingsStream('accepted'),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.sageDark));
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return _emptyState(
                    'No accepted bookings yet.\nBookings from customers will appear here.');
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                itemCount: docs.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final data =
                      docs[i].data() as Map<String, dynamic>;
                  return _BookingCard(
                    data: data,
                    actions: [
                      _BookingActionButton(
                        label: 'Set Reminder',
                        color: AppColors.sageDark,
                        onTap: () => _showReminderDialog(data),
                      ),
                      _BookingActionButton(
                        label: 'Decline',
                        color: Colors.red,
                        onTap: () =>
                            _updateStatus(docs[i].id, 'declined'),
                      ),
                    ],
                  );
                },
              );
            },
          ),

          // ── New Bookings (pending) ─────────────────────────────────
          StreamBuilder<QuerySnapshot>(
            stream: _bookingsStream('pending'),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.sageDark));
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return _emptyState(
                    'No new booking requests yet.\nWhen customers book your truck, requests will appear here.');
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                itemCount: docs.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final data =
                      docs[i].data() as Map<String, dynamic>;
                  return _BookingCard(
                    data: data,
                    actions: [
                      _BookingActionButton(
                        label: 'Accept',
                        color: AppColors.green,
                        onTap: () =>
                            _updateStatus(docs[i].id, 'accepted'),
                      ),
                      _BookingActionButton(
                        label: 'Decline',
                        color: Colors.red,
                        onTap: () =>
                            _updateStatus(docs[i].id, 'declined'),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Booking Card ──────────────────────────────────────────────────────────────

class _BookingCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final List<Widget> actions;

  const _BookingCard({required this.data, required this.actions});

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'pending';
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  data['eventName'] ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: status == 'accepted'
                      ? AppColors.greenLight
                      : AppColors.blueLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status[0].toUpperCase() + status.substring(1),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: status == 'accepted'
                        ? AppColors.green
                        : AppColors.blue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _row(Icons.person_outline, data['clientName'] ?? ''),
          const SizedBox(height: 4),
          _row(Icons.calendar_today_outlined,
              '${data['date'] ?? ''} at ${data['time'] ?? ''}'),
          const SizedBox(height: 4),
          _row(Icons.location_on_outlined, data['location'] ?? ''),
          const SizedBox(height: 14),
          Row(
            children: actions
                .map((a) => Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: a,
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.iconGray),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textGray)),
        ),
      ],
    );
  }
}

// ── Action button ─────────────────────────────────────────────────────────────

class _BookingActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _BookingActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
