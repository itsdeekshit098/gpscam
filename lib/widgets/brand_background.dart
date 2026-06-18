import 'package:flutter/material.dart';

class BrandBackground extends StatelessWidget {
  const BrandBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8FBFF), Color(0xFFEFF6FF), Color(0xFFFFFFFF)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/login_map_bg.png',
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
          ),
          const Positioned.fill(
            child: CustomPaint(painter: SoftBackgroundPainter()),
          ),
        ],
      ),
    );
  }
}

class SoftBackgroundPainter extends CustomPainter {
  const SoftBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final haloPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFF4A9DFF).withValues(alpha: 0.10),
              const Color(0xFF4A9DFF).withValues(alpha: 0.00),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width / 2, size.height * 0.24),
              radius: size.width * 0.38,
            ),
          );

    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.24),
      size.width * 0.38,
      haloPaint,
    );

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.78);
    for (var row = 0; row < 5; row++) {
      for (var column = 0; column < 6; column++) {
        canvas.drawCircle(
          Offset(18 + column * 18, 64 + row * 18),
          3.8,
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
