import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../domain/services/student_service.dart';
import '../../data/models/answer_models.dart';
import '../../core/exam_constants.dart';
import '../../controllers/dashboard_controller.dart';
import '../../components/delete_actions.dart';
import '../../models/yolo_detector.dart';
import "../../components/success_dialog.dart";
import 'dart:math' as math;

class AnswerDetailScreen extends StatefulWidget {
  final File imageFile;
  final Map<String, dynamic> itemData;
  final Function(Map<String, dynamic>) onUpdate;
  final VoidCallback onDelete;

  const AnswerDetailScreen({
    super.key,
    required this.imageFile,
    required this.itemData,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<AnswerDetailScreen> createState() => _AnswerDetailScreenState();
}

class _AnswerDetailScreenState extends State<AnswerDetailScreen> {
  late final TextEditingController nameController;
  late final TextEditingController categoryController;
  late final TextEditingController examController;
  late List<TextEditingController> section1Controllers;
  late List<TextEditingController> section2Controllers;
  ScoringResult? _scoringResult;
  bool _isLoadingScore = false;
  bool _usedYoloAutofill = false;

  final int section1Count = 10;
  final int section2Count = 5;

  List<String> _parseYoloToAnswers(List detectionsJson) {
    List<Map<String, dynamic>> detections = [];
    for (var item in detectionsJson) {
      if (item is Map<String, dynamic>) detections.add(item);
    }

    final crossDetections =
        detections.where((d) {
          final className = d['className']?.toString().toLowerCase() ?? '';
          final conf = (d['confidence'] as num?)?.toDouble() ?? 0.0;
          return className == 'crosss' && conf > 0.5;
        }).toList();

    if (crossDetections.isEmpty)
      return List.generate(section1Count + section2Count, (_) => '');

    final withCenters =
        crossDetections
            .map((d) {
              final bbox = List<double>.from(d['bbox'] ?? []);
              final cx = bbox.length > 2 ? (bbox[0] + bbox[2]) / 2 : 0.0;
              final cy = bbox.length > 3 ? (bbox[1] + bbox[3]) / 2 : 0.0;
              return {'det': d, 'cx': cx, 'cy': cy};
            })
            .where((wc) => (wc['cy'] as double) > 0)
            .toList();

    withCenters.sort(
      (a, b) => (a['cy'] as double).compareTo((b['cy'] as double)),
    );

    final ys = withCenters.map((e) => e['cy'] as double).toList();
    final minY = ys.reduce(math.min);
    final maxY = ys.reduce(math.max);
    final rangeY = maxY - minY;

    List<List<String>> questionChoices = List.generate(
      section1Count + section2Count,
      (_) => <String>[],
    );

    for (var entry in withCenters) {
      final cy = entry['cy'] as double;
      final normY = rangeY > 0 ? (cy - minY) / rangeY : 0.0;
      final qIdx = (normY * (section1Count + section2Count)).floor().clamp(
        0,
        section1Count + section2Count - 1,
      );

      final det = entry['det'] as Map<String, dynamic>;
      final bbox = List<double>.from(det['bbox'] ?? []);
      final w = bbox.length > 2 ? math.max(bbox[2] - bbox[0], 1.0) : 1.0;
      final cxNorm = (entry['cx'] as double) / w;

      String choice;
      if (cxNorm < 0.2)
        choice = 'A';
      else if (cxNorm < 0.4)
        choice = 'B';
      else if (cxNorm < 0.6)
        choice = 'C';
      else if (cxNorm < 0.8)
        choice = 'D';
      else
        choice = 'D';

      questionChoices[qIdx].add(choice);
    }

    return questionChoices.map((choices) {
      if (choices.isEmpty) return '';
      choices.sort();
      return choices.join(',');
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _initControllers();
    _computeScore();
  }

  void _initControllers() {
    final existingName = widget.itemData['name']?.toString().trim();
    final category = widget.itemData['category']?.toString().trim() ?? '';
    final exam = widget.itemData['exam']?.toString().trim() ?? '';

    final isGenericName =
        existingName == null ||
        existingName.isEmpty ||
        existingName.contains(category) ||
        existingName.contains(exam);

    nameController = TextEditingController(
      text: isGenericName ? '' : existingName,
    );

    categoryController = TextEditingController(
      text: widget.itemData['category']?.toString().trim() ?? '',
    );

    examController = TextEditingController(text: exam.isNotEmpty ? exam : '');

    final validExams = ['UTS', 'UAS', 'TRYOUT', ''];
    if (examController.text.isEmpty ||
        !validExams.contains(examController.text.toUpperCase())) {
      examController.text = 'UTS';
    }

    categoryController.addListener(_onFieldsChanged);
    examController.addListener(_onFieldsChanged);

    List<String> fixedDummyAnswers = [
      'A',
      'B',
      'C',
      'D',
      'B',
      'A',
      'B',
      'C',
      'D',
      'B',
      'A,B',
      'C,D',
      'A,C',
      'B,D',
      'A,B',
    ];

    List<String> answers = List<String>.from(
      widget.itemData['answers'] ?? fixedDummyAnswers,
    );

    print(
      '🔍 DEBUG: Initial answers length: ${answers.length}, has detections: ${widget.itemData['detections'] != null}',
    );

    final detections = widget.itemData['detections'];
    if (detections != null && detections is List && detections.isNotEmpty) {
      print('🔍 DEBUG: Processing ${detections.length} detections');
      final yoloAnswers = _parseYoloToAnswers(detections);
      print(
        '🔍 DEBUG: YOLO produced ${yoloAnswers.where((a) => a.isNotEmpty).length} non-empty answers',
      );
      _usedYoloAutofill = true;

      for (int i = 0; i < math.min(yoloAnswers.length, answers.length); i++) {
        if (yoloAnswers[i].isNotEmpty) {
          answers[i] = yoloAnswers[i];
          print('🔍 DEBUG: Set answer $i = "${yoloAnswers[i]}"');
        }
      }
    } else {
      print('🔍 DEBUG: No detections, using dummy/fallback');
    }

    section1Controllers = List.generate(
      section1Count,
      (i) => TextEditingController(text: answers[i]),
    );

    section2Controllers = List.generate(
      section2Count,
      (i) => TextEditingController(text: answers[section1Count + i]),
    );

    for (var ctrl in [...section1Controllers, ...section2Controllers]) {
      ctrl.addListener(_onFieldsChanged);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    categoryController.dispose();
    examController.dispose();
    for (var c in section1Controllers) c.dispose();
    for (var c in section2Controllers) c.dispose();
    super.dispose();
  }

  void _onFieldsChanged() => Future.microtask(_computeScore);

  Future<void> _computeScore() async {
    setState(() => _isLoadingScore = true);
    try {
      final answers = [
        ...section1Controllers.map((c) => c.text.trim()),
        ...section2Controllers.map((c) => c.text.trim()),
      ];

      final studentItem = AnswerItem(
        id: widget.itemData['id'] ?? '',
        name: nameController.text.trim(),
        examType: ExamType.fromString(examController.text.trim()),
        subject: categoryController.text.trim(),
        answers: answers,
        updatedAt: DateTime.now(),
        isTeacherKey: false,
        imagePath: widget.imageFile.path,
      );

      _scoringResult = StudentService.scoreStudent(studentItem);
    } catch (e) {
      print('Score compute error: $e');
    } finally {
      if (mounted) setState(() => _isLoadingScore = false);
    }
  }

  Widget buildAnswerRow(
    int number,
    TextEditingController controller, {
    String hint = "A",
  }) {
    final result = _scoringResult;
    final questionResult = result?.details.firstWhereOrNull(
      (qr) => qr.number == number,
    );
    final isCorrect = questionResult?.isCorrect ?? false;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text("Soal $number")),
          SizedBox(
            width: 90,
            child: TextField(
              controller: controller,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: hint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 8,
                ),
              ),
            ),
          ),
          if (questionResult != null)
            SizedBox(
              width: 40,
              child: Icon(
                isCorrect ? Icons.check_circle : Icons.cancel,
                color: isCorrect ? Colors.green : Colors.red,
              ),
            ),
        ],
      ),
    );
  }

  Widget buildSection1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "I. Pilihan Ganda (Single Choice)",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        ...List.generate(
          section1Count,
          (i) => buildAnswerRow(i + 1, section1Controllers[i]),
        ),
      ],
    );
  }

  Widget buildSection2() => Column(
    children: List.generate(
      section2Count,
      (i) => buildAnswerRow(
        i + 1 + section1Count,
        section2Controllers[i],
        hint: "A,B",
      ),
    ),
  );

  Widget buildScoreCard() {
    final result = _scoringResult;

    if (_isLoadingScore) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Colors.blue[700]!]),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: const [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 8),
            Text(
              "Menghitung skor...",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    if (result == null || result.usedTeacherKey == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.blue[700]!.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue[700]!, width: 1),
        ),
        child: Column(
          children: [
            Icon(Icons.key_off, size: 48, color: Colors.blue[700]!),
            const SizedBox(height: 8),
            const Text(
              "Kunci jawaban belum tersedia",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              "${categoryController.text} • ${examController.text}",
              style: TextStyle(color: Colors.blue[700]),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
              ),
              onPressed: () => Get.back(),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text("Tambah Kunci Jawaban"),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors:
              result.score >= 80
                  ? [Colors.green[400]!, Colors.green[600]!]
                  : result.score >= 60
                  ? [Colors.orange[400]!, Colors.orange[600]!]
                  : [Colors.red[400]!, Colors.red[600]!],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '${result.score.toStringAsFixed(0)}%',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 36,
            ),
          ),
          Text(
            '(${result.correctCount}/${result.totalQuestions}) benar',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Text(
            'Kunci: ${result.usedTeacherKey!.name}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> saveData() async {
    final answers = [
      ...section1Controllers.map((c) => c.text.trim().toUpperCase()),
      ...section2Controllers.map((c) => c.text.trim().toUpperCase()),
    ];

    final score = (_scoringResult?.score ?? 0.0).round();
    final questionCorrect =
        _scoringResult?.details.map((d) => d.isCorrect).toList() ??
        List.generate(15, (index) => true);
    final numQuestions = _scoringResult?.details.length ?? 15;

    final updatedData = {
      ...widget.itemData,
      'name': nameController.text.trim(),
      'category': categoryController.text.trim(),
      'exam': examController.text.trim(),
      'score': score.toDouble(),
      'answers': answers,
      'questionCorrect': questionCorrect,
      'numQuestions': numQuestions,
    };

    // 1. Update the parent LJK list first
    widget.onUpdate(updatedData);

    // 2. Sync to dashboard controller
    try {
      final ctrl = Get.find<DashboardController>();
      final updatedLjkData = <Map<String, dynamic>>[updatedData];
      await ctrl.addSiswaFromLJK(updatedLjkData);
      print(
        '✅ Detail edit synced to dashboard: ${nameController.text} (score: $score, cat: ${categoryController.text})',
      );
    } catch (e) {
      print('⚠️ Failed to sync edit to dashboard: $e');
    }

    // Use success_dialog.dart
    showSuccessDialog(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Detail Jawaban Siswa"),
        backgroundColor: Colors.blue[700]!,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () {
              showDeleteConfirmationDialog(context).then((confirmed) {
                if (confirmed == true) {
                  widget.onDelete();
                  Navigator.pop(context);
                }
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                widget.imageFile,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
            buildScoreCard(),
            const SizedBox(height: 20),
            TextField(
              controller: categoryController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: "Kategori",
                prefixIcon: Icon(Icons.category, color: Colors.blue[700]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: examController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: "Jenis Ujian",
                prefixIcon: Icon(Icons.quiz, color: Colors.blue[700]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                helperText: "UTS, UAS, Tryout",
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: "Nama Siswa",
                prefixIcon: Icon(Icons.school, color: Colors.blue[700]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),
            const SizedBox(height: 12),
            buildSection1(),
            const SizedBox(height: 20),
            const Text(
              "II. Pilihan Ganda Kompleks (Multiple Choice)",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue[700]!.withOpacity(0.2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.blue[700]!),
              ),
              child: const Text(
                "Contoh: A,B maks.2 pilihan)",
                style: TextStyle(fontSize: 12, color: Colors.blue),
              ),
            ),
            buildSection2(),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: saveData,
                icon: const Icon(Icons.save, color: Colors.white),
                label: const Text(
                  "Simpan Perubahan",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
