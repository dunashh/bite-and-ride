import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/customer_notifications.dart';

class OwnerReviewsScreen extends StatelessWidget {
  const OwnerReviewsScreen({super.key});

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  Stream<QuerySnapshot> get _reviewsStream => FirebaseFirestore.instance
      .collection('reviews')
      .where('ownerId', isEqualTo: _uid)
      .snapshots();

  Future<void> _deleteReply(BuildContext context, String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Reply',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.titleDark)),
        content: const Text('Are you sure you want to delete your reply?',
            style: TextStyle(fontSize: 14, color: AppColors.textGray)),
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
      await FirebaseFirestore.instance
          .collection('reviews')
          .doc(docId)
          .update({'ownerReply': FieldValue.delete()});
    }
  }

  Future<void> _saveReply(String docId, String reply) async {
    await FirebaseFirestore.instance
        .collection('reviews')
        .doc(docId)
        .update({'ownerReply': reply});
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
          'Reviews',
          style: TextStyle(
            fontSize: 18,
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
                child: CircularProgressIndicator(color: AppColors.sageDark));
          }

          final docs = snap.data?.docs ?? []
            ..sort((a, b) {
              final aTs = (a.data() as Map<String, dynamic>)['createdAt'];
              final bTs = (b.data() as Map<String, dynamic>)['createdAt'];
              if (aTs == null || bTs == null) return 0;
              return (bTs as Timestamp).compareTo(aTs as Timestamp);
            });

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_outline,
                      size: 64, color: AppColors.inputBorder),
                  const SizedBox(height: 16),
                  const Text(
                    'No reviews yet.\nCustomers who visit your truck\nwill leave reviews here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textGray,
                        height: 1.5),
                  ),
                ],
              ),
            );
          }

          final ratings = docs
              .map((d) =>
                  ((d.data() as Map<String, dynamic>)['rating'] as num?)
                      ?.toDouble() ??
                  0.0)
              .toList();
          final avg =
              ratings.reduce((a, b) => a + b) / ratings.length;

          return Column(
            children: [
              // ── Rating Summary ───────────────────────────────────
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(20),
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
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          avg.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: AppColors.titleDark,
                          ),
                        ),
                        Row(
                          children: List.generate(5, (i) {
                            return Icon(
                              i < avg.round()
                                  ? Icons.star
                                  : Icons.star_border,
                              color: const Color(0xFFFFC107),
                              size: 20,
                            );
                          }),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${docs.length} ${docs.length == 1 ? 'review' : 'reviews'}',
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textGray),
                        ),
                      ],
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        children: [5, 4, 3, 2, 1].map((star) {
                          final count = ratings
                              .where((r) => r.round() == star)
                              .length;
                          final pct = count / docs.length;
                          return Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Text('$star',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textGray)),
                                const SizedBox(width: 4),
                                const Icon(Icons.star,
                                    color: Color(0xFFFFC107), size: 12),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius:
                                        BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: pct,
                                      backgroundColor:
                                          AppColors.background,
                                      valueColor:
                                          const AlwaysStoppedAnimation<
                                                  Color>(
                                              Color(0xFFFFC107)),
                                      minHeight: 6,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                SizedBox(
                                  width: 18,
                                  child: Text(
                                    '$count',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textGray),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Review List ───────────────────────────────────────
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: docs.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final doc = docs[i];
                    final data = doc.data() as Map<String, dynamic>;
                    return _ReviewCard(
                      data: data,
                      onReply: () => _showReplyDialog(
                          context, doc.id, data),
                      onDeleteReply: () =>
                          _deleteReply(context, doc.id),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showReplyDialog(
      BuildContext context, String docId, Map<String, dynamic> data) {
    final ctrl =
        TextEditingController(text: data['ownerReply'] as String? ?? '');
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Reply to Review',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '"${data['comment'] ?? ''}"',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textGray,
                    fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                maxLines: 4,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.titleDark),
                decoration: InputDecoration(
                  hintText: 'Write your reply...',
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
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel',
                        style:
                            TextStyle(color: AppColors.textGray)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final text = ctrl.text.trim();
                      if (text.isEmpty) return;
                      final isNewReply = (data['ownerReply'] as String? ?? '').isEmpty;
                      await _saveReply(docId, text);
                      if (isNewReply) {
                        final customerId = data['customerId'] as String?;
                        if (customerId != null) {
                          final ownerDoc = await FirebaseFirestore.instance
                              .collection('owners')
                              .doc(_uid)
                              .get();
                          final ownerData = ownerDoc.data() ?? {};
                          await CustomerNotif.send(
                            customerId,
                            type: 'review_reply',
                            title: 'Owner Replied to Your Review',
                            body: '${ownerData['foodTruckName'] ?? 'The owner'} replied: "$text"',
                            ownerId: _uid,
                            truckName: ownerData['foodTruckName'] as String? ?? '',
                            truckPhotoUrl: ownerData['photoUrl'] as String? ?? '',
                          );
                        }
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.sageDark,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Send Reply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Review card ───────────────────────────────────────────────────────────────

class _ReviewCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onReply;
  final VoidCallback onDeleteReply;

  const _ReviewCard({
    required this.data,
    required this.onReply,
    required this.onDeleteReply,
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFF5BB274),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 22),
              ),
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
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.titleDark,
                          ),
                        ),
                        Text(
                          dateStr,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textGray),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          i < rating ? Icons.star : Icons.star_border,
                          color: const Color(0xFFFFC107),
                          size: 16,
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
              color: AppColors.titleDark,
              height: 1.4,
            ),
          ),

          if (reply != null && reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.sageDark.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.sageDark.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Reply',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.sageDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    reply,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.titleDark),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          Row(
            children: [
              GestureDetector(
                onTap: onReply,
                child: Text(
                  (reply == null || reply.isEmpty) ? 'Reply' : 'Edit Reply',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.sageDark,
                  ),
                ),
              ),
              if (reply != null && reply.isNotEmpty) ...[
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: onDeleteReply,
                  child: const Text(
                    'Delete Reply',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
