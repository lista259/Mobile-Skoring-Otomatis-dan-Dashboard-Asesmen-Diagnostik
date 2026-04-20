import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'dart:math' as math;

class YOLODetector {
  Interpreter? _interpreter;
  List<String>? _labels;
  static const int _inputSize = 640;
  static const double _confidenceThreshold =
      0.25; // 🔽 Reduced for custom model
  static const double _nmsThreshold = 0.45; // Slightly relaxed

  static final YOLODetector _instance = YOLODetector._internal();
  factory YOLODetector() => _instance;
  YOLODetector._internal();

  Future<bool> loadModel() async {
    try {
      // Menggunakan interpreter options untuk performa lebih baik
      final options = InterpreterOptions();
      if (Platform.isAndroid) options.addDelegate(XNNPackDelegate());

      _interpreter = await Interpreter.fromAsset(
        'assets/model/best_float32.tflite',
        options: options,
      );

      final labelData = await rootBundle.loadString('assets/model/labels.txt');
      _labels =
          labelData.split('\n').where((l) => l.trim().isNotEmpty).toList();

      print('✅ YOLO Model loaded: ${_labels?.length} classes');
      // 📊 MODEL INFO
      if (_interpreter != null) {
        final inputShape = _interpreter!.getInputTensor(0).shape;
        final outputShape = _interpreter!.getOutputTensor(0).shape;
        print('📐 Input shape: $inputShape');
        print('📐 Output shape: $outputShape');
        print('🎯 Num classes expected: ${outputShape[1] - 4}');
      }
      return true;
    } catch (e) {
      print('❌ Model load error: $e');
      return false;
    }
  }

  Future<List<Detection>> detectImage(File imageFile) async {
    if (_interpreter == null || _labels == null) return [];

    try {
      final bytes = await imageFile.readAsBytes();
      final uiImage = await _loadImage(bytes);

      // 1. Preprocess
      final input = await _preprocessImage(uiImage);

      // 2. Prepare Output (YOLOv8 standard shape: [1, 85, 8400])
      // 85 = 4 box coordinates (cx, cy, w, h) + 81 classes (tergantung model)
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final numElements = outputShape[1]; // biasanya 85 atau 5
      final numAnchors = outputShape[2]; // biasanya 8400

      var output = List.filled(
        1 * numElements * numAnchors,
        0.0,
      ).reshape([1, numElements, numAnchors]);

      // 3. Run Inference
      _interpreter!.run(
        input.buffer.asFloat32List().reshape([1, 640, 640, 3]),
        output,
      );

      // 4. Postprocess
      final detections = _postprocess(
        output[0],
        numElements,
        numAnchors,
        uiImage.width,
        uiImage.height,
      );
      print(
        '🎉 DETECTED ${detections.length} objects (threshold: $_confidenceThreshold)',
      );
      return detections;
    } catch (e, stackTrace) {
      print('❌ Detection error: $e');
      print('📍 Stack trace: $stackTrace');
      return [];
    }
  }

  Future<ui.Image> _loadImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  Future<Float32List> _preprocessImage(ui.Image image) async {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final buffer = byteData!.buffer.asUint8List();

    final input = Float32List(_inputSize * _inputSize * 3);

    // Perbaikan koordinat resize
    for (int y = 0; y < _inputSize; y++) {
      for (int x = 0; x < _inputSize; x++) {
        final srcX = (x * image.width / _inputSize).floor();
        final srcY = (y * image.height / _inputSize).floor();
        final srcOffset = (srcY * image.width + srcX) * 4;

        final i = (y * _inputSize + x) * 3;
        input[i] = buffer[srcOffset] / 255.0; // R
        input[i + 1] = buffer[srcOffset + 1] / 255.0; // G
        input[i + 2] = buffer[srcOffset + 2] / 255.0; // B
      }
    }
    return input;
  }

  List<Detection> _postprocess(
    List<List<double>> output,
    int numElements,
    int numAnchors,
    int imgW,
    int imgH,
  ) {
    print('🔧 Postprocess: ${numElements - 4} classes, $numAnchors anchors');
    List<Detection> candidates = [];
    final int numClasses = numElements - 4;

    for (int i = 0; i < numAnchors; i++) {
      // YOLOv8: Koordinat ada di baris 0,1,2,3 untuk setiap kolom (anchor)
      double maxClassScore = 0;
      int classId = 0;

      // Cari skor kelas tertinggi
      for (int c = 0; c < numClasses; c++) {
        final score = output[4 + c][i];
        if (score > maxClassScore) {
          maxClassScore = score;
          classId = c;
        }
      }

      if (maxClassScore > _confidenceThreshold) {
        // Koordinat model YOLOv8 biasanya center_x, center_y, width, height (skala 0-640)
        double cx = output[0][i];
        double cy = output[1][i];
        double w = output[2][i];
        double h = output[3][i];

        // Skalakan ke ukuran gambar asli
        double x1 = (cx - w / 2) * imgW / _inputSize;
        double y1 = (cy - h / 2) * imgH / _inputSize;
        double x2 = (cx + w / 2) * imgW / _inputSize;
        double y2 = (cy + h / 2) * imgH / _inputSize;

        candidates.add(
          Detection(
            bbox: [x1, y1, x2, y2],
            confidence: maxClassScore,
            classId: classId,
            className: _labels![classId],
          ),
        );
      }
    }

    // Terapkan NMS (Non-Maximum Suppression)
    return _applyNMS(candidates);
  }

  List<Detection> _applyNMS(List<Detection> boxes) {
    boxes.sort((a, b) => b.confidence.compareTo(a.confidence));
    List<Detection> selected = [];

    for (var box in boxes) {
      bool keep = true;
      for (var active in selected) {
        double iou = _calculateIOU(box.bbox, active.bbox);
        if (iou > _nmsThreshold) {
          keep = false;
          break;
        }
      }
      if (keep) {
        selected.add(box);
      }
      if (selected.length >= 50) break; // Increased limit for dense LJK sheets
    }
    return selected;
  }

  double _calculateIOU(List<double> box1, List<double> box2) {
    double x1 = math.max(box1[0], box2[0]);
    double y1 = math.max(box1[1], box2[1]);
    double x2 = math.min(box1[2], box2[2]);
    double y2 = math.min(box1[3], box2[3]);

    double intersection = math.max(0, x2 - x1) * math.max(0, y2 - y1);
    double area1 = (box1[2] - box1[0]) * (box1[3] - box1[1]);
    double area2 = (box2[2] - box2[0]) * (box2[3] - box2[1]);

    return intersection / (area1 + area2 - intersection);
  }

  void dispose() {
    _interpreter?.close();
  }
}

class Detection {
  final List<double> bbox; // [x1, y1, x2, y2]
  final double confidence;
  final int classId;
  final String className;

  Detection({
    required this.bbox,
    required this.confidence,
    required this.classId,
    required this.className,
  });

  Map<String, dynamic> toJson() => {
    'bbox': bbox,
    'confidence': confidence,
    'classId': classId,
    'className': className,
  };
}
