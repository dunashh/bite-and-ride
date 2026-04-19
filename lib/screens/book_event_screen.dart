import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_colors.dart';
import '../services/owner_notifications.dart';
import '../services/local_notifications.dart';
import 'location_picker_screen.dart';

class BookEventScreen extends StatefulWidget {
  final String restaurantName;
  final String ownerId;

  const BookEventScreen({
    super.key,
    required this.restaurantName,
    required this.ownerId,
  });

  @override
  State<BookEventScreen> createState() => _BookEventScreenState();
}

class _BookEventScreenState extends State<BookEventScreen> {
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _eventTypeController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  LatLng? _pickedLocation;
  String _pickedAddress = '';
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  int _guestCount = 10;
  bool _isSubmitting = false;
  bool _submitted = false;
  Set<String> _bookedDates = {};

  static const Color _orange = Color(0xFFE87B3A);

  @override
  void initState() {
    super.initState();
    _loadBookedDates();
  }

  Future<void> _loadBookedDates() async {
    final snap = await FirebaseFirestore.instance
        .collection('bookings')
        .where('ownerId', isEqualTo: widget.ownerId)
        .where('status', isEqualTo: 'accepted')
        .get();
    if (mounted) {
      setState(() {
        _bookedDates = snap.docs
            .map((d) => d.data()['date'] as String? ?? '')
            .where((d) => d.isNotEmpty)
            .toSet();
      });
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _eventTypeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  double get _durationHours {
    if (_startTime == null || _endTime == null) return 0;
    int start = _startTime!.hour * 60 + _startTime!.minute;
    int end = _endTime!.hour * 60 + _endTime!.minute;
    if (end <= start) end += 24 * 60; // handles overnight e.g. 10pm - 2am
    return (end - start) / 60.0;
  }

  int get _estimatedPrice => (_guestCount * 25 * _durationHours).round();

  bool get _timeValid => _startTime != null && _endTime != null && _durationHours >= 2;

  DateTime get _firstAvailableDate {
    DateTime date = DateTime.now();
    while (_bookedDates.contains(
        '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}')) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  Future<void> _submitBooking() async {
    setState(() => _submitted = true);

    if (_dateController.text.isEmpty ||
        _startTime == null ||
        _endTime == null ||
        !_timeValid ||
        _eventTypeController.text.trim().isEmpty ||
        _pickedAddress.isEmpty) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;
      final clientDoc = await FirebaseFirestore.instance
          .collection('customers')
          .doc(user.uid)
          .get();
      final clientName = clientDoc.data()?['name'] ?? user.email ?? 'Customer';
      final clientPhone = clientDoc.data()?['phone'] ?? '';

      final ownerDoc = await FirebaseFirestore.instance
          .collection('owners')
          .doc(widget.ownerId)
          .get();
      final truckPhotoUrl = ownerDoc.data()?['photoUrl'] ?? '';

      final bookingRef = await FirebaseFirestore.instance.collection('bookings').add({
        'ownerId': widget.ownerId,
        'customerId': user.uid,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'truckName': widget.restaurantName,
        'truckPhotoUrl': truckPhotoUrl,
        'eventName': _eventTypeController.text.trim(),
        'date': _dateController.text,
        'time': '${_formatTime(_startTime!)} - ${_formatTime(_endTime!)}',
        'location': _pickedAddress,
        'guestCount': _guestCount,
        'durationHours': _durationHours,
        'estimatedPrice': _estimatedPrice,
        'notes': _notesController.text.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await OwnerNotif.send(
        widget.ownerId,
        type: 'booking_request',
        title: 'New Booking Request',
        body: '$clientName requested to book your truck for a ${_eventTypeController.text.trim()} on ${_dateController.text}.',
        bookingId: bookingRef.id,
      );

      // Schedule local device notification one day before event at 9 AM
      final dateParts = _dateController.text.split('/');
      if (dateParts.length == 3) {
        final eventDate = DateTime(
          int.parse(dateParts[0]), // year
          int.parse(dateParts[1]), // month
          int.parse(dateParts[2]), // day
        );
        final reminderDate = eventDate.subtract(const Duration(days: 1));
        final scheduledDate = DateTime(
            reminderDate.year, reminderDate.month, reminderDate.day, 9, 0);
        if (scheduledDate.isAfter(DateTime.now())) {
          await LocalNotifService.scheduleReminder(
            id: bookingRef.id,
            title: 'Reminder: ${widget.restaurantName} tomorrow!',
            body: '${_eventTypeController.text.trim()} on ${_dateController.text}',
            scheduledDate: scheduledDate,
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Booking request submitted!'),
            backgroundColor: AppColors.sageDark,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit booking: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Back button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Icon(Icons.arrow_back, color: AppColors.titleDark),
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Row(
                        children: [
                          Icon(Icons.calendar_today_outlined,
                              color: _orange, size: 26),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Book ${widget.restaurantName} for an event!',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.titleDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Event Date
                      _buildLabel('Event Date:'),
                      _buildFieldRow(
                        child: GestureDetector(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _firstAvailableDate,
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                              selectableDayPredicate: (day) {
                                final dateStr =
                                    '${day.year}/${day.month.toString().padLeft(2, '0')}/${day.day.toString().padLeft(2, '0')}';
                                return !_bookedDates.contains(dateStr);
                              },
                              builder: (ctx, child) => Theme(
                                data: Theme.of(ctx).copyWith(
                                  colorScheme: ColorScheme.light(
                                      primary: AppColors.sageDark),
                                ),
                                child: child!,
                              ),
                            );
                            if (picked != null) {
                              setState(() {
                                _dateController.text =
                                    '${picked.year}/${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}';
                              });
                            }
                          },
                          child: AbsorbPointer(
                            child: TextField(
                              controller: _dateController,
                              decoration: _fieldDecoration(hint: 'yyyy/mm/dd'),
                            ),
                          ),
                        ),
                        icon: Icons.calendar_month_outlined,
                      ),
                      if (_submitted && _dateController.text.isEmpty)
                        _errorText('Please select an event date.'),
                      const SizedBox(height: 14),

                      // Event Time
                      _buildLabel('Event Time:'),
                      const Text('Minimum 2 hours',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textGray)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: _timePicker(
                              label: 'Start Time',
                              time: _startTime,
                              onTap: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: const TimeOfDay(hour: 18, minute: 0),
                                  builder: (ctx, child) => Theme(
                                    data: Theme.of(ctx).copyWith(
                                      colorScheme: ColorScheme.light(
                                          primary: AppColors.sageDark),
                                    ),
                                    child: child!,
                                  ),
                                );
                                if (picked != null) {
                                  setState(() => _startTime = picked);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _timePicker(
                              label: 'End Time',
                              time: _endTime,
                              onTap: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: const TimeOfDay(hour: 21, minute: 0),
                                  builder: (ctx, child) => Theme(
                                    data: Theme.of(ctx).copyWith(
                                      colorScheme: ColorScheme.light(
                                          primary: AppColors.sageDark),
                                    ),
                                    child: child!,
                                  ),
                                );
                                if (picked != null) {
                                  setState(() => _endTime = picked);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      if (_submitted && (_startTime == null || _endTime == null))
                        _errorText('Please select start and end time.'),
                      if (_submitted && _startTime != null && _endTime != null && !_timeValid)
                        _errorText('Event must be at least 2 hours.'),
                      if (_startTime != null && _endTime != null && _timeValid)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Duration: ${_durationHours % 1 == 0 ? _durationHours.toInt() : _durationHours.toStringAsFixed(1)} hours',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.sageDark),
                          ),
                        ),
                      const SizedBox(height: 14),

                      // Event Type
                      _buildLabel('Event Type:'),
                      _buildFieldRow(
                        child: TextField(
                          controller: _eventTypeController,
                          decoration:
                              _fieldDecoration(hint: 'e.g. Birthday party'),
                        ),
                        icon: Icons.celebration_outlined,
                      ),
                      if (_submitted && _eventTypeController.text.trim().isEmpty)
                        _errorText('Please enter the event type.'),
                      const SizedBox(height: 14),

                      // Guest Count
                      _buildLabel('Guest Count:'),
                      const Text('Minimum 10 guests',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textGray)),
                      const SizedBox(height: 6),
                      _buildFieldRow(
                        child: Container(
                          decoration: _boxDecoration(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$_guestCount',
                                  style: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.titleDark),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _guestCount++),
                                    child: Icon(Icons.arrow_drop_up,
                                        color: _orange, size: 22),
                                  ),
                                  GestureDetector(
                                    onTap: () => setState(() {
                                      if (_guestCount > 10) _guestCount--;
                                    }),
                                    child: Icon(Icons.arrow_drop_down,
                                        color: _orange, size: 22),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        icon: Icons.group_outlined,
                      ),
                      const SizedBox(height: 14),

                      // Event Location
                      _buildLabel('Event Location:'),
                      GestureDetector(
                        onTap: () async {
                          final result =
                              await Navigator.push<LocationPickerResult>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LocationPickerScreen(
                                  initialLocation: _pickedLocation),
                            ),
                          );
                          if (result != null && mounted) {
                            setState(() {
                              _pickedLocation = result.location;
                              _pickedAddress = result.address;
                            });
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: _pickedAddress.isNotEmpty
                                ? AppColors.sageDark.withValues(alpha: 0.08)
                                : AppColors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _submitted && _pickedAddress.isEmpty
                                  ? Colors.redAccent
                                  : _pickedAddress.isNotEmpty
                                      ? AppColors.sageDark
                                      : AppColors.inputBorder,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _pickedAddress.isNotEmpty
                                    ? Icons.location_on
                                    : Icons.add_location_alt_outlined,
                                color: _pickedAddress.isNotEmpty
                                    ? AppColors.sageDark
                                    : AppColors.iconGray,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _pickedAddress.isNotEmpty
                                      ? _pickedAddress
                                      : 'Pin event location on map',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: _pickedAddress.isNotEmpty
                                        ? AppColors.sageDark
                                        : AppColors.textGray,
                                    fontWeight: _pickedAddress.isNotEmpty
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              Icon(Icons.chevron_right,
                                  color: AppColors.iconGray, size: 18),
                            ],
                          ),
                        ),
                      ),
                      if (_submitted && _pickedAddress.isEmpty)
                        _errorText('Please pin the event location.'),
                      const SizedBox(height: 14),

                      // Additional Notes (optional)
                      _buildLabel('Additional Notes: (optional)'),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              decoration: _boxDecoration(),
                              child: TextField(
                                controller: _notesController,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  hintText: '...',
                                  hintStyle: TextStyle(
                                      color: AppColors.placeholder,
                                      fontSize: 14),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.all(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Icon(Icons.edit_note_outlined,
                                color: _orange, size: 26),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Estimated Price
                      if (_timeValid && _guestCount >= 10)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.sageDark.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.sageDark.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Estimated Price',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.titleDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'SAR $_estimatedPrice',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.sageDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$_guestCount guests × ${_durationHours % 1 == 0 ? _durationHours.toInt() : _durationHours.toStringAsFixed(1)} hrs × SAR 25/guest',
                                style: TextStyle(
                                    fontSize: 11, color: AppColors.textGray),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Submit button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: GestureDetector(
                onTap: _isSubmitting ? null : _submitBooking,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.07),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _isSubmitting
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFFE87B3A)))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Submit Booking Request',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: _orange,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.check, color: _orange, size: 18),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timePicker({
    required String label,
    required TimeOfDay? time,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: time != null
              ? AppColors.sageDark.withValues(alpha: 0.08)
              : AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: time != null ? AppColors.sageDark : AppColors.inputBorder,
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.access_time,
                size: 16,
                color: time != null ? AppColors.sageDark : AppColors.iconGray),
            const SizedBox(width: 8),
            Text(
              time != null ? _formatTime(time) : label,
              style: TextStyle(
                fontSize: 13,
                color: time != null ? AppColors.sageDark : AppColors.textGray,
                fontWeight:
                    time != null ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorText(String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(message,
          style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.labelDark,
        ),
      ),
    );
  }

  Widget _buildFieldRow({required Widget child, IconData? icon}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: child),
        if (icon != null) ...[
          const SizedBox(width: 10),
          Icon(icon, color: _orange, size: 24),
        ],
      ],
    );
  }

  InputDecoration _fieldDecoration({required String hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.placeholder, fontSize: 14),
      filled: true,
      fillColor: AppColors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.inputBorder, width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.inputBorder, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.sageDark, width: 1.5),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    );
  }

  BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.inputBorder, width: 1.2),
    );
  }
}
