import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final bool showAccent;

  const SectionHeader(this.title, {super.key, this.showAccent = false});

  @override
  Widget build(BuildContext context) {
    if (!showAccent) {
      return Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
          color: AppColors.titleDark,
        ),
      );
    }

    return Row(
      children: [
        Container(width: 24, height: 3, color: AppColors.sageDark),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: AppColors.titleDark,
          ),
        ),
      ],
    );
  }
}
