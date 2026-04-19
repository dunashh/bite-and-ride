import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/owner_notifications.dart';

class OwnerSubscriptionScreen extends StatefulWidget {
  const OwnerSubscriptionScreen({super.key});

  @override
  State<OwnerSubscriptionScreen> createState() =>
      _OwnerSubscriptionScreenState();
}

class _OwnerSubscriptionScreenState extends State<OwnerSubscriptionScreen> {
  List<_Plan> _plans = [];
  Map<String, dynamic>? _subscription;
  bool _loading = true;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final results = await Future.wait([
      FirebaseFirestore.instance
          .collection('owners')
          .doc(_uid)
          .get(),
      FirebaseFirestore.instance
          .collection('subscription_plans')
          .orderBy('order')
          .get(),
    ]);

    if (mounted) {
      final ownerDoc  = results[0] as DocumentSnapshot;
      final plansSnap = results[1] as QuerySnapshot;

      setState(() {
        _subscription = (ownerDoc.data() as Map<String, dynamic>? ?? {})['subscription']
            as Map<String, dynamic>?;
        _plans = plansSnap.docs.map((d) {
          final data   = d.data() as Map<String, dynamic>;
          final name   = data['name']   as String? ?? '';
          final price  = data['price']  as String? ?? '0';
          final period = data['period'] as String? ?? '';

          int months;
          String label;
          if (period == 'every 3 month') {
            months = 3; label = '3 Months Plan';
          } else if (period == 'every 6 month') {
            months = 6; label = '6 Months Plan';
          } else {
            months = 12; label = 'Annual Plan';
          }

          return _Plan(name, label, 'SAR $price / $period',
              int.tryParse(price) ?? 0, months);
        }).toList();
        _loading = false;
      });
    }
  }

  Future<void> _loadSubscription() async {
    final doc = await FirebaseFirestore.instance
        .collection('owners')
        .doc(_uid)
        .get();

    if (mounted) {
      setState(() {
        _subscription = (doc.data() ?? {})['subscription'] as Map<String, dynamic>?;
      });
    }
  }

  Future<void> _submitPaymentRequest(_Plan plan, String method) async {
    final now = DateTime.now();
    final expires = DateTime(now.year, now.month + plan.durationMonths, now.day);

    await FirebaseFirestore.instance.collection('owners').doc(_uid).update({
      'subscription': {
        'plan':           plan.name,
        'label':          plan.label,
        'amount':         plan.amount,
        'durationMonths': plan.durationMonths,
        'paymentMethod':  method,
        'status':         'active',
        'requestedAt':    Timestamp.fromDate(now),
        'activatedAt':    Timestamp.fromDate(now),
        'expiresAt':      Timestamp.fromDate(expires),
      },
    });

    await OwnerNotif.send(
      _uid,
      type: 'subscription',
      title: 'Subscription Activated',
      body: 'Your ${plan.name} plan is now active. It expires on ${expires.day}/${expires.month}/${expires.year}.',
    );

    if (mounted) await _loadSubscription();
  }

  Future<void> _cancelSubscription() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancel Subscription',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.titleDark)),
        content: const Text(
            'Are you sure you want to cancel your current plan? You can choose a new one afterwards.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Plan',
                style: TextStyle(color: AppColors.textGray)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Cancel Plan'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await FirebaseFirestore.instance
        .collection('owners')
        .doc(_uid)
        .update({'subscription': FieldValue.delete()});

    if (mounted) await _loadSubscription();
  }

  void _showThankYouDialog(_Plan plan) {
    final email = FirebaseAuth.instance.currentUser?.email ?? 'your email';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: AppColors.green, size: 36),
            ),
            const SizedBox(height: 16),
            const Text(
              'Payment Successful!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.titleDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Your ${plan.name} plan is now active.',
              style: const TextStyle(fontSize: 14, color: AppColors.textGray),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'An invoice has been sent to $email.',
              style: const TextStyle(fontSize: 13, color: AppColors.textGray),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.sageDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Done',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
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
        leading: const BackButton(color: AppColors.titleDark),
        title: const Text(
          'Subscription Plan',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.titleDark,
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.sageDark))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  ClipOval(
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 100,
                      height: 100,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Current subscription status banner ─────────────
                  if (_subscription != null) ...[
                    _StatusBanner(
                      subscription: _subscription!,
                      onCancel: _subscription!['status'] == 'active'
                          ? _cancelSubscription
                          : null,
                    ),
                    const SizedBox(height: 24),
                  ],

                  const Text(
                    'Available Packages',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleDark,
                    ),
                  ),
                  const SizedBox(height: 24),

                  ..._plans.map(
                    (plan) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _PlanCard(
                        plan: plan,
                        currentSubscription: _subscription,
                        onPaymentRequested: (method) async {
                          await _submitPaymentRequest(plan, method);
                        },
                        onSubscribed: () => _showThankYouDialog(plan),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// ── Status banner ─────────────────────────────────────────────────────────────

class _StatusBanner extends StatelessWidget {
  final Map<String, dynamic> subscription;
  final VoidCallback? onCancel;
  const _StatusBanner({required this.subscription, this.onCancel});

  @override
  Widget build(BuildContext context) {
    final status = subscription['status'] as String? ?? 'pending';
    final plan   = subscription['plan'] as String? ?? '';
    final label  = subscription['label'] as String? ?? '';

    Color bgColor;
    Color textColor;
    IconData icon;
    String title;
    String subtitle;

    switch (status) {
      case 'active':
        bgColor   = AppColors.greenLight;
        textColor = AppColors.green;
        icon      = Icons.check_circle_outline;
        title     = 'Subscription Active';
        final exp = subscription['expiresAt'];
        subtitle  = exp != null
            ? 'Expires: ${_formatDate(exp)}'
            : '$plan — $label';
        break;
      case 'pending':
        bgColor   = const Color(0xFFFFF8E1);
        textColor = const Color(0xFFF59E0B);
        icon      = Icons.hourglass_top_outlined;
        title     = 'Payment Pending';
        subtitle  = '$plan — $label · Awaiting confirmation';
        break;
      case 'expired':
        bgColor   = AppColors.redLight;
        textColor = AppColors.error;
        icon      = Icons.cancel_outlined;
        title     = 'Subscription Expired';
        subtitle  = 'Please renew your plan below';
        break;
      default:
        bgColor   = AppColors.background;
        textColor = AppColors.textGray;
        icon      = Icons.info_outline;
        title     = 'No Active Plan';
        subtitle  = 'Choose a plan below to get started';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: textColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textColor)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(fontSize: 12, color: textColor)),
              ],
            ),
          ),
          if (onCancel != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onCancel,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.red, size: 18),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return '${d.day}/${d.month}/${d.year}';
    }
    return '';
  }
}

