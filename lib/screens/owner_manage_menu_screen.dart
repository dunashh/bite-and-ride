import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_colors.dart';

class OwnerManageMenuScreen extends StatefulWidget {
  const OwnerManageMenuScreen({super.key});

  @override
  State<OwnerManageMenuScreen> createState() => _OwnerManageMenuScreenState();
}

class _OwnerManageMenuScreenState extends State<OwnerManageMenuScreen> {
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference get _menuRef => FirebaseFirestore.instance
      .collection('owners')
      .doc(_uid)
      .collection('menu');

  void _showAddDialog() => _showItemDialog(null, null);

  void _showEditDialog(String docId, Map<String, dynamic> data) =>
      _showItemDialog(docId, data);

  void _showItemDialog(String? docId, Map<String, dynamic>? existing) {
    final nameCtrl     = TextEditingController(text: existing?['name'] ?? '');
    final priceCtrl    = TextEditingController(
        text: existing != null
            ? (existing['price'] as num).toStringAsFixed(2)
            : '');
    final categoryCtrl = TextEditingController(text: existing?['category'] ?? '');
    String existingImageUrl = existing?['imageUrl'] ?? '';
    Uint8List? imageBytes;
    String? imageName;
    bool available     = existing?['available'] ?? true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  docId == null ? 'Add Item' : 'Edit Item',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.titleDark,
                  ),
                ),
                const SizedBox(height: 16),

                // ── Image picker ───────────────────────────────────
                GestureDetector(
                  onTap: () async {
                    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
                    if (picked != null) {
                      final bytes = await picked.readAsBytes();
                      setDialogState(() { imageBytes = bytes; imageName = picked.name; });
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    height: (imageBytes != null || existingImageUrl.isNotEmpty) ? 160 : 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: imageBytes != null
                        ? Stack(fit: StackFit.expand, children: [
                            Image.memory(imageBytes!, fit: BoxFit.cover),
                            Positioned(top: 8, right: 8,
                              child: GestureDetector(
                                onTap: () => setDialogState(() { imageBytes = null; imageName = null; existingImageUrl = ''; }),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
                                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                                ),
                              ),
                            ),
                          ])
                        : existingImageUrl.isNotEmpty
                            ? Stack(fit: StackFit.expand, children: [
                                Image.network(existingImageUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                                Positioned(top: 8, right: 8,
                                  child: GestureDetector(
                                    onTap: () => setDialogState(() => existingImageUrl = ''),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
                                      child: const Icon(Icons.close, size: 16, color: Colors.white),
                                    ),
                                  ),
                                ),
                                Positioned(bottom: 8, right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(20)),
                                    child: const Text('Change', style: TextStyle(color: Colors.white, fontSize: 12)),
                                  ),
                                ),
                              ])
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate_outlined, size: 20, color: AppColors.sageDark),
                                  SizedBox(width: 8),
                                  Text('Upload item image', style: TextStyle(color: AppColors.placeholder, fontSize: 14)),
                                ],
                              ),
                  ),
                ),
                const SizedBox(height: 12),

                _dialogField('Item Name', nameCtrl),
                const SizedBox(height: 12),
                _dialogField('Price (SAR)', priceCtrl,
                    inputType: TextInputType.number),
                const SizedBox(height: 12),
                _dialogField('Category', categoryCtrl),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Available',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.titleDark)),
                    Switch(
                      value: available,
                      onChanged: (v) => setDialogState(() => available = v),
                      activeThumbColor: AppColors.sageDark,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel',
                          style: TextStyle(color: AppColors.textGray)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        final name     = nameCtrl.text.trim();
                        final price    = double.tryParse(priceCtrl.text) ?? 0.0;
                        final category = categoryCtrl.text.trim();
                        if (name.isEmpty) return;
                        if (imageBytes == null && existingImageUrl.isEmpty) return;

                        String finalImageUrl = existingImageUrl;
                        if (imageBytes != null) {
                          final ref = FirebaseStorage.instance.ref()
                              .child('menu_images/${DateTime.now().millisecondsSinceEpoch}_$imageName');
                          await ref.putData(imageBytes!);
                          finalImageUrl = await ref.getDownloadURL();
                        }

                        final data = {
                          'name':      name,
                          'price':     price,
                          'category':  category,
                          'available': available,
                          'imageUrl':  finalImageUrl,
                        };

                        if (docId == null) {
                          data['createdAt'] =
                              FieldValue.serverTimestamp() as Object;
                          await _menuRef.add(data);
                        } else {
                          await _menuRef.doc(docId).update(data);
                        }

                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.sageDark,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text(docId == null ? 'Add' : 'Save'),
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

  Widget _dialogField(
    String hint,
    TextEditingController ctrl, {
    TextInputType inputType = TextInputType.text,
    VoidCallback? onChanged,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: inputType,
      onChanged: onChanged != null ? (_) => onChanged() : null,
      style: const TextStyle(fontSize: 14, color: AppColors.titleDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            const TextStyle(color: AppColors.placeholder, fontSize: 14),
        filled: true,
        fillColor: AppColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.sageDark, width: 1.5),
        ),
      ),
    );
  }

  void _deleteItem(String docId, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Item',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.titleDark)),
        content: Text('Remove "$name" from the menu?',
            style: const TextStyle(color: AppColors.textGray)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textGray)),
          ),
          TextButton(
            onPressed: () async {
              await _menuRef.doc(docId).delete();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child:
                const Text('Delete', style: TextStyle(color: Colors.red)),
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
          'Manage Menu',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.titleDark,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: _showAddDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.sageDark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, color: AppColors.white, size: 16),
                    SizedBox(width: 4),
                    Text(
                      'Add Item',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _menuRef.orderBy('createdAt', descending: false).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.sageDark));
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No menu items yet.\nTap "Add Item" to get started.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textGray, fontSize: 15),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: docs.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final doc  = docs[i];
              final data = doc.data() as Map<String, dynamic>;
              return _MenuItemCard(
                name:      data['name'] ?? '',
                price:     (data['price'] as num?)?.toDouble() ?? 0,
                category:  data['category'] ?? '',
                available: data['available'] ?? true,
                imageUrl:  data['imageUrl'] ?? '',
                onEdit:    () => _showEditDialog(doc.id, data),
                onDelete:  () => _deleteItem(doc.id, data['name'] ?? ''),
                onToggle:  (v) => _menuRef.doc(doc.id).update({'available': v}),
              );
            },
          );
        },
      ),
    );
  }
}

