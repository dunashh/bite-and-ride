import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/owner_notifications.dart';

class CustomerReviewsScreen extends StatefulWidget {
  final String ownerId;
  final String truckName;
  final String truckPhotoUrl;

  const CustomerReviewsScreen({
    super.key,
    required this.ownerId,
    required this.truckName,
    this.truckPhotoUrl = '',
  });

  @override
  State<CustomerReviewsScreen> createState() => _CustomerReviewsScreenState();
}

class _CustomerReviewsScreenState extends State<CustomerReviewsScreen> {
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  bool _showWriteReview = false;
  bool _isEditing = false;
  String? _editingDocId;
  int _reviewRating = 5;
  final TextEditingController _reviewController = TextEditingController();
  bool _submitting = false;
  late final Stream<QuerySnapshot> _reviewsStream;

  @override
  void initState() {
    super.initState();
    _reviewsStream = FirebaseFirestore.instance
        .collection('reviews')
        .where('ownerId', isEqualTo: widget.ownerId)
        .snapshots();
  }

  Future<void> _submitReview() async {
    final text = _reviewController.text.trim();
    if (text.isEmpty) return;
    setState(() => _submitting = true);
    try {
      if (_isEditing && _editingDocId != null) {
        // Edit: only update the review content — links stay the same
        await FirebaseFirestore.instance
            .collection('reviews')
            .doc(_editingDocId)
            .update({'rating': _reviewRating, 'comment': text});
      } else {
        final customerDoc = await FirebaseFirestore.instance
            .collection('customers')
            .doc(_uid)
            .get();
        final name = (customerDoc.data()?['name'] as String?) ?? 'Customer';

        // Create the review document
        final reviewRef = await FirebaseFirestore.instance
            .collection('reviews')
            .add({
          'ownerId': widget.ownerId,
          'truckName': widget.truckName,
          'customerId': _uid,
          'customerName': name,
          'rating': _reviewRating,
          'comment': text,
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Link review ID into both customer and owner documents
        await Future.wait([
          FirebaseFirestore.instance
              .collection('customers')
              .doc(_uid)
              .update({'reviewIds': FieldValue.arrayUnion([reviewRef.id])}),
          FirebaseFirestore.instance
              .collection('owners')
              .doc(widget.ownerId)
              .update({'reviewIds': FieldValue.arrayUnion([reviewRef.id])}),
        ]);

        await OwnerNotif.send(
          widget.ownerId,
          type: 'new_review',
          title: 'New Review',
          body: '$name left a $_reviewRating-star review on your truck.',
        );
      }
      setState(() {
        _showWriteReview = false;
        _isEditing = false;
        _editingDocId = null;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deleteReview(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Review',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.titleDark),
        ),
        content: const Text(
          'Are you sure you want to delete your review? This cannot be undone.',
          style: TextStyle(fontSize: 14, color: AppColors.textGray),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textGray)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      // Fetch ownerId before deleting so we can clean up both documents
      final reviewDoc = await FirebaseFirestore.instance
          .collection('reviews')
          .doc(docId)
          .get();
      final ownerId =
          (reviewDoc.data()?['ownerId'] as String?) ?? widget.ownerId;

      await Future.wait([
        FirebaseFirestore.instance.collection('reviews').doc(docId).delete(),
        FirebaseFirestore.instance
            .collection('customers')
            .doc(_uid)
            .update({'reviewIds': FieldValue.arrayRemove([docId])}),
        FirebaseFirestore.instance
            .collection('owners')
            .doc(ownerId)
            .update({'reviewIds': FieldValue.arrayRemove([docId])}),
      ]);
    }
  }

  void _openWriteReview() {
    setState(() {
      _showWriteReview = true;
      _isEditing = false;
      _editingDocId = null;
      _reviewRating = 5;
      _reviewController.clear();
    });
  }

  void _openEditReview(String docId, int rating, String comment) {
    setState(() {
      _showWriteReview = true;
      _isEditing = true;
      _editingDocId = docId;
      _reviewRating = rating;
      _reviewController.text = comment;
    });
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.titleDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.truckName,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.titleDark,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _reviewsStream,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child:
                    CircularProgressIndicator(color: AppColors.sageDark));
          }

          final docs = snap.data?.docs ?? []
            ..sort((a, b) {
              final aTs = (a.data() as Map<String, dynamic>)['createdAt'];
              final bTs = (b.data() as Map<String, dynamic>)['createdAt'];
              if (aTs == null || bTs == null) return 0;
              return (bTs as Timestamp).compareTo(aTs as Timestamp);
            });

          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                children: [
                  const Text(
                    'Customer Reviews',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (docs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 60),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star_outline,
                              size: 56, color: AppColors.inputBorder),
                          const SizedBox(height: 12),
                          const Text(
                            'No reviews yet.\nBe the first to review!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 15,
                                color: AppColors.textGray,
                                height: 1.5),
                          ),
                        ],
                      ),
                    )
                  else
                    ...docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final isOwn = data['customerId'] == _uid;
                      return _ReviewCard(
                        data: data,
                        isOwn: isOwn,
                        truckName: widget.truckName,
                        truckPhotoUrl: widget.truckPhotoUrl,
                        onEdit: isOwn
                            ? () => _openEditReview(
                                  doc.id,
                                  (data['rating'] as num).toInt(),
                                  data['comment'] as String? ?? '',
                                )
                            : null,
                        onDelete:
                            isOwn ? () => _deleteReview(doc.id) : null,
                      );
                    }),
                ],
              ),

              // Dim overlay
              if (_showWriteReview)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _showWriteReview = false;
                      _isEditing = false;
                      _editingDocId = null;
                    }),
                    child: Container(
                        color: Colors.black.withValues(alpha: 0.35)),
                  ),
                ),

              // Write/Edit review card
              if (_showWriteReview)
                Positioned(
                  left: 16,
                  right: 16,
                  top: MediaQuery.of(context).size.height * 0.18,
                  child: _buildWriteReviewCard(),
                ),

              if (!_showWriteReview)
                Positioned(
                  bottom: 24,
                  right: 16,
                  child: GestureDetector(
                    onTap: _openWriteReview,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.buttonYellow,
                            AppColors.buttonYellowEnd,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.buttonYellowEnd
                                .withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Add review',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.titleDark,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.star_border,
                              size: 16, color: AppColors.titleDark),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWriteReviewCard() {
    return Material(
      elevation: 0,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isEditing ? 'Edit Your Review' : 'Write A Review!',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.titleDark,
              ),
            ),
            const SizedBox(height: 18),

            // Star selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () =>
                      setState(() => _reviewRating = index + 1),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      index < _reviewRating
                          ? Icons.star
                          : Icons.star_outline,
                      size: 38,
                      color: const Color(0xFFF5C518),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),

            // Text input
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.inputBorder),
                borderRadius: BorderRadius.circular(10),
              ),
              child: TextField(
                controller: _reviewController,
                maxLines: 4,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.titleDark),
                decoration: const InputDecoration(
                  hintText: 'Write your review here...',
                  hintStyle: TextStyle(
                      color: AppColors.placeholder, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                ),
              ),
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _showWriteReview = false;
                      _isEditing = false;
                      _editingDocId = null;
                    }),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6B6B6B),
                        borderRadius: BorderRadius.circular(23),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _submitting ? null : _submitReview,
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.sageDark,
                        borderRadius: BorderRadius.circular(23),
                      ),
                      child: Center(
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2),
                              )
                            : Text(
                                _isEditing ? 'Save Changes' : 'Submit',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Review card ───────────────────────────────────────────────────────────────

class _ReviewCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isOwn;
  final String truckName;
  final String truckPhotoUrl;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _ReviewCard({
    required this.data,
    required this.isOwn,
    required this.truckName,
    required this.truckPhotoUrl,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final rating = (data['rating'] as num?)?.toInt() ?? 0;
    final reply = data['ownerReply'] as String?;
    final ts = data['createdAt'];
    String dateStr = '';
    if (ts is Timestamp) {
      final d = ts.toDate();
      dateStr = '${d.day}/${d.month}/${d.year}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Avatar(
                  color: isOwn
                      ? AppColors.sageDark
                      : const Color(0xFF5BB274)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          data['customerName'] ?? 'Customer',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.titleDark,
                          ),
                        ),
                        Text(
                          dateStr,
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          i < rating
                              ? Icons.star
                              : Icons.star_outline,
                          size: 14,
                          color: const Color(0xFFF5C518),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            data['comment'] ?? '',
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.textGray,
                height: 1.5),
          ),

          // Owner reply
          if (reply != null && reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipOval(
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: truckPhotoUrl.isNotEmpty
                          ? Image.network(truckPhotoUrl, fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _Avatar(
                                  color: AppColors.sageDark, size: 32))
                          : _Avatar(color: AppColors.sageDark, size: 32),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          truckName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.titleDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          reply,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Edit / Delete for own review
          if (isOwn) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                GestureDetector(
                  onTap: onEdit,
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.sageDark,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: onDelete,
                  child: const Text(
                    'Delete',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final Color color;
  final double size;

  const _Avatar({required this.color, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(Icons.person, color: Colors.white, size: size * 0.55),
    );
  }
}
