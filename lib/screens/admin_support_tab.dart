import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/customer_notifications.dart';
import '../services/owner_notifications.dart';

class AdminSupportTab extends StatelessWidget {
  const AdminSupportTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Text(
                'Support Messages',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleDark,
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('contact_messages')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No messages yet.',
                        style: TextStyle(
                            color: AppColors.textGray, fontSize: 15),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final data =
                          docs[i].data() as Map<String, dynamic>;
                      final docId = docs[i].id;
                      final status =
                          data['status'] as String? ?? 'unread';
                      final isUnread = status == 'unread';
                      final ts = data['createdAt'] as Timestamp?;
                      final date = ts != null
                          ? _formatDate(ts.toDate())
                          : '';

                      return GestureDetector(
                        onTap: () =>
                            _openMessage(context, docId, data),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: isUnread
                                ? Border.all(
                                    color: AppColors.adminOrange
                                        .withValues(alpha: 0.5),
                                    width: 1.5)
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    Colors.black.withValues(alpha: 0.05),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isUnread
                                      ? AppColors.adminOrange
                                          .withValues(alpha: 0.12)
                                      : AppColors.adminBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.mail_outline,
                                  size: 20,
                                  color: isUnread
                                      ? AppColors.adminOrange
                                      : AppColors.iconGray,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            data['name'] ?? 'Unknown',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: isUnread
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                              color: AppColors.titleDark,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          date,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textGray,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      data['subject'] ?? '',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: isUnread
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: AppColors.titleDark,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      data['message'] ?? '',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textGray,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              if (isUnread)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(
                                      left: 8, top: 4),
                                  decoration: const BoxDecoration(
                                    color: AppColors.adminOrange,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMessage(BuildContext context, String docId,
      Map<String, dynamic> data) {
    FirebaseFirestore.instance
        .collection('contact_messages')
        .doc(docId)
        .update({'status': 'read'});

    final ts = data['createdAt'] as Timestamp?;
    final date = ts != null ? _formatDate(ts.toDate()) : '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MessageSheet(
        docId: docId,
        data: data,
        date: date,
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.adminOrange),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textGray)),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.titleDark,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }
}

// ── Message detail + reply sheet ─────────────────────────────────────────────

class _MessageSheet extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;
  final String date;

  const _MessageSheet({
    required this.docId,
    required this.data,
    required this.date,
  });

  @override
  State<_MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends State<_MessageSheet> {
  final _replyCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final reply = _replyCtrl.text.trim();
    if (reply.isEmpty) return;

    setState(() => _sending = true);
    try {
      final uid = widget.data['uid'] as String?;
      final subject = widget.data['subject'] as String? ?? 'your message';

      // Save reply to the contact_message doc
      await FirebaseFirestore.instance
          .collection('contact_messages')
          .doc(widget.docId)
          .update({
        'adminReply': reply,
        'repliedAt': FieldValue.serverTimestamp(),
        'status': 'replied',
      });

      // Send notification to the user if uid is available
      if (uid != null) {
        // Try customer first, then owner
        final customerDoc = await FirebaseFirestore.instance
            .collection('customers')
            .doc(uid)
            .get();

        if (customerDoc.exists) {
          await CustomerNotif.send(
            uid,
            type: 'support_reply',
            title: 'Support Reply',
            body: 'Admin replied to your message about "$subject".',
            contactMessageId: widget.docId,
          );
        } else {
          final ownerDoc = await FirebaseFirestore.instance
              .collection('owners')
              .doc(uid)
              .get();
          if (ownerDoc.exists) {
            await OwnerNotif.send(
              uid,
              type: 'support_reply',
              title: 'Support Reply',
              body: 'Admin replied to your message about "$subject".',
              contactMessageId: widget.docId,
            );
          }
        }
      }

      if (!mounted) return;
      _replyCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Reply sent successfully.'),
          backgroundColor: AppColors.sageDark,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to send reply. Try again.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingReply =
        widget.data['adminReply'] as String?;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _detailRow(Icons.person_outline, 'Name',
                widget.data['name'] ?? '—'),
            const SizedBox(height: 14),
            _detailRow(Icons.email_outlined, 'Email',
                widget.data['email'] ?? '—'),
            const SizedBox(height: 14),
            _detailRow(Icons.subject, 'Subject',
                widget.data['subject'] ?? '—'),
            const SizedBox(height: 14),
            _detailRow(
                Icons.calendar_today_outlined, 'Date', widget.date),
            const Divider(height: 32),
            const Text(
              'Message',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.titleDark,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              widget.data['message'] ?? '',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textGray,
                height: 1.6,
              ),
            ),

            // Show previous reply if exists
            if (existingReply != null) ...[
              const Divider(height: 32),
              Row(
                children: [
                  const Icon(Icons.reply, size: 16,
                      color: AppColors.adminOrange),
                  const SizedBox(width: 6),
                  const Text(
                    'Previous Reply',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.adminOrange.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  existingReply,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.titleDark,
                    height: 1.6,
                  ),
                ),
              ),
            ],

            const Divider(height: 32),
            const Text(
              'Reply',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.titleDark,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.adminBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFFDDE3E5), width: 1.2),
              ),
              child: TextField(
                controller: _replyCtrl,
                maxLines: 4,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.titleDark),
                decoration: const InputDecoration(
                  hintText: 'Type your reply here...',
                  hintStyle:
                      TextStyle(color: AppColors.textGray, fontSize: 14),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _sending ? null : _sendReply,
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: _sending
                      ? AppColors.adminOrange.withValues(alpha: 0.5)
                      : AppColors.adminOrange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text(
                          'Send Reply',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.adminOrange),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textGray)),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.titleDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
