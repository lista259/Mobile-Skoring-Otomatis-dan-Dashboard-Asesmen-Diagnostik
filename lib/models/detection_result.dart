// models/detection_result.dart
class DetectionResult {
  final double x;
  final double y;
  final double width;
  final double height;
  final double confidence;
  final String className;
  final int classId;
  final String detectionId;

  DetectionResult({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.confidence,
    required this.className,
    required this.classId,
    required this.detectionId,
  });

  // Konversi dari JSON Roboflow
  factory DetectionResult.fromJson(Map<String, dynamic> json) {
    return DetectionResult(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      width: (json['width'] as num).toDouble(),
      height: (json['height'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
      className: json['class'] as String,
      classId: json['class_id'] as int,
      detectionId: json['detection_id'] as String,
    );
  }

  // Konversi ke JSON untuk penyimpanan
  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'confidence': confidence,
    'class': className,
    'class_id': classId,
    'detection_id': detectionId,
  };

  // Get bounding box (x1, y1, x2, y2) untuk gambar
  double get x1 => x - width / 2;
  double get y1 => y - height / 2;
  double get x2 => x + width / 2;
  double get y2 => y + height / 2;
}