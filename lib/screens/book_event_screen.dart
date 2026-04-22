import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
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

  Widget _renderBoldText(String text) {
    final spans = <TextSpan>[];
    final parts = text.split('**');
    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      spans.add(TextSpan(
        text: parts[i],
        style: TextStyle(
          fontSize: 13,
          color: AppColors.titleDark,
          height: 1.6,
          fontWeight: i.isOdd ? FontWeight.w700 : FontWeight.normal,
        ),
      ));
    }
    return RichText(text: TextSpan(children: spans));
  }

  Future<void> _showAiAssistant() async {
    final inputCtrl = TextEditingController();
    final scrollCtrl = ScrollController();
    final List<Map<String, String>> messages = [];
    bool loading = false;

    // Fetch menu items
    List<Map<String, dynamic>> menuItems = [];
    try {
      final snap = await FirebaseFirestore.instance
          .collection('owners')
          .doc(widget.ownerId)
          .collection('menu')
          .get();
      menuItems = snap.docs.map((d) => d.data()).toList();
    } catch (_) {}

    if (!mounted) return;

    // Build system context once — reused in every message
    final menuText = menuItems.isEmpty
        ? 'No menu items available.'
        : menuItems
            .map((item) =>
                '- ${item['name']} (${item['category'] ?? 'General'}) — SAR ${item['price']}')
            .join('\n');
    final eventType = _eventTypeController.text.trim();
    final eventDate = _dateController.text;
    final startTime = _startTime != null ? _formatTime(_startTime!) : '';
    final endTime = _endTime != null ? _formatTime(_endTime!) : '';
    final systemContext =
        'You are a helpful food event assistant for a food truck called "${widget.restaurantName}".\n\n'
        'The food truck\'s menu:\n$menuText\n\n'
        'Event details:\n'
        '- Event type: ${eventType.isNotEmpty ? eventType : "Not specified"}\n'
        '- Date: ${eventDate.isNotEmpty ? eventDate : "Not specified"}\n'
        '- Time: ${startTime.isNotEmpty ? "$startTime – $endTime" : "Not specified"}\n'
        '- Location: ${_pickedAddress.isNotEmpty ? _pickedAddress : "Not specified"}\n'
        '- Number of guests: $_guestCount\n\n'
        'Answer questions based only on the menu and event details above. '
        'Be friendly and concise. Keep each reply under 120 words.';

    // Start a chat session so the AI remembers previous messages
    final chat = FirebaseAI.googleAI()
        .generativeModel(model: 'gemini-2.5-flash')
        .startChat(history: [
      Content.text(systemContext),
    ]);

    void scrollToBottom() {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (scrollCtrl.hasClients) {
          scrollCtrl.animateTo(
            scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            Future<void> sendMessage() async {
              final query = inputCtrl.text.trim();
              if (query.isEmpty || loading) return;

              setSheet(() {
                messages.add({'role': 'user', 'text': query});
                loading = true;
              });
              inputCtrl.clear();
              scrollToBottom();

              try {
                final response = await chat.sendMessage(Content.text(query));
                setSheet(() {
                  messages.add({
                    'role': 'ai',
                    'text': response.text ?? 'No response received.',
                  });
                  loading = false;
                });
                scrollToBottom();
              } catch (_) {
                setSheet(() {
                  messages.add({
                    'role': 'ai',
                    'text': 'Something went wrong. Please try again.',
                  });
                  loading = false;
                });
                scrollToBottom();
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                height: MediaQuery.of(ctx).size.height * 0.75,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    // Handle bar
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _orange.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.auto_awesome,
                                color: _orange, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AI Menu Assistant',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.titleDark,
                                ),
                              ),
                              Text(
                                'Ask anything about the menu',
                                style: TextStyle(
                                    fontSize: 11, color: AppColors.textGray),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    // Messages
                    Expanded(
                      child: messages.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.chat_bubble_outline,
                                      size: 40,
                                      color: Colors.grey[300]),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Ask about the menu!\ne.g. "What\'s good for kids?"',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textGray),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              controller: scrollCtrl,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              itemCount:
                                  messages.length + (loading ? 1 : 0),
                              itemBuilder: (_, i) {
                                if (i == messages.length && loading) {
                                  return Align(
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      margin: const EdgeInsets.only(
                                          top: 8, bottom: 4),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: AppColors.sageDark
                                            .withValues(alpha: 0.08),
                                        borderRadius:
                                            BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.sageDark,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text('Thinking...',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.sageDark)),
                                        ],
                                      ),
                                    ),
                                  );
                                }
                                final msg = messages[i];
                                final isUser = msg['role'] == 'user';
                                return Align(
                                  alignment: isUser
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                        vertical: 4),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 10),
                                    constraints: BoxConstraints(
                                      maxWidth: MediaQuery.of(ctx).size.width * 0.75,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isUser
                                          ? _orange
                                          : AppColors.sageDark
                                              .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(14),
                                        topRight: const Radius.circular(14),
                                        bottomLeft: Radius.circular(
                                            isUser ? 14 : 2),
                                        bottomRight: Radius.circular(
                                            isUser ? 2 : 14),
                                      ),
                                    ),
                                    child: isUser
                                        ? Text(
                                            msg['text']!,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Colors.white,
                                                height: 1.5),
                                          )
                                        : _renderBoldText(msg['text']!),
                                  ),
                                );
                              },
                            ),
                    ),
                    // Input row
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: AppColors.inputBorder,
                                    width: 1.2),
                              ),
                              child: TextField(
                                controller: inputCtrl,
                                maxLines: null,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => sendMessage(),
                                decoration: InputDecoration(
                                  hintText: 'Ask about the menu...',
                                  hintStyle: TextStyle(
                                      color: AppColors.placeholder,
                                      fontSize: 13),
                                  border: InputBorder.none,
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: sendMessage,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: loading
                                    ? Colors.grey[300]
                                    : _orange,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.send_rounded,
                                  color: Colors.white, size: 18),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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
                      const SizedBox(height: 14),

                      // AI Menu Assistant Banner
                      GestureDetector(
                        onTap: _showAiAssistant,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _orange.withValues(alpha: 0.08),
                                AppColors.sageDark.withValues(alpha: 0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _orange.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.auto_awesome,
                                  color: _orange, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'AI Menu Assistant',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.titleDark,
                                      ),
                                    ),
                                    Text(
                                      'Not sure what to order? Ask AI for suggestions based on your event.',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textGray),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right,
                                  color: _orange, size: 20),
                            ],
                          ),
                        ),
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
