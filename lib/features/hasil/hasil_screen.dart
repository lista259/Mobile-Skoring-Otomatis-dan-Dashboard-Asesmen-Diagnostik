import 'dart:io';
import 'package:flutter/material.dart';
import 'ljk.dart';
import 'kunciljk.dart';
import 'package:ljk2/widgets/profile_avatar.dart';
import '../../service/yolo_screen.dart';
import '../hasil/answer_detail_screen.dart';

class HasilScreen extends StatefulWidget {
  final List<Map<String, dynamic>> initialImages;
  final Function(List<Map<String, dynamic>>) onItemsChanged;

  const HasilScreen({
    Key? key,
    required this.initialImages,
    required this.onItemsChanged,
  }) : super(key: key);

  @override
  State<HasilScreen> createState() => _HasilScreenState();
}

class _HasilScreenState extends State<HasilScreen> {
  late List<Map<String, dynamic>> images;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    images = List.from(widget.initialImages);
  }

  void _updateImages(List<Map<String, dynamic>> updatedImages) {
    setState(() {
      images = updatedImages;
    });
    widget.onItemsChanged(images);
  }

  void _deleteImage(int index) {
    setState(() {
      images.removeAt(index);
    });
    widget.onItemsChanged(images);
  }

  void _onItemUpdated(Map<String, dynamic> updatedItem, int index) {
    setState(() {
      images[index] = updatedItem;
    });
    widget.onItemsChanged(images);
  }

  /// 🔥 FIX: Manual LJK tidak akan ketimpa YOLO lagi
  void _convertToManualLJK(Map<String, dynamic> yoloData, int index) {
    final fixedDummyAnswers = [
      // Section 1 (10)
      'A', 'B', 'C', 'D', 'B', 'A', 'B', 'C', 'D', 'A',

      // Section 2 (5)
      'A,B', 'C,D', 'A,C', 'B,D', 'B,C',
    ];

    final manualData = {
      'image': yoloData['imagePath'],
      'name': yoloData['name'] ?? '',
      'category': yoloData['category'],
      'exam': yoloData['category'],
      'answers': List<String>.from(fixedDummyAnswers),

      'score': yoloData['score'],

      'isYolo': false,

      /// 🔥 PENTING: flag supaya AnswerDetail tidak override
      'isManual': true,

      'yoloData': yoloData,
      'studentAnswers': List<String>.from(fixedDummyAnswers),
    };

    setState(() {
      images[index] = manualData;
    });

    widget.onItemsChanged(images);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Berhasil diubah menjadi Manual'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _tabs = [
      ItemsTab(
        savedItems: images,
        onItemsChanged: _updateImages,
      ),
      const HasilWithUploadScreen(),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 40),

            /// HEADER
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Stack(
                alignment: Alignment.center,
                children: const [
                  Center(
                    child: Text(
                      'Hasil Scan',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Positioned(right: 0, child: ProfileAvatar()),
                ],
              ),
            ),

            const SizedBox(height: 16),

            /// TAB SWITCHER
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedIndex = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _selectedIndex == 0
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: _selectedIndex == 0
                              ? [
                                  const BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 8,
                                  ),
                                ]
                              : [],
                        ),
                        child: Center(
                          child: Text(
                            "LJK",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: _selectedIndex == 0
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: _selectedIndex == 0
                                  ? Colors.black
                                  : Colors.black54,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedIndex = 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _selectedIndex == 1
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Center(
                          child: Text(
                            "Kunci LJK",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            /// CONTENT
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: _tabs,
              ),
            ),
          ],
        ),
      ),
    );
  }
}