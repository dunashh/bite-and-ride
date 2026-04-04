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

/// Reusable body content — used both as a pushed route (via [BookingHistoryScreen])
/// and as an embedded tab inside [CustomerHomeScreen].
class BookingHistoryContent extends StatelessWidget {
  const BookingHistoryContent({super.key});

  static const List<_Booking> _bookings = [
    _Booking(
      restaurantName: 'Slyce',
      logoPath: 'assets/images/slyce_logo_new.png',
      status: _BookingStatus.pending,
      date: 'December 15, 2026',
      time: '6:00 PM - 9:00 PM',
      location: 'Khalid Ibn Al Walid Street, Al Hamra, Riyadh',
      eventType: 'Birthday party',
      guestCount: 50,
      notes:
          'Birthday party for 50 guests. Needs a variety of pizza options. Allergy awareness for nuts.',
      price: 450,
    ),
    _Booking(
      restaurantName: 'LOS TACOS',
      logoPath: 'assets/images/taco_logo_new.png',
      status: _BookingStatus.accepted,
      date: 'October 28, 2026',
      time: '7:30 PM - 10:00 PM',
      location: 'Al Wadi Street, Al Aqiq, Riyadh',
      eventType: 'Promotion Party',
      guestCount: 40,
      notes:
          'A corporate party will be at the 1st floor of NewTech corporate.',
      price: 400,
      showPayment: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding:
              const EdgeInsets.fromLTRB(20, 20, 20, 6),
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
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textGray,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Booking list
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: _bookings.length,
            separatorBuilder: (_, index) =>
                const SizedBox(height: 14),
            itemBuilder: (_, index) =>
                _BookingCard(booking: _bookings[index]),
          ),
        ),
      ],
    );
  }
}

// ── Booking card ──────────────────────────────────────────────────────────────

class _BookingCard extends StatelessWidget {
  final _Booking booking;

  const _BookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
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
          // Restaurant name + status badge
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  booking.logoPath,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  booking.restaurantName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
              ),
              _StatusBadge(status: booking.status),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: AppColors.divider, height: 1),
          const SizedBox(height: 10),

          // Date & time
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 14, color: AppColors.iconGray),
              const SizedBox(width: 6),
              Text(
                '${booking.date}  •  ${booking.time}',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textGray),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Location
          Row(
            children: [
              Icon(Icons.location_on_outlined,
                  size: 14, color: AppColors.iconGray),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.location,
                  style: TextStyle(
                      fontSize: 12, color: AppColors.textGray),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Event type + guest count
          Row(
            children: [
              Icon(Icons.celebration_outlined,
                  size: 14, color: AppColors.iconGray),
              const SizedBox(width: 6),
              Text(
                booking.eventType,
                style: TextStyle(
                    fontSize: 12, color: AppColors.textGray),
              ),
              const SizedBox(width: 16),
              Icon(Icons.group_outlined,
                  size: 14, color: AppColors.iconGray),
              const SizedBox(width: 6),
              Text(
                '${booking.guestCount} Guests',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textGray),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Notes
          Text(
            'Notes:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            booking.notes,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textGray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),

          // Price
          Row(
            children: [
              Text(
                'Price:',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleDark,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${booking.price} SAR',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleDark,
                ),
              ),
            ],
          ),

          // Payment icons (accepted bookings)
          if (booking.showPayment) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                _PaymentBadge(label: 'Apple Pay', icon: Icons.apple),
                const SizedBox(width: 8),
                _PaymentBadge(label: 'VISA', icon: Icons.credit_card),
                const SizedBox(width: 8),
                _PaymentBadge(
                    label: 'Mastercard',
                    icon: Icons.credit_card_outlined),
              ],
            ),
          ],
          const SizedBox(height: 12),

          // Cancel button
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      'Cancelled booking at ${booking.restaurantName}'),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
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
      ),
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final _BookingStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final isPending = status == _BookingStatus.pending;
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isPending
            ? const Color(0xFFF0F0F0)
            : const Color(0xFFE6F4EC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        isPending ? 'Pending' : 'Accepted',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isPending
              ? AppColors.textGray
              : const Color(0xFF2E7D4F),
        ),
      ),
    );
  }
}

// ── Payment badge ─────────────────────────────────────────────────────────────

class _PaymentBadge extends StatelessWidget {
  final String label;
  final IconData icon;

  const _PaymentBadge({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Data models ───────────────────────────────────────────────────────────────

enum _BookingStatus { pending, accepted }

class _Booking {
  final String restaurantName;
  final String logoPath;
  final _BookingStatus status;
  final String date;
  final String time;
  final String location;
  final String eventType;
  final int guestCount;
  final String notes;
  final int price;
  final bool showPayment;

  const _Booking({
    required this.restaurantName,
    required this.logoPath,
    required this.status,
    required this.date,
    required this.time,
    required this.location,
    required this.eventType,
    required this.guestCount,
    required this.notes,
    required this.price,
    this.showPayment = false,
  });
}
