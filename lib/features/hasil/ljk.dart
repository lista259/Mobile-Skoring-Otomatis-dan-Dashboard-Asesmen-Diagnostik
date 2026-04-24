import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../controllers/dashboard_controller.dart';
import '../../domain/services/teacher_service.dart';
import 'answer_detail_screen.dart';
import '../../service/yolo_screen.dart';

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
    matematika: 'assets/categorymapel/mtk.svg',
    ipas: 'assets/categorymapel/ipas.svg',
    pkn: 'assets/categorymapel/pkn.svg',
    bahasaIndonesia: 'assets/categorymapel/bindonesia.svg',
    pjok: 'assets/categorymapel/PJOK.svg',
  };
}

// ================= EXAM =================
class ExamType {
  static const uts = 'UTS';
  static const uas = 'UAS';
  static const tryout = 'Tryout';

  static const all = [uts, uas, tryout];
}

class ItemsTab extends StatefulWidget {
  final List<Map<String, dynamic>> savedItems;
  final Function(List<Map<String, dynamic>>) onItemsChanged;

  const ItemsTab({
    super.key,
    required this.savedItems,
    required this.onItemsChanged,
  });

  @override
  State<ItemsTab> createState() => _ItemsTabState();
}

class _ItemsTabState extends State<ItemsTab> {
  String selectedCategory = CategoryConstants.matematika;
  String selectedExam = ExamType.uts;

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

  @override
  void initState() {
    super.initState();
    TeacherService.init();
  }

  List<Map<String, dynamic>> get teacherKeys =>
      TeacherService.keys.map((k) => k.toJson()).toList();

  List<Map<String, dynamic>> get filteredItems {
    final result =
        widget.savedItems.where((item) {
          final itemCategory =
              item['category']?.toString().trim().toLowerCase();

          final itemExam = item['exam']?.toString().trim().toLowerCase();

          final selectedCat = selectedCategory.toLowerCase();
          final selectedEx = selectedExam.toLowerCase();

          final isCategoryMatch = itemCategory == selectedCat;

          final isExamMatch =
              itemExam == selectedEx || itemExam == null || itemExam!.isEmpty;

          return isCategoryMatch && isExamMatch;
        }).toList();

    /// ✅ SORT DI SINI
    result.sort((a, b) {
      final nameA = (a['name'] ?? '').toString().toLowerCase().trim();
      final nameB = (b['name'] ?? '').toString().toLowerCase().trim();
      return nameA.compareTo(nameB);
    });

    return result;
  }

  void _updateItems(List<Map<String, dynamic>> updatedItems) {
    widget.onItemsChanged(updatedItems);
    // Sync ONLY changed/new to dashboard (full list overwrites)
    final ctrl = Get.find<DashboardController>();
    ctrl.addSiswaFromLJK(updatedItems);
    print('📤 Dashboard sync: ${updatedItems.length} items');
  }

  Future<void> _onItemTap(Map<String, dynamic> item, int globalIndex) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => AnswerDetailScreen(
              imageFile: File(item['image'] ?? item['imagePath'] ?? ''),
              itemData: item,
              onUpdate: (updated) {
                final updatedList = List<Map<String, dynamic>>.from(
                  widget.savedItems,
                );
                updatedList[globalIndex] = updated;
                _updateItems(updatedList);
              },
              onDelete: () {
                final updatedList = List<Map<String, dynamic>>.from(
                  widget.savedItems,
                );
                updatedList.removeAt(globalIndex);
                _updateItems(updatedList);
              },
            ),
      ),
    );
  }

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
          final iconPath = CategoryConstants.categoryIcons[category] ?? '';
          return GestureDetector(
            onTap: () => setState(() => selectedCategory = category),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.black : Colors.grey[300],
                      shape: BoxShape.circle,
                    ),
                    child:
                        iconPath.isNotEmpty
                            ? SvgPicture.asset(
                              iconPath,
                              width: 36,
                              height: 36,
                              colorFilter: ColorFilter.mode(
                                isSelected ? Colors.white : Colors.black,
                                BlendMode.srcIn,
                              ),
                            )
                            : Icon(
                              Icons.category,
                              color: isSelected ? Colors.white : Colors.black,
                              size: 36,
                            ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    category,
                    style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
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

  Widget buildItemCard(Map<String, dynamic> item, int index) {
    final globalIndex = widget.savedItems.indexOf(item);
    final isYolo = item['isYolo'] == true;
    final detections = item['detections'] as List? ?? [];
    final yoloCount = detections.length;
    final name = item['name'] ?? 'Tanpa Nama';
    final category = item['category'] ?? 'Unknown';
    final score = item['score']?.toString() ?? '-';
    final hasScore =
        double.tryParse(item['score']?.toString() ?? '') != null &&
        (double.tryParse(item['score']?.toString() ?? '') ?? 0) > 0;
    final imagePath = item['image'] ?? item['imagePath'] ?? '';

    return GestureDetector(
      onTap: () => _onItemTap(item, globalIndex),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child:
                        imagePath.isNotEmpty
                            ? Image.file(
                              File(imagePath),
                              width: 90,
                              height: 120,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (_, __, ___) => Container(
                                    width: 90,
                                    height: 120,
                                    color: Colors.grey[300],
                                    child: const Icon(
                                      Icons.image_not_supported,
                                      size: 40,
                                    ),
                                  ),
                            )
                            : Container(
                              width: 90,
                              height: 120,
                              color: Colors.grey[300],
                              child: const Icon(Icons.image, size: 40),
                            ),
                  ),
                  if (isYolo && yoloCount > 0)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue[700],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$yoloCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isYolo)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [],
                            ),
                          )
                        else
                          Text(
                            category,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.score,
                          size: 20,
                          color: hasScore ? Colors.blue[700] : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          hasScore ? "Nilai: $score" : "Belum dinilai",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: hasScore ? Colors.blue[700] : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    icon: Icon(Icons.edit, color: Colors.blue[700]),
                    onPressed: () => _onItemTap(item, globalIndex),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = filteredItems;
    final yoloCount =
        widget.savedItems.where((i) => i['isYolo'] == true).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kategori',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              GestureDetector(
                onTap: showFilterDialog,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.blue[700]!, Colors.blue[700]!],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${widget.savedItems.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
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
        Expanded(
          child:
              items.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.analytics_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Belum ada hasil',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  )
                  : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    itemBuilder:
                        (context, index) => buildItemCard(items[index], index),
                  ),
        ),
      ],
    );
  }
}
