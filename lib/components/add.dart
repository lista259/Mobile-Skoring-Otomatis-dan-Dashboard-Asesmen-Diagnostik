import 'package:flutter/material.dart';

class AddKunciJawabanPopup extends StatefulWidget {
  final void Function(Map<String, dynamic>) onAdd;

  const AddKunciJawabanPopup({super.key, required this.onAdd});

  @override
  State<AddKunciJawabanPopup> createState() => _AddKunciJawabanPopupState();
}

class _AddKunciJawabanPopupState extends State<AddKunciJawabanPopup> {
  String selectedCategory = "Matematika";
  String selectedExam = "UTS";

  final categories = [
    "Matematika",
    "IPAS",
    "PKN",
    "Bahasa Indonesia",
    "PJOK",
    "Seni",
    "Agama",
    "Bahasa Inggris",
    "Bahasa Daerah",
  ];
  final exams = ["UTS", "UAS", "Tryout"];

  bool _isSaving = false;

  Future<void> _save() async {
    setState(() => _isSaving = true);

    widget.onAdd({
      "category": selectedCategory,
      "exam": selectedExam,
      "section1": List.generate(10, (_) => ""),
      "section2": ['A,B', 'B,C', 'A,C', 'C,D', 'B,D'],
    });

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kunci jawaban ditambahkan!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFFEDF7FF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Tambah Kunci Jawaban",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),

            const SizedBox(height: 24),

            DropdownButtonFormField(
              value: selectedCategory,
              items:
                  categories
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
              onChanged: (val) => setState(() => selectedCategory = val!),
              decoration: const InputDecoration(
                labelText: "Kategori",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField(
              value: selectedExam,
              items:
                  exams
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
              onChanged: (val) => setState(() => selectedExam = val!),
              decoration: const InputDecoration(
                labelText: "Jenis Ujian",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.black),
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Batal"),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child:
                      _isSaving
                          ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Text("Tambah"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
