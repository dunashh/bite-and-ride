import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import 'customer_signup_screen.dart';
import 'owner_login_page.dart';
import 'admin_login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),

            // Logo — bigger, clipped cleanly
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/logo.png',
                width: 130,
                height: 130,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 16),

            // Title — Playfair Display serif
            Text(
              'Welcome to',
              style: GoogleFonts.playfairDisplay(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                color: AppColors.sageDark,
              ),
            ),
            Text(
              'Bite & Ride',
              style: GoogleFonts.playfairDisplay(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                color: AppColors.sageDark,
              ),
            ),
            const SizedBox(height: 28),

            // Bottom card
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                  children: [
                    const SizedBox(height: 28),

                    // "I'm"
                    Text(
                      "I'm",
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.sageDark,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Row: Owner + Customer
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _RoleCircle(
                          icon: Icons.local_shipping_outlined,
                          label: 'Owner',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const OwnerLoginPage(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        _RoleCircle(
                          icon: Icons.person_outline,
                          label: 'Customer',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CustomerSignupScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Admin — centered below
                    _RoleCircle(
                      icon: Icons.shield_outlined,
                      label: 'Admin',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminLoginScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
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
}

// ── Role circle — gradient circle with icon + label ───────────────────────────

class _RoleCircle extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _RoleCircle({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment(-0.6, -0.8),
                end: Alignment(0.6, 0.8),
                colors: [
                  AppColors.circleGreenStart,
                  AppColors.circleYellowMid,
                ],
              ),
              border: Border.all(color: AppColors.circleBorder, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, size: 48, color: AppColors.iconGray),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.sageDark,
            ),
          ),
        ],
      ),
    );
  }
}