// ── Image preview widget inside dialog ───────────────────────────────────────

class _ImagePreview extends StatefulWidget {
  final TextEditingController controller;
  const _ImagePreview({required this.controller});

  @override
  State<_ImagePreview> createState() => _ImagePreviewState();
}

class _ImagePreviewState extends State<_ImagePreview> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.controller.text.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isNotEmpty
          ? Image.network(
              url,
              width: double.infinity,
              height: 160,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => _placeholder(),
            )
          : _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: double.infinity,
      height: 160,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 40, color: AppColors.iconGray),
          SizedBox(height: 8),
          Text('Paste an image URL below to preview',
              style: TextStyle(fontSize: 12, color: AppColors.placeholder)),
        ],
      ),
    );
  }
}

// ── Menu item card ────────────────────────────────────────────────────────────

class _MenuItemCard extends StatelessWidget {
  final String name;
  final double price;
  final String category;
  final bool available;
  final String imageUrl;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;

  const _MenuItemCard({
    required this.name,
    required this.price,
    required this.category,
    required this.available,
    required this.imageUrl,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  void _viewImage(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) => Container(
                  height: 200,
                  color: AppColors.background,
                  child: const Center(
                    child: Text('Image unavailable',
                        style: TextStyle(color: AppColors.textGray)),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close,
                      color: Colors.white, size: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
          // ── Item image ─────────────────────────────────────────────
          if (imageUrl.isNotEmpty)
            GestureDetector(
              onTap: () => _viewImage(context),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14)),
                child: SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: Image.network(
                    imageUrl,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) => const SizedBox(),
                  ),
                ),
              ),
            ),

          // ── Item details row ───────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                if (imageUrl.isEmpty)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.sageDark.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.fastfood_outlined,
                        color: AppColors.sageDark, size: 22),
                  ),
                if (imageUrl.isEmpty) const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.titleDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(category,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textGray)),
                          const SizedBox(width: 8),
                          Text(
                            'SAR ${price.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.sageDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: available,
                  onChanged: onToggle,
                  activeThumbColor: AppColors.sageDark,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined,
                      color: AppColors.sageDark, size: 20),
                  onPressed: onEdit,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.red, size: 20),
                  onPressed: onDelete,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
