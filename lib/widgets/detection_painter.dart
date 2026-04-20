// components/detection_painter.dart
import 'package:flutter/material.dart';
import '../models/detection_result.dart';

class DetectionPainter extends CustomPainter {
  final List<DetectionResult> detections;
  final int imageWidth;
  final int imageHeight;
  final bool showLabels;
  final bool showConf;
  final double strokeWidth;

  DetectionPainter({
    required this.detections,
    required this.imageWidth,
    required this.imageHeight,
    this.showLabels = true,
    this.showConf = true,
    this.strokeWidth = 3.0,
  });

  static const List<Color> _classColors = [
    Color(0xFF1f77b4), // Blue
    Color(0xFFff7f0e), // Orange
    Color(0xFF2ca02c), // Green
    Color(0xFFd62728), // Red
    Color(0xFF9467bd), // Purple
    Color(0xFF8c564b), // Brown
    Color(0xFFe377c2), // Pink
    Color(0xFF7f7f7f), // Gray
    Color(0xFFbcbd22), // Olive
    Color(0xFF17becf), // Cyan
  ];

  Color _getClassColor(int classId) {
    return _classColors[classId % _classColors.length];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / imageWidth;
    final scaleY = size.height / imageHeight;

    for (var det in detections) {
      final color = _getClassColor(det.classId);

      // Hitung bounding box dengan scale
      final x1 = det.x1 * scaleX;
      final y1 = det.y1 * scaleY;
      final x2 = det.x2 * scaleX;
      final y2 = det.y2 * scaleY;

      final rect = Rect.fromLTRB(x1, y1, x2, y2);

      // Glow effect
      final glowPaint = Paint()
        ..color = color.withOpacity(0.3)
        ..strokeWidth = strokeWidth + 4
        ..style = PaintingStyle.stroke
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.0);

      // Main box
      final boxPaint = Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawRect(rect, glowPaint);
      canvas.drawRect(rect, boxPaint);

      // Confidence circle
      if (showConf) {
        final confCircleSize = 24.0;
        final confX = x1 + strokeWidth;
        final confY = y1 - confCircleSize - strokeWidth;

        final confPaint = Paint()
          ..color = color.withOpacity(0.9)
          ..style = PaintingStyle.fill;

        canvas.drawCircle(Offset(confX, confY), confCircleSize / 2, confPaint);

        final confText = TextPainter(
          text: TextSpan(
            text: '${(det.confidence * 100).toStringAsFixed(0)}%',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        confText.layout();
        confText.paint(canvas, Offset(confX - 10, confY - 6));
      }

      // Class label
      if (showLabels) {
        final labelText = det.className;
        final labelSpan = TextSpan(
          text: labelText,
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        );

        final labelPainter = TextPainter(
          text: labelSpan,
          textDirection: TextDirection.ltr,
        );
        labelPainter.layout();

        final labelBgHeight = labelPainter.height + 12;
        final labelBgWidth = labelPainter.width + 16;
        final labelBgRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x1 + strokeWidth, y1 - labelBgHeight - strokeWidth, labelBgWidth, labelBgHeight),
          Radius.circular(8),
        );

        final bgPaint = Paint()
          ..color = color.withOpacity(0.95)
          ..style = PaintingStyle.fill;

        canvas.drawRRect(labelBgRect, bgPaint);
        labelPainter.paint(canvas, Offset(x1 + strokeWidth + 8, y1 - labelBgHeight - strokeWidth + 4));
      }

      // Corner markers
      final cornerSize = 6.0;
      final cornerPaint = Paint()..color = color..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(x1, y1), cornerSize, cornerPaint);
      canvas.drawCircle(Offset(x2, y1), cornerSize, cornerPaint);
      canvas.drawCircle(Offset(x1, y2), cornerSize, cornerPaint);
      canvas.drawCircle(Offset(x2, y2), cornerSize, cornerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}