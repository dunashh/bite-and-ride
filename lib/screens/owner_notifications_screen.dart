import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'owner_subscription_screen.dart';

class OwnerNotificationsScreen extends StatefulWidget {
  final void Function(int)? onTabSwitch;
  final void Function({int subTab})? onSwitchBookingsTab;

  const OwnerNotificationsScreen({super.key, this.onTabSwitch, this.onSwitchBookingsTab});

  @override
  State<OwnerNotificationsScreen> createState() =>
      _OwnerNotificationsScreenState();
}

class _OwnerNotificationsScreenState
    extends State<OwnerNotificationsScreen> {
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference? get _col => _uid == null
      ? null
      : FirebaseFirestore.instance
          .collection('owner_notifications')
          .doc(_uid)
          .collection('items');

  @override
  void initState() {
    super.initState();
    _markAllRead();
  }

  Future<void> _handleTap(String type, String? bookingId, {String? contactMessageId}) async {
    switch (type) {
      case 'booking_request':
      case 'booking_paid':
      case 'booking_cancelled':
      case 'reminder':
        int subTab = type == 'booking_request' ? 0 : 1;
        if (bookingId != null) {
          final doc = await FirebaseFirestore.instance
              .collection('bookings')
              .doc(bookingId)
              .get();
          final status = (doc.data()?['status'] as String?) ?? 'pending';
          subTab = status == 'pending' ? 0 : 1;

          if (mounted && type == 'booking_request' && status != 'pending') {
            await showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: const Text('Booking No Longer Active',
                    style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.titleDark)),
                content: Text(
                  'This booking request has been ${status == 'cancelled' ? 'cancelled' : status}.',
                  style: const TextStyle(color: AppColors.textGray),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('OK', style: TextStyle(color: AppColors.sageDark, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            );
          }
        }
        if (mounted) {
          Navigator.pop(context);
          widget.onSwitchBookingsTab?.call(subTab: subTab);
        }
        break;
      case 'new_review':
        Navigator.pop(context);
        widget.onTabSwitch?.call(4);
        break;
      case 'subscription':
        Navigator.pop(context);
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const OwnerSubscriptionScreen()));
        break;
      case 'support_reply':
        if (contactMessageId != null) {
          final doc = await FirebaseFirestore.instance
              .collection('contact_messages')
              .doc(contactMessageId)
              .get();
          if (doc.exists && mounted) {
            _showSupportReplySheet(contactMessageId, doc.data() as Map<String, dynamic>);
          }
        }
        break;
      default:
        break;
    }
  }

  Future<void> _markAllRead() async {
    final col = _col;
    if (col == null) return;
    final snap =
        await col.where('isRead', isEqualTo: false).get();
    for (final doc in snap.docs) {
      doc.reference.update({'isRead': true});
    }
  }

  String _formatTime(dynamic ts) {
    if (ts is! Timestamp) return '';
    final d   = ts.toDate();
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inMinutes < 1)  return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours   < 24) return '${diff.inHours}hr ago';
    if (diff.inDays    < 7)  return '${diff.inDays}d ago';
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.titleDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifications Center',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.titleDark,
          ),
        ),
      ),
      body: _col == null
          ? const Center(child: Text('Not logged in'))
          : StreamBuilder<QuerySnapshot>(
              stream: _col!.snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.sageDark));
                }
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }

                final docs = List.of(snap.data?.docs ?? [])
                  ..removeWhere((d) => (d.data() as Map)['isDismissed'] == true)
                  ..sort((a, b) {
                    final at = (a.data() as Map)['issuedAt'];
                    final bt = (b.data() as Map)['issuedAt'];
                    if (at is Timestamp && bt is Timestamp) {
                      return bt.compareTo(at);
                    }
                    return 0;
                  });

                if (docs.isEmpty) {
                  return const Center(
                    child: Text('No notifications yet.',
                        style: TextStyle(color: AppColors.textGray)),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: docs.map((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final type = d['type'] as String? ?? '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _NotifCard(
                        icon: _iconForType(type),
                        category: _categoryForType(type),
                        title: d['title'] ?? '',
                        body: d['body'] ?? '',
                        time: _formatTime(d['issuedAt']),
                        isViolation: type == 'violation',
                        eventDate: d['eventDate'] as String?,
                        location: d['location'] as String?,
                        imageUrl: d['imageUrl'] as String?,
                        subtitle: d['subtitle'] as String?,
                        onDismiss: () => doc.reference.update({'isDismissed': true}),
                        onTap: _isNavigable(type) ? () => _handleTap(type, d['bookingId'] as String?, contactMessageId: d['contactMessageId'] as String?) : null,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
    );
  }

  void _showSupportReplySheet(String docId, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SupportReplySheet(docId: docId, data: data),
    );
  }

  static bool _isNavigable(String type) =>
      type != 'violation' && type != 'admin_broadcast';

  static IconData _iconForType(String type) {
    switch (type) {
      case 'booking_request':   return Icons.event_note_outlined;
      case 'booking_paid':      return Icons.payments_outlined;
      case 'booking_cancelled': return Icons.cancel_outlined;
      case 'reminder':          return Icons.notifications_outlined;
      case 'new_review':        return Icons.star_outline;
      case 'subscription':      return Icons.credit_card_outlined;
      case 'violation':         return Icons.gavel_rounded;
      case 'admin_broadcast':   return Icons.campaign_outlined;
      case 'support_reply':     return Icons.headset_mic_outlined;
      default:                  return Icons.notifications_outlined;
    }
  }

  static String _categoryForType(String type) {
    switch (type) {
      case 'booking_request':   return 'Booking Request';
      case 'booking_paid':      return 'Payment';
      case 'booking_cancelled': return 'Booking Cancelled';
      case 'reminder':          return 'Reminder';
      case 'new_review':        return 'New Review';
      case 'subscription':      return 'Subscription';
      case 'violation':         return 'Violation';
      case 'admin_broadcast':   return 'Announcement';
      case 'support_reply':     return 'Support Reply';
      default:                  return 'Notice';
    }
  }
}

