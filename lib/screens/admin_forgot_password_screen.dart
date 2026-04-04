import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

class AdminForgotPasswordScreen extends StatefulWidget {
  const AdminForgotPasswordScreen({super.key});

  @override
  State<AdminForgotPasswordScreen> createState() =>
      _AdminForgotPasswordScreenState();
}

class _AdminForgotPasswordScreenState
    extends State<AdminForgotPasswordScreen> {
  // 1 = email, 2 = OTP, 3 = new password, 4 = done
  int _step = 1;

  final _emailCtrl = TextEditingController();
  final List<TextEditingController> _otpCtrl =
      List.generate(5, (_) => TextEditingController());
  final List<FocusNode> _otpFocus = List.generate(5, (_) => FocusNode());
  final _passCtrl  = TextEditingController();
  final _pass2Ctrl = TextEditingController();

  bool _showPass  = false;
  bool _showPass2 = false;
  bool _mismatch  = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    for (final c in _otpCtrl) c.dispose();
    for (final f in _otpFocus) f.dispose();
    _passCtrl.dispose();
    _pass2Ctrl.dispose();
    super.dispose();
  }

  int get _strength {
    final len = _passCtrl.text.length;
    if (len == 0) return 0;
    if (len < 4) return 1;
    if (len < 8) return 2;
    return 3;
  }

  Color get _strengthColor {
    switch (_strength) {
      case 1: return AppColors.error;
      case 2: return AppColors.adminOrange;
      case 3: return AppColors.green;
      default: return AppColors.inputBorder;
    }
  }

  String get _strengthLabel {
    switch (_strength) {
      case 1: return 'Weak';
      case 2: return 'Fair';
      case 3: return 'Strong';
      default: return '';
    }
  }

  void _next() {
    if (_step == 1) {
      if (_emailCtrl.text.trim().isEmpty) return;
      setState(() => _step = 2);
    } else if (_step == 2) {
      final code = _otpCtrl.map((c) => c.text).join();
      if (code.length < 5) return;
      setState(() => _step = 3);
    } else if (_step == 3) {
      final p  = _passCtrl.text;
      final p2 = _pass2Ctrl.text;
      if (p.length < 8) return;
      if (p != p2) { setState(() => _mismatch = true); return; }
      setState(() { _mismatch = false; _step = 4; });
    }
  }

  void _back() {
    if (_step == 1) Navigator.pop(context);
    else setState(() => _step -= 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _buildStep(),
          ),
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 1:
        return _StepEmail(
          key: const ValueKey(1),
          emailCtrl: _emailCtrl,
          onNext: _next,
          onBack: _back,
          stepDots: _stepDots(0),
        );
      case 2:
        return _StepOtp(
          key: const ValueKey(2),
          email: _emailCtrl.text,
          controllers: _otpCtrl,
          focusNodes: _otpFocus,
          onNext: _next,
          onBack: _back,
          stepDots: _stepDots(1),
        );
      case 3:
        return _StepPassword(
          key: const ValueKey(3),
          passCtrl: _passCtrl,
          pass2Ctrl: _pass2Ctrl,
          showPass: _showPass,
          showPass2: _showPass2,
          mismatch: _mismatch,
          strength: _strength,
          strengthColor: _strengthColor,
          strengthLabel: _strengthLabel,
          onTogglePass: () => setState(() => _showPass = !_showPass),
          onTogglePass2: () => setState(() => _showPass2 = !_showPass2),
          onChanged: () => setState(() {
            _mismatch = _pass2Ctrl.text.isNotEmpty &&
                _passCtrl.text != _pass2Ctrl.text;
          }),
          onNext: _next,
          onBack: _back,
          stepDots: _stepDots(2),
        );
      default:
        return _StepDone(
          key: const ValueKey(4),
          onBack: () => Navigator.popUntil(context, (r) => r.isFirst),
        );
    }
  }

  Widget _stepDots(int active) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: i == active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: i == active
                ? AppColors.adminOrange
                : AppColors.inputBorder,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

// ── Shared field decoration ────────────────────────────────────
InputDecoration _adminFieldDeco(String hint, {Widget? suffix}) {
  return InputDecoration(
    hintText: hint,
    hintStyle:
        const TextStyle(color: AppColors.placeholder, fontSize: 14),
    suffixIcon: suffix,
    filled: true,
    fillColor: const Color(0xFFF5F5F5),
    contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide:
          const BorderSide(color: AppColors.adminOrange, width: 1.5),
    ),
  );
}

// ── Step 1: Email ──────────────────────────────────────────────
class _StepEmail extends StatelessWidget {
  final TextEditingController emailCtrl;
  final VoidCallback onNext, onBack;
  final Widget stepDots;