// ── Plan model ────────────────────────────────────────────────────────────────

class _Plan {
  final String name;
  final String label;
  final String price;
  final int amount;
  final int durationMonths;
  const _Plan(this.name, this.label, this.price, this.amount,
      this.durationMonths);
}

// ── Plan card ─────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final _Plan plan;
  final Map<String, dynamic>? currentSubscription;
  final Future<void> Function(String method) onPaymentRequested;
  final VoidCallback? onSubscribed;

  const _PlanCard({
    required this.plan,
    required this.currentSubscription,
    required this.onPaymentRequested,
    this.onSubscribed,
  });

  bool get _isCurrentPlan =>
      currentSubscription?['plan'] == plan.name &&
      (currentSubscription?['status'] == 'active' ||
          currentSubscription?['status'] == 'pending');

  bool get _isLocked =>
      currentSubscription?['status'] == 'active' && !_isCurrentPlan;

  void _showPayment(BuildContext context) {
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PaymentSheet(
        plan: plan,
        onPaymentRequested: onPaymentRequested,
      ),
    ).then((paid) {
      if (paid == true) onSubscribed?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: _isCurrentPlan
            ? Border.all(color: AppColors.sageDark, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${plan.name} — ${plan.label}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.titleDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      plan.price,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textGray),
                    ),
                  ],
                ),
              ),
              if (_isCurrentPlan)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: currentSubscription?['status'] == 'active'
                        ? AppColors.greenLight
                        : const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    currentSubscription?['status'] == 'active'
                        ? 'Active'
                        : 'Pending',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: currentSubscription?['status'] == 'active'
                          ? AppColors.green
                          : const Color(0xFFF59E0B),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_isCurrentPlan || _isLocked) ? null : () => _showPayment(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isCurrentPlan
                    ? AppColors.inputBorder
                    : _isLocked
                        ? AppColors.inputBorder
                        : const Color(0xFFF5E6C0),
                foregroundColor: AppColors.titleDark,
                disabledBackgroundColor: AppColors.inputBorder,
                disabledForegroundColor: AppColors.textGray,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                _isCurrentPlan ? 'Current Plan' : _isLocked ? 'Unavailable' : 'Subscribe',
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Payment bottom sheet ──────────────────────────────────────────────────────

class _PaymentSheet extends StatefulWidget {
  final _Plan plan;
  final Future<void> Function(String method) onPaymentRequested;

  const _PaymentSheet({
    required this.plan,
    required this.onPaymentRequested,
  });

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  bool _submitting = false;

  Future<void> _pay(String method) async {
    setState(() => _submitting = true);
    await widget.onPaymentRequested(method);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Plan info ─────────────────────────────────────────────
          Row(
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 48,
                  height: 48,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.plan.name} — ${widget.plan.label}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleDark,
                    ),
                  ),
                  const Text('Subscription',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.textGray)),
                  Text(widget.plan.price,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textGray)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline,
                    color: Color(0xFFF59E0B), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your subscription will be activated immediately upon payment.',
                    style:
                        TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 16),
          const Text(
            'Payment methods',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 20),

          // ── Apple Pay ─────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : () => _pay('Apple Pay'),
              icon: const Icon(Icons.apple, size: 24),
              label: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Pay',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: const [
              Expanded(child: Divider(color: AppColors.divider)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('or pay using',
                    style: TextStyle(
                        color: AppColors.textGray, fontSize: 13)),
              ),
              Expanded(child: Divider(color: AppColors.divider)),
            ],
          ),
          const SizedBox(height: 20),

          // ── Visa + Mastercard ─────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _submitting ? null : () => _pay('Visa'),
                child: _VisaLogo(),
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: _submitting ? null : () => _pay('Mastercard'),
                child: _MastercardLogo(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Visa logo ─────────────────────────────────────────────────────────────────

class _VisaLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'VISA',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: Color(0xFF1A1F71),
          fontStyle: FontStyle.italic,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

// ── Mastercard logo ───────────────────────────────────────────────────────────

class _MastercardLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SizedBox(
        width: 52,
        height: 32,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 0,
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFEB001B),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              right: 0,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFF79E1B).withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