// ── Support reply sheet ───────────────────────────────────────────────────────

class _SupportReplySheet extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;

  const _SupportReplySheet({required this.docId, required this.data});

  @override
  State<_SupportReplySheet> createState() => _SupportReplySheetState();
}

class _SupportReplySheetState extends State<_SupportReplySheet> {
  final _ctrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _sendFollowUp() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      final now = Timestamp.now();
      final userMsg = {'sender': 'user', 'text': text, 'sentAt': now};
      final existingMessages = widget.data['messages'] as List<dynamic>?;

      Map<String, dynamic> updateData = {'status': 'follow_up'};

      if (existingMessages == null) {
        final createdAt = widget.data['createdAt'] as Timestamp? ?? now;
        final List<Map<String, dynamic>> msgs = [
          {'sender': 'user', 'text': widget.data['message'] as String? ?? '', 'sentAt': createdAt},
        ];
        final adminReply = widget.data['adminReply'] as String?;
        if (adminReply != null) {
          msgs.add({'sender': 'admin', 'text': adminReply, 'sentAt': widget.data['repliedAt'] ?? createdAt});
        }
        msgs.add(userMsg);
        updateData['messages'] = msgs;
      } else {
        updateData['messages'] = FieldValue.arrayUnion([userMsg]);
      }

      await FirebaseFirestore.instance
          .collection('contact_messages')
          .doc(widget.docId)
          .update(updateData);

