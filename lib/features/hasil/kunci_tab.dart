import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'answer_teacher.dart';

// ================= CATEGORY =================
class CategoryConstants {
  static const matematika = 'Matematika';
  static const ipas = 'IPAS';
  static const pkn = 'PKN';
  static const bahasaIndonesia = 'Bahasa Indonesia';
  static const pjok = 'PJOK';
  static const seni = 'Seni';
  static const agama = 'Agama';
  static const bahasaInggris = 'Bahasa Inggris';
  static const bahasaDaerah = 'Bahasa Daerah';

  static const allCategories = [
    matematika,
    ipas,
    pkn,
    bahasaIndonesia,
    pjok,
    seni,
    agama,
    bahasaInggris,
    bahasaDaerah,
  ];

  static const categoryIcons = {
    matematika: 'assets/category/matematika.svg',
    ipas: 'assets/category/ipas.svg',
    pkn: 'assets/category/pkn.svg',
    bahasaIndonesia: 'assets/category/bahasa_indonesia.svg',
    pjok: 'assets/category/pjok.svg',
    seni: 'assets/category/seni.svg',
    agama: 'assets/category/agama.svg',
    bahasaInggris: 'assets/category/bahasa_inggris.svg',
    bahasaDaerah: 'assets/category/bahasa_daerah.svg',
  };
}

// ================= EXAM =================
class ExamType {
  static const uts = 'UTS';
  static const uas = 'UAS';
  static const tryout = 'Tryout';

  static const all = [uts, uas, tryout];
}

// ================= TAB =================
class KunciTab extends StatefulWidget {
  final List<Map<String, dynamic>> data;
  final Function(List<Map<String, dynamic>>) onChanged;

  const KunciTab({super.key, required this.data, required this.onChanged});

  @override
  State<KunciTab> createState() => _KunciTabState();
}

class _KunciTabState extends State<KunciTab> {
  String selectedCategory = CategoryConstants.matematika;
  String selectedExam = ExamType.uts;

  // ================= FILTER DATA =================
  List<Map<String, dynamic>> get filteredData {
    return widget.data.where((item) {
      return item['category'] == selectedCategory &&
          item['exam'] == selectedExam;
    }).toList();
  }

  // ================= POPUP FILTER =================
  void showFilterDialog() {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children:
                ExamType.all.map((exam) {
                  return ListTile(
                    title: Text(exam),
                    trailing:
                        selectedExam == exam ? const Icon(Icons.check) : null,
                    onTap: () {
                      setState(() => selectedExam = exam);
                      Navigator.pop(context);
                    },
                  );
                }).toList(),
          ),
        );
      },
    );
  }

  // ================= CATEGORY =================
  Widget buildCategoryIcons() {
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: CategoryConstants.allCategories.length,
        itemBuilder: (context, index) {
          final category = CategoryConstants.allCategories[index];
          final isSelected = selectedCategory == category;
          final iconPath = CategoryConstants.categoryIcons[category]!;

          return GestureDetector(
            onTap: () => setState(() => selectedCategory = category),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.black : Colors.grey[200],
                      shape: BoxShape.circle,
                    ),
                    child: SvgPicture.asset(
                      iconPath,
                      width: 36,
                      height: 36,
                      colorFilter: ColorFilter.mode(
                        isSelected ? Colors.white : Colors.black,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    category,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.black : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ================= CLICK =================
  void onTapItem(Map<String, dynamic> item) async {
    final updated = List<Map<String, dynamic>>.from(widget.data);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => AnswerDetailScreen(
              imageFile: null,
              itemData: item,
              onUpdate: (newItem) {
                final i = updated.indexOf(item);
                updated[i] = newItem;
              },
              onDelete: () {
                updated.remove(item);
              },
            ),
      ),
    );

    widget.onChanged(updated);
  }

  // ================= LIST =================
  Widget buildList() {
    if (filteredData.isEmpty) {
      return const Center(child: Text("Belum ada kunci jawaban"));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: filteredData.length,
      itemBuilder: (context, index) {
        final item = filteredData[index];

        final total =
            (item['section1']?.length ?? 0) + (item['section2']?.length ?? 0);

        return GestureDetector(
          onTap: () => onTapItem(item),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black, width: 1.5),
            ),
            child: Row(
              children: [
                const Icon(Icons.description, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['name'] ?? '-',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text("${item['category']} • ${item['exam']}"),
                      Text("Jumlah soal: $total"),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        );
      },
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 12),

        // 🔥 HEADER + FILTER ICON
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kategori',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              GestureDetector(
                onTap: showFilterDialog,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue[700],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${widget.data.length}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.filter_list, size: 28),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        buildCategoryIcons(),

        const SizedBox(height: 8),

        Expanded(child: buildList()),
      ],
    );
  }
}
