import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/planner_task.dart';

class PlannerPriorityGlyph extends StatelessWidget {
  const PlannerPriorityGlyph({
    super.key,
    required this.priority,
    required this.color,
    this.size = 22,
  });

  final TaskPriority priority;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _PriorityPainter(priority: priority, color: color),
    ),
  );
}

class _PriorityPainter extends CustomPainter {
  const _PriorityPainter({required this.priority, required this.color});

  final TaskPriority priority;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .095
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);
    switch (priority) {
      case TaskPriority.unimportant:
        canvas.drawCircle(center, size.width * .26, stroke);
        canvas.drawCircle(center, size.width * .075, fill);
      case TaskPriority.medium:
        final path = Path()
          ..moveTo(size.width * .22, size.height * .68)
          ..quadraticBezierTo(
            size.width * .46,
            size.height * .16,
            size.width * .77,
            size.height * .35,
          )
          ..quadraticBezierTo(
            size.width * .83,
            size.height * .65,
            size.width * .54,
            size.height * .78,
          );
        canvas.drawPath(path, stroke);
        canvas.drawCircle(
          Offset(size.width * .23, size.height * .69),
          size.width * .07,
          fill,
        );
      case TaskPriority.important:
        final path = Path()
          ..moveTo(size.width * .5, size.height * .12)
          ..lineTo(size.width * .82, size.height * .74)
          ..quadraticBezierTo(
            size.width * .84,
            size.height * .84,
            size.width * .72,
            size.height * .84,
          )
          ..lineTo(size.width * .28, size.height * .84)
          ..quadraticBezierTo(
            size.width * .16,
            size.height * .84,
            size.width * .18,
            size.height * .74,
          )
          ..close();
        canvas.drawPath(path, stroke);
        canvas.drawLine(
          Offset(size.width * .5, size.height * .36),
          Offset(size.width * .5, size.height * .59),
          stroke,
        );
        canvas.drawCircle(
          Offset(size.width * .5, size.height * .72),
          size.width * .055,
          fill,
        );
      case TaskPriority.critical:
        final rays = 8;
        for (var index = 0; index < rays; index++) {
          final angle = math.pi * 2 * index / rays - math.pi / 2;
          final inner = Offset(
            center.dx + math.cos(angle) * size.width * .30,
            center.dy + math.sin(angle) * size.width * .30,
          );
          final outer = Offset(
            center.dx + math.cos(angle) * size.width * .43,
            center.dy + math.sin(angle) * size.width * .43,
          );
          canvas.drawLine(inner, outer, stroke);
        }
        canvas.drawCircle(center, size.width * .22, stroke);
        canvas.drawCircle(center, size.width * .075, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _PriorityPainter oldDelegate) =>
      oldDelegate.priority != priority || oldDelegate.color != color;
}

class PlannerBrandMark extends StatelessWidget {
  const PlannerBrandMark({super.key, this.size = 46});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _BrandPainter(
        primary: Theme.of(context).colorScheme.primary,
        foreground: Theme.of(context).colorScheme.surface,
      ),
    ),
  );
}

class _BrandPainter extends CustomPainter {
  const _BrandPainter({required this.primary, required this.foreground});

  final Color primary;
  final Color foreground;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(size.width * .42),
      topRight: Radius.circular(size.width * .22),
      bottomLeft: Radius.circular(size.width * .22),
      bottomRight: Radius.circular(size.width * .42),
    );
    canvas.drawRRect(shape, Paint()..color = primary);
    final stroke = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * .27, size.height * .53)
      ..lineTo(size.width * .43, size.height * .68)
      ..lineTo(size.width * .74, size.height * .34);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _BrandPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.foreground != foreground;
}
