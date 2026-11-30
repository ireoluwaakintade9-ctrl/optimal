import 'package:flutter/material.dart';

import '../theme/optimal_theme.dart';

/// The OPTIMAL logo mark: a gradient rounded badge with three ascending
/// bars and a small dot, matching the web prototype's SVG logo.
/// This is drawn with CustomPainter so no image asset is needed yet.
/// Later, swap this for the real SVG (optimal-logo-icon.svg) using the
/// flutter_svg package if you want a pixel-perfect match.
class OptimalLogo extends StatelessWidget {
  final double size;
  const OptimalLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: OptimalColors.logoGradient,
        borderRadius: BorderRadius.circular(size * 0.23),
      ),
      child: CustomPaint(painter: _BarsPainter(), size: Size(size, size)),
    );
  }
}

class _BarsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    final w = size.width;
    final h = size.height;

    void bar(double xFrac, double yFrac, double wFrac, double hFrac) {
      final rect = Rect.fromLTWH(xFrac * w, yFrac * h, wFrac * w, hFrac * h);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(wFrac * w * 0.3)),
        paint,
      );
    }

    bar(0.27, 0.58, 0.14, 0.23);
    bar(0.43, 0.45, 0.14, 0.37);
    bar(0.59, 0.29, 0.14, 0.53);
    canvas.drawCircle(Offset(0.66 * w, 0.21 * h), 0.04 * w, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Logo + "OPTIMAL" wordmark, for the top app bar.
class OptimalWordmark extends StatelessWidget {
  const OptimalWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const OptimalLogo(size: 28),
        const SizedBox(width: 8),
        RichText(
          text: TextSpan(
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: Color(0xFF1A1640),
            ),
            children: [
              const TextSpan(text: 'OPT'),
              TextSpan(
                text: 'IMAL',
                style: TextStyle(
                  foreground: Paint()
                    ..shader = OptimalColors.logoGradient.createShader(
                      const Rect.fromLTWH(0, 0, 80, 20),
                    ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
