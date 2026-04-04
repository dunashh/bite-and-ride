import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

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
  final TextEditingController _timeController =
      TextEditingController(text: '6:00pm - 9:00pm');
  final TextEditingController _eventTypeController =
      TextEditingController(text: 'Birthday party');
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  int _guestCount = 10;
  bool _isSubmitting = false;

  static const Color _orange = Color(0xFFE87B3A);

  @override
  void dispose() {
    _dateController.dispose();
    _timeController.dispose();
    _eventTypeController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitBooking() async {
    if (_dateController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select an event date.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
    if (_locationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter an event location.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;
      final clientName =
          user.displayName?.isNotEmpty == true ? user.displayName! : user.email ?? 'Customer';

      await FirebaseFirestore.instance.collection('bookings').add({
        'ownerId': widget.ownerId,
        'customerId': user.uid,
        'clientName': clientName,
        'truckName': widget.restaurantName,
        'eventName': _eventTypeController.text.trim(),
        'date': _dateController.text,
        'time': _timeController.text.trim(),
        'location': _locationController.text.trim(),
        'guestCount': _guestCount,
        'notes': _notesController.text.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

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
            // Back button row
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
                              initialDate: DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now()
                                  .add(const Duration(days: 365)),
                              builder: (ctx, child) => Theme(
                                data: Theme.of(ctx).copyWith(
                                  colorScheme: ColorScheme.light(
                                    primary: AppColors.sageDark,
                                  ),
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
                              decoration:
                                  _fieldDecoration(hint: 'yyyy/mm/dd'),
                            ),
                          ),
                        ),
                        icon: Icons.calendar_month_outlined,
                      ),
                      const SizedBox(height: 14),

                      // Event Time
                      _buildLabel('Event Time:'),
                      _buildFieldRow(
                        child: TextField(
                          controller: _timeController,
                          decoration:
                              _fieldDecoration(hint: '6:00pm - 9:00pm'),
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
                      const SizedBox(height: 14),

                      // Guest Count
                      _buildLabel('Guest Count:'),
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
                                    color: AppColors.titleDark,
                                  ),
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
                                      if (_guestCount > 1) _guestCount--;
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
                      _buildFieldRow(
                        child: TextField(
                          controller: _locationController,
                          decoration: _fieldDecoration(
                              hint: 'Enter event location'),
                        ),
                        icon: Icons.location_on_outlined,
                      ),
                      const SizedBox(height: 14),

                      // Additional Notes
                      _buildLabel('Additional Notes:'),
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
                                    fontSize: 14,
                                  ),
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