      if (!mounted) return;
      _ctrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Message sent to support team.'),
          backgroundColor: AppColors.sageDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send. Try again.'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  List<Map<String, dynamic>> _buildThread() {
    final messages = widget.data['messages'] as List<dynamic>?;
    if (messages != null && messages.isNotEmpty) {
      return messages.map((m) => Map<String, dynamic>.from(m as Map)).toList();
    }
    final thread = <Map<String, dynamic>>[
      {'sender': 'user', 'text': widget.data['message'] as String? ?? ''},
    ];
    final adminReply = widget.data['adminReply'] as String?;
    if (adminReply != null) {
      thread.add({'sender': 'admin', 'text': adminReply});
    }
    return thread;
  }

  @override
  Widget build(BuildContext context) {
    final subject = widget.data['subject'] as String? ?? '';
    final thread = _buildThread();

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Scrollbar(
          controller: controller,
          thumbVisibility: true,
          child: ListView(
            controller: controller,
            padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 32),
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 16),
              Text(subject,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.titleDark)),
              const SizedBox(height: 2),
              const Text('Support thread', style: TextStyle(fontSize: 12, color: AppColors.textGray)),
              const Divider(height: 24),
              ...thread.map((msg) {
                final isUser = msg['sender'] == 'user';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Text(
                        isUser ? 'You' : 'Bite & Ride Team',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isUser ? AppColors.sageDark : const Color(0xFFE87B3A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isUser ? AppColors.background : const Color(0xFFFFF3EC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isUser
                                ? AppColors.sageDark.withValues(alpha: 0.2)
                                : const Color(0xFFE87B3A).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(msg['text'] as String? ?? '',
                            style: const TextStyle(fontSize: 14, color: AppColors.titleDark, height: 1.6)),
                      ),
                    ],
                  ),
                );
              }),
              const Divider(height: 24),
              const Text('Send a message:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textGray)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.sageDark.withValues(alpha: 0.3)),
                ),
                child: TextField(
                  controller: _ctrl,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 14, color: AppColors.titleDark),
                  decoration: const InputDecoration(
                    hintText: 'Type your message here...',
                    hintStyle: TextStyle(color: AppColors.textGray, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: _sending ? null : _sendFollowUp,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: _sending ? AppColors.sageDark.withValues(alpha: 0.5) : AppColors.sageDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: _sending
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Text('Send', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Notification card ─────────────────────────────────────────────────────────

class _NotifCard extends StatelessWidget {
  final String category, title, body, time;
  final IconData icon;
  final bool isViolation;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;
  final String? eventDate, location, imageUrl, subtitle;

  const _NotifCard({
    required this.category,
    required this.icon,
    required this.title,
    required this.body,
    required this.time,
    required this.isViolation,
    required this.onDismiss,
    this.onTap,
    this.eventDate,
    this.location,
    this.imageUrl,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor =
        isViolation ? const Color(0xFFF5A320) : AppColors.sageDark;
    final bgColor =
        isViolation ? const Color(0xFFFFF8E1) : AppColors.white;

    return GestureDetector(
      onTap: onTap,
      child: Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: isViolation
            ? Border.all(
                color: const Color(0xFFF5A320).withValues(alpha: 0.4))
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl!.isNotEmpty)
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
                        child: Image.network(imageUrl!, fit: BoxFit.contain,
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
                imageUrl!,
                width: double.infinity,
                height: 150,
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
            children: [
              Icon(icon, color: accentColor, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  category,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: accentColor,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(Icons.chevron_right, size: 18, color: AppColors.iconGray),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.titleDark,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.titleDark)),
          ],
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textGray,
              height: 1.4,
            ),
          ),
          if (eventDate != null && eventDate!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.iconGray),
                const SizedBox(width: 5),
                Text(eventDate!, style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
              ],
            ),
          ],
          if (location != null && location!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 13, color: AppColors.iconGray),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(location!, style: const TextStyle(fontSize: 12, color: AppColors.textGray),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                time,
                style: const TextStyle(fontSize: 12, color: AppColors.iconGray),
              ),
              GestureDetector(
                onTap: onDismiss,
                child: const Text(
                  'Dismiss',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textGray,
                  ),
                ),
              ),
            ],
          ),
          ],
          ),
          ),
        ],
      ),
    ));
  }
}

