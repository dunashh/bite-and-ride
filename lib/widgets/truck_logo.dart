import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class TruckLogo extends StatelessWidget {
  final double size;
  const TruckLogo({super.key, this.size = 110});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.circleGreenStart.withValues(alpha: 0.2),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.circleBorder, width: 2),
      ),
      child: ClipOval(
        child: CustomPaint(
          size: Size(size, size),
          painter: _TruckPainter(),
        ),
      ),
    );
  }
}

class _TruckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final bodyPaint   = Paint()..color = AppColors.buttonYellow;
    final roofPaint   = Paint()..color = AppColors.buttonYellowEnd;
    final windowPaint = Paint()..color = AppColors.circleGreenStart.withValues(alpha: 0.7);
    final wheelPaint  = Paint()..color = AppColors.titleDark;
    final rimPaint    = Paint()..color = AppColors.inputBorder;
    final doorPaint   = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final stripePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 3;

    // Body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 36, cy - 14, 72, 30),
        const Radius.circular(6),
      ),
      bodyPaint,
    );

    // Cab
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 16, cy - 20, 26, 24),
        const Radius.circular(5),
      ),
      roofPaint,
    );

    // Cab window
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 20, cy - 17, 16, 10),
        const Radius.circular(3),
      ),
      windowPaint,
    );

    // Serving window
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 10, cy - 10, 18, 12),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.6),
    );

    // Door line
    canvas.drawLine(
      Offset(cx - 22, cy - 14),
      Offset(cx - 22, cy + 16),
      doorPaint,
    );

    // Body stripe
    canvas.drawLine(
      Offset(cx - 34, cy + 4),
      Offset(cx + 14, cy + 4),
      stripePaint,
    );

    // Wheels
    for (final wx in [cx - 20.0, cx + 26.0]) {
      canvas.drawCircle(Offset(wx, cy + 18), 9, wheelPaint);
      canvas.drawCircle(Offset(wx, cy + 18), 4, rimPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
