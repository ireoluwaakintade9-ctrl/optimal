import 'dart:math' as math;

import 'package:flutter/material.dart';

enum OptimalNavigationSymbol { lyra, classes, research }

/// A small, original navigation-symbol family for OPTIMAL.
/// Lyra is a compass-like learning spark; Classes is a connected learning
/// space; Research is an open route toward a discovery point.
class OptimalNavigationIcon extends StatelessWidget {
  const OptimalNavigationIcon({
    super.key,
    required this.symbol,
    required this.selected,
  });

  final OptimalNavigationSymbol symbol;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = selected ? colors.primary : colors.onSurfaceVariant;
    return Semantics(
      excludeSemantics: true,
      child: CustomPaint(
        size: const Size(27, 27),
        painter: _OptimalNavigationPainter(
          symbol: symbol,
          color: color,
          selected: selected,
        ),
      ),
    );
  }
}

class _OptimalNavigationPainter extends CustomPainter {
  const _OptimalNavigationPainter({
    required this.symbol,
    required this.color,
    required this.selected,
  });

  final OptimalNavigationSymbol symbol;
  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    if (selected) {
      canvas.drawCircle(
        center,
        12.7,
        Paint()..color = color.withValues(alpha: .13),
      );
    }
    switch (symbol) {
      case OptimalNavigationSymbol.lyra:
        _drawLyra(canvas, center);
      case OptimalNavigationSymbol.classes:
        _drawClasses(canvas, center);
      case OptimalNavigationSymbol.research:
        _drawResearch(canvas, center);
    }
  }

  void _drawLyra(Canvas canvas, Offset center) {
    final fill = Paint()..color = color;
    final soft = Paint()..color = color.withValues(alpha: .36);
    final star = Path();
    for (var point = 0; point < 16; point++) {
      final angle = -math.pi / 2 + point * math.pi / 8;
      final radius = point.isEven ? 10.0 : 4.1;
      final offset = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      if (point == 0) {
        star.moveTo(offset.dx, offset.dy);
      } else {
        star.lineTo(offset.dx, offset.dy);
      }
    }
    star.close();
    canvas.drawPath(star, fill);
    canvas.drawCircle(center, 2.3, Paint()..color = Colors.white);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 12.2),
      math.pi * .16,
      math.pi * .42,
      false,
      soft..style = PaintingStyle.stroke..strokeWidth = 1.25,
    );
  }

  void _drawClasses(Canvas canvas, Offset center) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.85
      ..strokeCap = StrokeCap.round;
    final nodes = [
      Offset(center.dx - 7.2, center.dy - 5.5),
      Offset(center.dx + 7.2, center.dy - 5.5),
      Offset(center.dx, center.dy + 7.2),
    ];
    canvas.drawLine(nodes[0], nodes[1], line);
    canvas.drawLine(nodes[0], nodes[2], line);
    canvas.drawLine(nodes[1], nodes[2], line);
    for (final node in nodes) {
      canvas.drawCircle(node, 4.2, Paint()..color = color.withValues(alpha: .18));
      canvas.drawCircle(node, 2.55, Paint()..color = color);
    }
    canvas.drawCircle(center, 1.2, Paint()..color = Colors.white);
  }

  void _drawResearch(Canvas canvas, Offset center) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(center.dx - 9, center.dy + 8)
      ..cubicTo(center.dx - 3, center.dy + 8, center.dx - 5, center.dy - 5,
          center.dx + 1, center.dy - 4)
      ..cubicTo(center.dx + 5, center.dy - 3, center.dx + 3, center.dy + 5,
          center.dx + 8, center.dy + 4);
    canvas.drawPath(path, stroke);
    canvas.drawCircle(Offset(center.dx - 9, center.dy + 8), 2.3, Paint()..color = color);
    final target = Offset(center.dx + 8, center.dy - 7);
    canvas.drawCircle(target, 4.5, Paint()..color = color.withValues(alpha: .18));
    canvas.drawCircle(target, 2.55, Paint()..color = color);
    canvas.drawCircle(target, .9, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _OptimalNavigationPainter oldDelegate) =>
      oldDelegate.symbol != symbol ||
      oldDelegate.color != color ||
      oldDelegate.selected != selected;
}
