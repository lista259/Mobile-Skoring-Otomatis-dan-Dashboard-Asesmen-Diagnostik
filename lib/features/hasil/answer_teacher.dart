import 'dart:io';
import 'package:flutter/material.dart';
import '../../domain/services/teacher_service.dart';
import '../../data/models/answer_models.dart';
import '../../core/exam_constants.dart';
import 'package:get/get.dart';
import '../../components/success_dialog.dart';
import 'package:ljk2/components/delete_actions.dart';

class AnswerDetailScreen extends StatefulWidget {
  final File? imageFile;
  final Map<String, dynamic> itemData;
  final Function(Map<String, dynamic>) onUpdate;
  final VoidCallback onDelete;

  const AnswerDetailScreen({
    super.key,
    this.imageFile,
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

  final int section1Count = 10;
  final int section2Count = 5;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: (widget.itemData['name'] ?? 'Kunci Jawaban').toString(),
    );

    categoryController = TextEditingController(
      text: widget.itemData['category']?.toString() ?? 'Matematika',
    );
    examController = TextEditingController(
      text: widget.itemData['exam']?.toString() ?? 'UTS',
    );

    categoryController.addListener(() => setState(() {}));
    examController.addListener(() => setState(() {}));

    List<String> answers = List<String>.from(widget.itemData['answers'] ?? []);

    if (answers.length < (section1Count + section2Count)) {
      answers = List.generate(section1Count + section2Count, (_) => '');
    }

    section1Controllers = List.generate(
      section1Count,
      (i) => TextEditingController(text: answers[i]),
    );

    section2Controllers = List.generate(
      section2Count,
      (i) => TextEditingController(text: answers[section1Count + i]),
    );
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

  /// VALIDASI & SIMPAN - AUTO GENERATE METADATA
  Future<void> saveData() async {
    // Normalisasi jawaban
    List<String> updatedAnswers = [
      ...section1Controllers.map((c) => c.text.toUpperCase().trim()),
      ...section2Controllers.map((c) => c.text.toUpperCase().trim()),
    ];

    // FULL METADATA
    final updatedData = {
      ...widget.itemData,

      // ID unik
      if (!widget.itemData.containsKey('id'))
        'id': DateTime.now().millisecondsSinceEpoch.toString(),

      // Basic info - Trim
      'name':
          nameController.text.trim().isEmpty
              ? 'Kunci Jawaban'
              : nameController.text.trim(),
      'category': categoryController.text.trim(),
      'exam': examController.text.trim(),
      'answers': updatedAnswers,

      // STRUCTURED DATA
      'section1': updatedAnswers.sublist(0, section1Count),
      'section2': updatedAnswers.sublist(section1Count),
      'totalQuestions': section1Count + section2Count,

      // Metadata
      'type': 'teacher_key',
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'isValid': _validateAnswers(updatedAnswers),
    };

    widget.onUpdate(updatedData);
    // Auto-add to TeacherService
    TeacherService.addKey(AnswerItem.fromJson(updatedData));
    await Future.delayed(const Duration(milliseconds: 2200));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  /// VALIDASI JAWABAN GURU
  bool _validateAnswers(List<String> answers) {
    for (String ans in answers) {
      if (ans.isEmpty) return false;
      final options = ans
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty);
      if (options.isEmpty || options.length > 4) return false;
      for (String opt in options) {
        if (!['A', 'B', 'C', 'D'].contains(opt)) return false;
      }
    }
    return true;
  }

  Widget buildAnswerRow(
    int number,
    TextEditingController controller, {
    String hint = "A",
  }) {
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
                hintStyle: TextStyle(color: Colors.grey[400]),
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
          (i) => buildAnswerRow(i + 1, section1Controllers[i], hint: "A"),
        ),
      ],
    );
  }

  Widget buildSection2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "II. Pilihan Ganda Kompleks (Multiple Choice)",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue[700],
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            "Contoh: A,B maks.2 piihan)",
            style: TextStyle(fontSize: 12, color: Colors.blue),
          ),
        ),
        ...List.generate(
          section2Count,
          (i) => buildAnswerRow(
            i + 1 + section1Count,
            section2Controllers[i],
            hint: "A,B",
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Kunci Jawaban Guru"),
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
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        TextField(
                          controller: categoryController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: "Kategori *",
                            prefixIcon: Icon(
                              Icons.category,
                              color: Colors.blue[700],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            helperText: "Matematika, IPAS, PKN, dll",
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: examController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: "Jenis Ujian *",
                            prefixIcon: Icon(
                              Icons.quiz,
                              color: Colors.blue[700],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            helperText: "UTS, UAS, Tryout",
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(),

                  // JAWABAN
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        buildSection1(),
                        const SizedBox(height: 16),
                        buildSection2(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // SAVE BUTTON
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save, color: Colors.white),
                label: const Text(
                  "Simpan Kunci Jawaban",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                  overlayColor: Colors.blue[700],
                ),
                onPressed: saveData,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
