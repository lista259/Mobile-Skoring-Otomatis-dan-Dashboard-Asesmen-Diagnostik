import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:math' as math;
import 'package:ljk2/models/yolo_detector.dart';

class YOLODetailScreen extends StatefulWidget {
  final String imagePath;
  final Map<String, dynamic> yoloData;
  final Function(Map<String, dynamic>) onSave;
  final VoidCallback onBack;

  const YOLODetailScreen({
    super.key,
    required this.imagePath,
    required this.yoloData,
    required this.onSave,
    required this.onBack,
  });

  @override
  State<YOLODetailScreen> createState() => _YOLODetailScreenState();
}

class _YOLODetailScreenState extends State<YOLODetailScreen> {
  late TextEditingController nameController;
  late TextEditingController noteController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.yoloData['name'] ?? '');
    noteController = TextEditingController(text: widget.yoloData['note'] ?? '');
  }

  @override
  void dispose() {
    nameController.dispose();
    noteController.dispose();
    super.dispose();
  }

  // 🎨 Draw bounding boxes
  Future<ui.Image> _drawDetections(ui.Image image, List detections) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Draw image
    final paint = Paint()..filterQuality = FilterQuality.high;
    canvas.drawImage(image, Offset.zero, paint);

    // Draw boxes
    for (var detection in detections) {
      final bbox = detection['bbox'] as List<double>;
      final conf = detection['confidence'];
      final className = detection['className'];

      final x1 = bbox[0].clamp(0.0, image.width.toDouble());
      final y1 = bbox[1].clamp(0.0, image.height.toDouble());
      final x2 = bbox[2].clamp(0.0, image.width.toDouble());
      final y2 = bbox[3].clamp(0.0, image.height.toDouble());

      // Box
      canvas.drawRect(
        Rect.fromLTRB(x1, y1, x2, y2),
        Paint()
          ..color = Colors.green.withOpacity(0.3)
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke,
      );

      // Label
      final textPainter = TextPainter(
        text: TextSpan(
          text: '$className ${(conf * 100).toStringAsFixed(0)}%',
          style: TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      canvas.drawRect(
        Rect.fromLTWH(x1, y1 - 24, textPainter.width + 8, 24),
        Paint()..color = Colors.green.withOpacity(0.8),
      );
      textPainter.paint(canvas, Offset(x1 + 4, y1 - 20));
    }

    final picture = recorder.endRecording();
    return picture.toImage(image.width.toInt(), image.height.toInt());
  }

  Widget _buildDetectionCard(Map<String, dynamic> detection) {
    final bbox = detection['bbox'] as List<double>;
    final conf = (detection['confidence'] * 100).toStringAsFixed(1);

    return Card(
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      color: Colors.green.withOpacity(0.1),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green,
          child: Text('${detection['classId'] + 1}'),
        ),
        title: Text(
          detection['className'],
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confidence: $conf%'),
            Text(
              'Box: ${bbox[2].toStringAsFixed(0)}x${(bbox[3] - bbox[1]).toStringAsFixed(0)} px',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: Icon(Icons.visibility, color: Colors.green),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detections = widget.yoloData['detections'] as List? ?? [];
    final count = detections.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('YOLO Detection - ${widget.yoloData['category']}'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: () {
              final savedData = {
                ...widget.yoloData,
                'name': nameController.text.trim(),
                'note': noteController.text.trim(),
              };
              widget.onSave(savedData);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 📸 Annotated Image
            Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green, width: 3),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Image.file(File(widget.imagePath), fit: BoxFit.contain),
              ),
            ),

            SizedBox(height: 20),

            // 📊 Summary Card + Student Answers + Confidence
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Confidence Summary
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.green[400]!, Colors.green[600]!],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '📦 $count Objek Terdeteksi',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Confidence: ${detections.isNotEmpty ? (detections.map((d) => (d['confidence'] as double)).reduce((a, b) => a + b) / detections.length * 100).toStringAsFixed(1) : '0.0'}%',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          Chip(
                            label: Text(widget.yoloData['category']),
                            backgroundColor: Colors.white.withOpacity(0.2),
                            labelStyle: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12),

                    // Student Answers Preview (Fixed Dummy)
                    Text(
                      '👨‍🎓 Jawaban Siswa (Auto-Fill Preview)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          ...List.generate(15, (i) {
                            final studentAnswers = (widget.yoloData['studentAnswers'] as List?) ?? [];
                            final answer = i < studentAnswers.length 
                                ? studentAnswers[i].toString()
                                : ['A', 'B', 'C', 'D'][math.Random().nextInt(5)];
                            return Padding(
                              padding: EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Q${i + 1}:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      answer.isEmpty ? '?' : answer,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue[800],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    SizedBox(height: 12),

                    // Name/Note Fields
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Nama Siswa / Label',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Catatan',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.note),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 20),

            // 📋 Detection List
            if (count > 0) ...[
              Text(
                'Daftar Objek:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              ...detections.map((detection) => _buildDetectionCard(detection)),
            ] else ...[
              Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.visibility_off, size: 64, color: Colors.grey),
                      SizedBox(height: 12),
                      Text(
                        'Tidak ada objek terdeteksi',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            SizedBox(height: 20),

            // 🔙 Back to LJK
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: Icon(Icons.edit),
                label: Text('Edit Manual (LJK)'),
                onPressed: widget.onBack,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
