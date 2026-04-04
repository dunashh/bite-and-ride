import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFFDDE5E0);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color white = Color(0xFFFFFFFF);

  static const Color titleDark = Color(0xFF2C2C2C);
  static const Color labelDark = Color(0xFF3A3A3A);
  static const Color textGray = Color(0xFF666666);
  static const Color placeholder = Color(0xFFA0A0A0);
  static const Color iconGray = Color(0xFF6B7778);
  static const Color inputBorder = Color(0xFFCFCFCF);

  static const Color sageDark = Color(0xFF5F8F8B);
  static const Color sageLight = Color(0xFF5F8F8B);

  static const Color buttonYellow = Color(0xFFF2D96B);
  static const Color buttonYellowEnd = Color(0xFFDDBE3F);

  static const Color circleGreenStart = Color(0xFF9FC8C0);
  static const Color circleYellowMid = Color(0xFFF2D96B);
  static const Color circleBorder = Color(0xFF8FB8B0);
  static const Color divider = Color(0xFFCFCFCF);

  static const Color error = Color(0xFFE53935);

  // Admin panel new theme
  static const Color adminBg     = Color(0xFFFEF6ED);
  static const Color adminOrange = Color(0xFFF5A320);

  // Admin panel status colours
  static const Color green      = Color(0xFF388E3C);
  static const Color greenLight = Color(0xFFE8F5E9);
  static const Color blue       = Color(0xFF1565C0);
  static const Color blueLight  = Color(0xFFE3F2FD);
  static const Color redLight   = Color(0xFFFFEBEE);
}

InputDecoration appInputDecoration({
  required String hint,
  required IconData prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.placeholder, fontSize: 14),
    prefixIcon: Icon(prefixIcon, color: AppColors.iconGray, size: 20),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: AppColors.cardBackground,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
      borderSide: const BorderSide(color: AppColors.sageDark, width: 1.5),
    ),
  );
}
