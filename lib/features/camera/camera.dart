import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ljk2/models/yolo_detector.dart'; // Adjust path
import '../../../../components/popup_camera_option.dart';
import '../../../../components/popup_category.dart';

class CameraFitur {
  static final List<String> _categories = [
    'Matematika', 'IPAS','PKN', 'Bahasa Indonesia', 'PJOK',
    'Seni', 'Agama', 'Bahasa Inggris', 'Bahasa Daerah'
  ];

  static final YOLODetector detector = YOLODetector();

  static Future<void> init() async {
    await detector.loadModel();
  }

  static Future<void> show(
      BuildContext context,
      {required Function(Map<String, dynamic>) onResult}
      ) async {

    // Category
    final category = await showCategoryPopup(context, _categories);
    if (category == null) return;

    // Camera/Gallery
    final source = await showCameraOptionPopup(context);
    if (source == null) return;

    // Pick image
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      // 🏃‍♂️ AUTO DETECT
      _showLoading(context);

      try {
        print('📸 Starting YOLO detection on ${pickedFile.path}');
        final detections = await detector.detectImage(File(pickedFile.path));
        print('✅ Detection complete: ${detections.length} objects found');
        Navigator.pop(context); // Hide loading
        
        // 🆕 Exam category popup after image pick
        final selectedExam = await _showExamPopup(context);
        if (selectedExam == null) return;
        
        onResult({
          'imagePath': pickedFile.path,
          'image': pickedFile.path, // Consistent
          'category': category,

          'exam': selectedExam,
          'detections': detections.map((d) => d.toJson()).toList(),
          'count': detections.length,
        });

      } catch (e) {
        Navigator.pop(context);
        print('💥 YOLO Error details: $e');
        _showError(context, 'Detection failed: ${e.toString()}');
      }
    }
  }

  static void _showLoading(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('🤖 Detecting objects...', style: TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $message')),
    );
  }
  
  /// 🆕 Exam selection popup (like kunci LJK)
  static Future<String?> _showExamPopup(BuildContext context) async {
    String? selectedExam;
    
    await showModalBottomSheet<String?>(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Pilih Jenis Ujian',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              ...['UTS', 'UAS', 'Tryout'].map((exam) => ListTile(
                title: Text(exam),
                trailing: selectedExam == exam
                    ? Icon(Icons.check, color: Colors.green)
                    : null,
                onTap: () {
                  setState(() => selectedExam = exam);
                },
              )),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, selectedExam),
                child: Text(selectedExam != null ? 'Pilih $selectedExam' : 'Batal'),
              ),
            ],
          ),
        ),
      ),
    );
    
    return selectedExam;
  }
}
