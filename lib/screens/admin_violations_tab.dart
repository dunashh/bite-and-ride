import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AdminViolationsTab extends StatefulWidget {
  const AdminViolationsTab({super.key});

  @override
  State<AdminViolationsTab> createState() => _AdminViolationsTabState();
}

class _AdminViolationsTabState extends State<AdminViolationsTab> {
  final _db = FirebaseFirestore.instance;

  // form state
  Map<String, dynamic>? _selectedOwner; // {uid, fullName, email, foodTruckName}
  String? _selectedType;
  String? _selectedDuration; // only for Suspension
  final _descCtrl = TextEditingController();
  bool _submitting = false;
  bool _sent = false;

  final List<String> _suspensionDurations = [
    '1 Week',
    '2 Weeks',
    '1 Month',
    '3 Months',
    'Permanent',
  ];

  // loaded owners
  List<Map<String, dynamic>> _owners = [];
  bool _loadingOwners = true;

  final List<String> _types = [
    'Warning',
    'Content Violation',
    'Late Deliveries',
    'Fake Reviews',
    'Suspension',
  ];

  @override
  void initState() {
    super.initState();
    _loadOwners();
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadOwners() async {
    final snap = await _db.collection('owners').get();
    if (mounted) {
      setState(() {
        _owners = snap.docs.map((d) {
          final data = d.data();
          return {
            'uid':           d.id,
            'fullName':      data['fullName']      ?? 'Unknown',
            'email':         data['email']         ?? '',
            'foodTruckName': data['foodTruckName'] ?? '',
          };
        }).toList();
        _loadingOwners = false;
      });
    }
  }

  DateTime? _suspendedUntilDate(String duration) {
    final now = DateTime.now();
    switch (duration) {
      case '1 Week':   return now.add(const Duration(days: 7));
      case '2 Weeks':  return now.add(const Duration(days: 14));
      case '1 Month':  return DateTime(now.year, now.month + 1, now.day);
      case '3 Months': return DateTime(now.year, now.month + 3, now.day);
      case 'Permanent': return null;
      default: return null;
    }
  }

  Future<void> _submit() async {
    final owner    = _selectedOwner;
    final type     = _selectedType;
    final desc     = _descCtrl.text.trim();
    final duration = _selectedDuration;
    if (owner == null || type == null || desc.isEmpty) return;
    if (type == 'Suspension' && duration == null) return;

    setState(() => _submitting = true);

    final adminUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final now = Timestamp.now();

    // If suspension, update the owner doc
    if (type == 'Suspension') {
      final suspendedUntil = _suspendedUntilDate(duration!);
      await _db.collection('owners').doc(owner['uid'] as String).update({
        'isSuspended':     true,
        'suspensionReason': desc,
        'suspensionDuration': duration,
        if (suspendedUntil != null)
          'suspendedUntil': Timestamp.fromDate(suspendedUntil)
        else
          'suspendedUntil': null,
      });
    }

    await _db.collection('violations').add({
      'ownerId':        owner['uid'],
      'ownerName':      owner['fullName'],
      'ownerEmail':     owner['email'],
      'ownerTruckName': owner['foodTruckName'],
      'violationType':  type,
      'description':    desc,
      'issuedAt':       now,
      'issuedBy':       adminUid,
      'status':         'active',
      if (type == 'Suspension') 'suspensionDuration': duration,
    });

    await _db
        .collection('owner_notifications')
        .doc(owner['uid'] as String)
        .collection('items')
        .add({
      'type':          'violation',
      'title':         'Violation: $type',
      'body':          desc,
      'issuedAt':      now,
      'isRead':        false,
      'violationType': type,
    });

    if (mounted) {
      setState(() {
        _submitting = false;
        _sent = true;
        _selectedOwner   = null;
        _selectedType    = null;
        _selectedDuration = null;
        _descCtrl.clear();
      });
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) setState(() => _sent = false);
    }
  }

InputDecoration _fieldDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.placeholder, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF5F5F5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.adminOrange, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Handle Violations',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.titleDark),
          ),
          const SizedBox(height: 4),
          const Text(
            'Issue warnings, penalties, or suspension to food truck owners.',
            style: TextStyle(fontSize: 13, color: AppColors.textGray),
          ),
          const SizedBox(height: 20),

          // ── Form card ──────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.warning_amber_rounded,
                          color: Color(0xFFF5A320), size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Issue Violation',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.titleDark),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Select owner
                const Text('Select Owner',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleDark)),
                const SizedBox(height: 8),
                _loadingOwners
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : DropdownButtonFormField<Map<String, dynamic>>(
                        initialValue: _selectedOwner,
                        decoration: _fieldDeco('Select a food truck owner...'),
                        items: _owners.map((o) {
                          final truck = o['foodTruckName'] as String;
                          final name  = o['fullName'] as String;
                          final label = truck.isNotEmpty ? '$truck ($name)' : name;
                          return DropdownMenuItem(value: o, child: Text(label));
                        }).toList(),
                        onChanged: (v) => setState(() => _selectedOwner = v),
                      ),
                const SizedBox(height: 16),

                // Violation type
                const Text('Violation Type',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleDark)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  decoration: _fieldDeco('Select violation type...'),
                  items: _types
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setState(() {
                    _selectedType = v;
                    _selectedDuration = null;
                  }),
                ),

                if (_selectedType == 'Suspension') ...[
                  const SizedBox(height: 16),
                  const Text('Suspension Duration',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.titleDark)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDuration,
                    decoration: _fieldDeco('Select duration...'),
                    items: _suspensionDurations
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedDuration = v),
                  ),
                ],
                const SizedBox(height: 16),

                // Description
                const Text('Description',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleDark)),
                const SizedBox(height: 8),
                TextField(
                  controller: _descCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Describe the violation and action taken...',
                    hintStyle: const TextStyle(
                        color: AppColors.placeholder, fontSize: 14),
                    filled: true,
                    fillColor: const Color(0xFFF5F5F5),
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: AppColors.adminOrange, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                if (_sent)
                  Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.greenLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline,
                            color: AppColors.green, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Violation Issued!',
                          style: TextStyle(
                              color: AppColors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _submitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.adminOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Issue Violation',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── Violations history ─────────────────────────────────────────
          const Text(
            'Issued Violations',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.titleDark),
          ),
          const SizedBox(height: 12),

          StreamBuilder<QuerySnapshot>(
            stream: _db
                .collection('violations')
                .orderBy('issuedAt', descending: true)
                .snapshots(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text('No violations issued yet.',
                      style: TextStyle(color: AppColors.textGray),
                      textAlign: TextAlign.center),
                );
              }
              return Column(
                children: docs.map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  return _ViolationCard(data: d);
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ViolationCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ViolationCard({required this.data});

  Color get _typeColor {
    switch (data['violationType'] as String? ?? '') {
      case 'Suspension':       return Colors.red;
      case 'Warning':          return const Color(0xFFF5A320);
      default:                 return AppColors.adminOrange;
    }
  }

  String _formatDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return '${d.day}/${d.month}/${d.year}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final truck = data['ownerTruckName'] as String? ?? '';
    final name  = data['ownerName']      as String? ?? '';
    final label = truck.isNotEmpty ? '$truck ($name)' : name;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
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
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.titleDark)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _typeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  data['violationType'] as String? ?? '',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _typeColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(data['ownerEmail'] as String? ?? '',
              style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          const SizedBox(height: 8),
          Text(data['description'] as String? ?? '',
              style: const TextStyle(fontSize: 13, color: AppColors.titleDark)),
          const SizedBox(height: 8),
          Text(
            'Issued: ${_formatDate(data['issuedAt'])}',
            style: const TextStyle(fontSize: 11, color: AppColors.textGray),
          ),
          if ((data['suspensionDuration'] as String?) != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Duration: ${data['suspensionDuration']}',
                style: const TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}
