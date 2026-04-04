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

  final List<_Booking> _accepted = [
    _Booking(
      clientName: 'Sara Al-Rashidi',
      eventName: 'Birthday Party',
      date: 'Dec 15, 2025',
      time: '6:00 PM',
      location: 'Al Olaya, Riyadh',
      status: 'Accepted',
    ),
    _Booking(
      clientName: 'Khalid Mansoor',
      eventName: 'Corporate Lunch',
      date: 'Dec 18, 2025',
      time: '12:00 PM',
      location: 'King Fahd Road',
      status: 'Accepted',
    ),
  ];

  final List<_Booking> _pending = [
    _Booking(
      clientName: 'Lina Yousef',
      eventName: 'Wedding Reception',
      date: 'Dec 22, 2025',
      time: '7:00 PM',
      location: 'Diplomatic Quarter',
      status: 'Pending',
    ),
    _Booking(
      clientName: 'Omar Alharbi',
      eventName: 'School Event',
      date: 'Jan 5, 2026',
      time: '10:00 AM',
      location: 'Al Malaz, Riyadh',
      status: 'Pending',
    ),
  ];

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

  void _showReminderDialog(_Booking booking) {
    final noteCtrl = TextEditingController();
    String selectedDate = booking.date;
    String selectedTime = booking.time;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
                booking.eventName,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.textGray),
              ),
              const SizedBox(height: 16),
              _infoRow(Icons.calendar_today_outlined, 'Date', selectedDate),
              const SizedBox(height: 10),
              _infoRow(Icons.access_time_outlined, 'Time', selectedTime),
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
            style: const TextStyle(
                fontSize: 13, color: AppColors.textGray)),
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
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 14),
          tabs: const [
            Tab(text: 'Manage Bookings'),
            Tab(text: 'New Bookings'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── Manage Bookings ────────────────────────────────────────
          _accepted.isEmpty
              ? const Center(
                  child: Text('No accepted bookings.',
                      style: TextStyle(color: AppColors.textGray)))
              : ListView.separated(
                  padding:
                      const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  itemCount: _accepted.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: 10),
                  itemBuilder: (_, i) => _BookingCard(
                    booking: _accepted[i],
                    actions: [
                      _BookingActionButton(
                        label: 'Set Reminder',
                        color: AppColors.sageDark,
                        onTap: () =>
                            _showReminderDialog(_accepted[i]),
                      ),
                    ],
                  ),
                ),

          // ── New Bookings ───────────────────────────────────────────
          _pending.isEmpty
              ? const Center(
                  child: Text('No pending requests.',
                      style: TextStyle(color: AppColors.textGray)))
              : ListView.separated(
                  padding:
                      const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  itemCount: _pending.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: 10),
                  itemBuilder: (_, i) => _BookingCard(
                    booking: _pending[i],
                    actions: [
                      _BookingActionButton(
                        label: 'Accept',
                        color: AppColors.green,
                        onTap: () {
                          setState(() {
                            final b = _pending.removeAt(i);
                            _accepted.add(b.copyWith(status: 'Accepted'));
                          });
                        },
                      ),
                      _BookingActionButton(
                        label: 'Decline',
                        color: Colors.red,
                        onTap: () {
                          setState(() => _pending.removeAt(i));
                        },
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }
}

// ── Booking Card ──────────────────────────────────────────────────────────────

class _BookingCard extends StatelessWidget {
  final _Booking booking;
  final List<Widget> actions;

  const _BookingCard({required this.booking, required this.actions});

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                booking.eventName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleDark,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: booking.status == 'Accepted'
                      ? AppColors.greenLight
                      : AppColors.blueLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  booking.status,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: booking.status == 'Accepted'
                        ? AppColors.green
                        : AppColors.blue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _row(Icons.person_outline, booking.clientName),
          const SizedBox(height: 4),
          _row(Icons.calendar_today_outlined,
              '${booking.date} at ${booking.time}'),
          const SizedBox(height: 4),
          _row(Icons.location_on_outlined, booking.location),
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
        Text(text,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textGray)),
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
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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

// ── Data model ────────────────────────────────────────────────────────────────

class _Booking {
  final String clientName;
  final String eventName;
  final String date;
  final String time;
  final String location;
  final String status;

  const _Booking({
    required this.clientName,
    required this.eventName,
    required this.date,
    required this.time,
    required this.location,
    required this.status,
  });

  _Booking copyWith({String? status}) => _Booking(
        clientName: clientName,
        eventName: eventName,
        date: date,
        time: time,
        location: location,
        status: status ?? this.status,
      );
}
