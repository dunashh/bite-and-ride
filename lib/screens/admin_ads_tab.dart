import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_colors.dart';
import '../services/customer_notifications.dart';
import '../services/owner_notifications.dart';
import 'location_picker_screen.dart';

class AdminAdsTab extends StatefulWidget {
  const AdminAdsTab({super.key});

  @override
  State<AdminAdsTab> createState() => _AdminAdsTabState();
}

class _AdminAdsTabState extends State<AdminAdsTab> {
  final _db = FirebaseFirestore.instance;

  bool _showForm = false;
  bool _sending = false;
  bool _submitted = false;

  String _fAud = 'All';
  LatLng? _pickedLocation;
  String  _pickedAddress = '';
  Uint8List? _pickedImageBytes;
  String?    _pickedImageName;
  final _notifTitleCtrl = TextEditingController();
  final _titleCtrl      = TextEditingController();
  final _descCtrl       = TextEditingController();
  final _dateCtrl       = TextEditingController();

  final List<String> _audOptions = ['All', 'Customer', 'Owner'];

  @override
  void dispose() {
    _notifTitleCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (picked != null && mounted) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageName  = picked.name;
      });
    }
  }

  Future<String?> _uploadImage(Uint8List bytes, String name) async {
    final ref = FirebaseStorage.instance
        .ref()
        .child('ad_posters/${DateTime.now().millisecondsSinceEpoch}_$name');
    await ref.putData(bytes);
    return await ref.getDownloadURL();
  }

  Future<void> _send() async {
    final notifTitle = _notifTitleCtrl.text.trim();
    final title      = _titleCtrl.text.trim();
    final desc       = _descCtrl.text.trim();

    setState(() => _submitted = true);

    if (notifTitle.isEmpty || title.isEmpty || desc.isEmpty) return;

    setState(() => _sending = true);

    try {
      final adminUid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final now = Timestamp.now();

      String? imageUrl;
      if (_pickedImageBytes != null) {
        imageUrl = await _uploadImage(_pickedImageBytes!, _pickedImageName ?? 'image.jpg');
      }

      await _db.collection('advertisements').add({
        'notifTitle':  notifTitle,
        'title':       title,
        'description': desc,
        'audience':    _fAud,
        'eventDate':   _dateCtrl.text.trim(),
        'location':    _pickedAddress,
        'imageUrl':    imageUrl,
        'createdAt':   now,
        'sentBy':      adminUid,
      });

      if (_fAud == 'Customer' || _fAud == 'All') {
        final customers = await _db.collection('customers').get();
        for (final doc in customers.docs) {
          await CustomerNotif.send(
            doc.id,
            type: 'admin_broadcast',
            title: notifTitle,
            body: desc,
            subtitle: title,
            eventDate: _dateCtrl.text.trim().isNotEmpty ? _dateCtrl.text.trim() : null,
            location: _pickedAddress.isNotEmpty ? _pickedAddress : null,
            imageUrl: imageUrl,
          );
        }
      }

      if (_fAud == 'Owner' || _fAud == 'All') {
        final owners = await _db.collection('owners').get();
        for (final doc in owners.docs) {
          await OwnerNotif.send(
            doc.id,
            type: 'admin_broadcast',
            title: notifTitle,
            body: desc,
            subtitle: title,
            eventDate: _dateCtrl.text.trim().isNotEmpty ? _dateCtrl.text.trim() : null,
            location: _pickedAddress.isNotEmpty ? _pickedAddress : null,
            imageUrl: imageUrl,
          );
        }
      }

      if (!mounted) return;
      setState(() {
        _showForm     = false;
        _sending      = false;
        _submitted    = false;
        _notifTitleCtrl.clear();
        _titleCtrl.clear();
        _descCtrl.clear();
        _dateCtrl.clear();
        _pickedAddress    = '';
        _pickedLocation   = null;
        _pickedImageBytes = null;
        _pickedImageName  = null;
        _fAud = 'All';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Advertisement sent successfully.'),
          backgroundColor: AppColors.sageDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send. Try again.'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _remove(String docId, String? imageUrl) async {
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        await FirebaseStorage.instance.refFromURL(imageUrl).delete();
      } catch (_) {}
    }
    await _db.collection('advertisements').doc(docId).delete();
  }

  InputDecoration _fieldDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.placeholder, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF5F5F5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.adminOrange, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Advertisements Management',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.titleDark),
              ),
              GestureDetector(
                onTap: () => setState(() { _showForm = !_showForm; _submitted = false; }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.adminOrange, width: 1.5),
                  ),
                  child: Text(
                    _showForm ? 'Cancel' : '+ Create Ad',
                    style: const TextStyle(color: AppColors.adminOrange, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              if (_showForm) ...[
                _buildForm(),
                const SizedBox(height: 16),
              ],
              StreamBuilder<QuerySnapshot>(
                stream: _db.collection('advertisements').orderBy('createdAt', descending: true).snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.adminOrange));
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Text('No advertisements yet.', style: TextStyle(color: AppColors.textGray)),
                      ),
                    );
                  }
                  return Column(
                    children: docs.map((doc) {
                      final d = doc.data() as Map<String, dynamic>;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _AdCard(
                          data: d,
                          onRemove: () => _remove(doc.id, d['imageUrl'] as String?),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Create Advertisement',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.titleDark)),
          const SizedBox(height: 16),

          const Text('Notification Title',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.titleDark)),
          const SizedBox(height: 8),
          TextField(
            controller: _notifTitleCtrl,
            onChanged: (_) { if (_submitted) setState(() {}); },
            decoration: _fieldDeco('e.g. Riyadh Food Festival 2026'),
          ),
          if (_submitted && _notifTitleCtrl.text.trim().isEmpty) ...[
            const SizedBox(height: 4),
            const Text('Notification title is required.', style: TextStyle(fontSize: 12, color: Colors.redAccent)),
          ],
          const SizedBox(height: 12),

          const Text('Description Title',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.titleDark)),
          const SizedBox(height: 8),
          TextField(
            controller: _titleCtrl,
            onChanged: (_) { if (_submitted) setState(() {}); },
            decoration: _fieldDeco('Enter a title...'),
          ),
          if (_submitted && _titleCtrl.text.trim().isEmpty) ...[
            const SizedBox(height: 4),
            const Text('Description title is required.', style: TextStyle(fontSize: 12, color: Colors.redAccent)),
          ],
          const SizedBox(height: 12),

          const Text('Description',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.titleDark)),
          const SizedBox(height: 8),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            onChanged: (_) { if (_submitted) setState(() {}); },
            decoration: InputDecoration(
              hintText: 'Write description...',
              hintStyle: const TextStyle(color: AppColors.placeholder, fontSize: 14),
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.adminOrange, width: 1.5),
              ),
            ),
          ),
          if (_submitted && _descCtrl.text.trim().isEmpty) ...[
            const SizedBox(height: 4),
            const Text('Description is required.', style: TextStyle(fontSize: 12, color: Colors.redAccent)),
          ],
          const SizedBox(height: 12),

          const Text('Target Audience',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.titleDark)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _fAud,
            decoration: _fieldDeco('Select audience'),
            items: _audOptions.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
            onChanged: (v) => setState(() => _fAud = v ?? _fAud),
          ),
          const SizedBox(height: 12),

          const Text('Event Date (optional)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.titleDark)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime(2030),
              );
              if (picked != null) {
                _dateCtrl.text =
                    '${picked.year}/${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}';
              }
            },
            child: AbsorbPointer(
              child: TextField(controller: _dateCtrl, decoration: _fieldDeco('Select a date...')),
            ),
          ),
          const SizedBox(height: 12),

          const Text('Location (optional)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.titleDark)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              final result = await Navigator.push<LocationPickerResult>(
                context,
                MaterialPageRoute(
                  builder: (_) => LocationPickerScreen(initialLocation: _pickedLocation),
                ),
              );
              if (result != null && mounted) {
                setState(() {
                  _pickedLocation = result.location;
                  _pickedAddress  = result.address;
                });
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 18, color: AppColors.adminOrange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _pickedAddress.isNotEmpty ? _pickedAddress : 'Pick a location on the map',
                      style: TextStyle(
                        fontSize: 14,
                        color: _pickedAddress.isNotEmpty ? AppColors.titleDark : AppColors.placeholder,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          const Text('Image (optional)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.titleDark)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickedImageBytes == null ? _pickImage : null,
            child: Container(
              width: double.infinity,
              height: _pickedImageBytes != null ? 180 : 56,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _pickedImageBytes != null ? AppColors.adminOrange.withValues(alpha: 0.4) : Colors.transparent,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _pickedImageBytes != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(_pickedImageBytes!, fit: BoxFit.cover),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => setState(() { _pickedImageBytes = null; _pickedImageName = null; }),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('Change', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.add_photo_alternate_outlined, size: 20, color: AppColors.adminOrange),
                        SizedBox(width: 8),
                        Text('Upload image', style: TextStyle(color: AppColors.placeholder, fontSize: 14)),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _sending ? null : _send,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _sending
                  ? const SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Send Advertisement', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onRemove;

  const _AdCard({required this.data, required this.onRemove});

  Color get _audBg {
    switch (data['audience'] as String? ?? 'All') {
      case 'Customer': return AppColors.blueLight;
      case 'Owner':    return const Color(0xFFFFF3E0);
      default:         return const Color(0xFFF0F0F0);
    }
  }

  Color get _audText {
    switch (data['audience'] as String? ?? 'All') {
      case 'Customer': return AppColors.blue;
      case 'Owner':    return AppColors.adminOrange;
      default:         return AppColors.textGray;
    }
  }

  String _formatDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final eventDate = data['eventDate'] as String? ?? '';
    final location  = data['location']  as String? ?? '';
    final imageUrl  = data['imageUrl']  as String?;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            GestureDetector(
              onTap: () => showDialog(
                context: context,
                builder: (_) => Dialog(
                  backgroundColor: Colors.transparent,
                  insetPadding: const EdgeInsets.all(16),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(imageUrl, fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox.shrink()),
                      ),
                      Positioned(
                        top: 8, right: 8,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              child: Image.network(
                imageUrl,
                width: double.infinity,
                height: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.campaign_outlined, color: AppColors.adminOrange, size: 18),
                        const SizedBox(width: 6),
                        Text(data['notifTitle'] as String? ?? '',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.adminOrange)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: _audBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _audText.withValues(alpha: 0.3)),
                      ),
                      child: Text(data['audience'] as String? ?? 'All',
                          style: TextStyle(color: _audText, fontSize: 11, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(data['title'] as String? ?? '',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.titleDark)),
                const SizedBox(height: 4),
                Text(data['description'] as String? ?? '',
                    style: const TextStyle(fontSize: 13, color: AppColors.textGray, height: 1.4)),
                if (eventDate.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Date: $eventDate', style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
                ],
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text('Location: $location', style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Sent: ${_formatDate(data['createdAt'])}',
                        style: const TextStyle(fontSize: 12, color: AppColors.placeholder)),
                    GestureDetector(
                      onTap: onRemove,
                      child: const Row(
                        children: [
                          Icon(Icons.delete_outline, size: 15, color: AppColors.error),
                          SizedBox(width: 4),
                          Text('Remove', style: TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