  const _StepEmail({
    super.key,
    required this.emailCtrl,
    required this.onNext,
    required this.onBack,
    required this.stepDots,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onBack,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chevron_left, color: AppColors.titleDark, size: 20),
              Text(
                'Back to Login',
                style: TextStyle(
                    fontSize: 14, color: AppColors.titleDark),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE8EFF0),
                  border: Border.all(
                      color: const Color(0xFFCDD9DB), width: 2),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                    color: AppColors.adminOrange,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.key,
                      color: Colors.white, size: 14),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        stepDots,
        const SizedBox(height: 24),
        const Center(
          child: Text(
            'Forgot Password?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.titleDark,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text(
            "No worries! Enter your registered email and we'll send you a reset code.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textGray),
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Email Address',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.titleDark),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: _adminFieldDeco(
            'admin@biteride.com',
            suffix: const Icon(Icons.mail_outline,
                color: AppColors.iconGray, size: 20),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: const Text(
              'Send Reset Code',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Step 2: OTP ────────────────────────────────────────────────
class _StepOtp extends StatelessWidget {
  final String email;
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final VoidCallback onNext, onBack;
  final Widget stepDots;

  const _StepOtp({
    super.key,
    required this.email,
    required this.controllers,
    required this.focusNodes,
    required this.onNext,
    required this.onBack,
    required this.stepDots,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onBack,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chevron_left,
                  color: AppColors.titleDark, size: 20),
              Text('Back',
                  style: TextStyle(
                      fontSize: 14, color: AppColors.titleDark)),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Center(child: stepDots),
        const SizedBox(height: 24),
        const Center(
          child: Text(
            'Check your email',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.titleDark,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'We sent a verification code to\n$email',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textGray),
          ),
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) {
            return Container(
              width: 48,
              height: 56,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              child: TextField(
                controller: controllers[i],
                focusNode: focusNodes[i],
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                maxLength: 1,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.titleDark,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: const Color(0xFFF5F5F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                        color: AppColors.adminOrange, width: 1.5),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (v) {
                  if (v.isNotEmpty && i < 4) {
                    FocusScope.of(focusNodes[i].context!)
                        .requestFocus(focusNodes[i + 1]);
                  } else if (v.isEmpty && i > 0) {
                    FocusScope.of(focusNodes[i].context!)
                        .requestFocus(focusNodes[i - 1]);
                  }
                },
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: () {},
            child: const Text(
              "Didn't receive the code? Resend",
              style: TextStyle(
                color: AppColors.adminOrange,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: const Text(
              'Verify Code',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Step 3: New Password ───────────────────────────────────────
class _StepPassword extends StatelessWidget {
  final TextEditingController passCtrl, pass2Ctrl;
  final bool showPass, showPass2, mismatch;
  final int strength;
  final Color strengthColor;
  final String strengthLabel;
  final VoidCallback onTogglePass, onTogglePass2, onChanged, onNext,
      onBack;
  final Widget stepDots;

  const _StepPassword({
    super.key,
    required this.passCtrl,
    required this.pass2Ctrl,
    required this.showPass,
    required this.showPass2,
    required this.mismatch,
    required this.strength,
    required this.strengthColor,
    required this.strengthLabel,
    required this.onTogglePass,
    required this.onTogglePass2,
    required this.onChanged,
    required this.onNext,
    required this.onBack,
    required this.stepDots,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onBack,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chevron_left,
                  color: AppColors.titleDark, size: 20),
              Text('Back',
                  style: TextStyle(
                      fontSize: 14, color: AppColors.titleDark)),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Center(child: stepDots),
        const SizedBox(height: 24),
        const Center(
          child: Text(
            'Create new password',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.titleDark,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text(
            'Min. 8 characters',
            style: TextStyle(
                fontSize: 13, color: AppColors.textGray),
          ),
        ),
        const SizedBox(height: 28),
        const Text('New Password',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.titleDark)),
        const SizedBox(height: 8),
        TextField(
          controller: passCtrl,
          obscureText: !showPass,
          onChanged: (_) => onChanged(),
          decoration: _adminFieldDeco(
            '••••••••',
            suffix: IconButton(
              icon: Icon(
                showPass
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.iconGray,
                size: 20,
              ),
              onPressed: onTogglePass,
            ),
          ),
        ),
        if (strength > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: strength / 3,
                    backgroundColor: AppColors.inputBorder,
                    color: strengthColor,
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                strengthLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: strengthColor,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        const Text('Confirm Password',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.titleDark)),
        const SizedBox(height: 8),
        TextField(
          controller: pass2Ctrl,
          obscureText: !showPass2,
          onChanged: (_) => onChanged(),
          decoration: _adminFieldDeco(
            '••••••••',
            suffix: IconButton(
              icon: Icon(
                showPass2
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.iconGray,
                size: 20,
              ),
              onPressed: onTogglePass2,
            ),
          ),
        ),
        if (mismatch)
          const Padding(
            padding: EdgeInsets.only(top: 4, left: 4),
            child: Text(
              'Passwords do not match',
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: const Text(
              'Reset Password',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Step 4: Done ───────────────────────────────────────────────
class _StepDone extends StatelessWidget {
  final VoidCallback onBack;
  const _StepDone({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 80),
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.adminOrange,
            boxShadow: [
              BoxShadow(
                color: AppColors.adminOrange.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.check_rounded,
              size: 46, color: Colors.white),
        ),
        const SizedBox(height: 24),
        const Text(
          'Password Reset!',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.titleDark,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Your password has been\nsuccessfully updated.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 14, color: AppColors.textGray),
        ),
        const SizedBox(height: 36),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: onBack,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: const Text(
              'Back to Login',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}
