import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ljk2/components/add.dart';
import 'kunci_tab.dart';

class HasilWithUploadScreen extends StatefulWidget {
  const HasilWithUploadScreen({Key? key}) : super(key: key);

  @override
  State<HasilWithUploadScreen> createState() => _HasilWithUploadScreenState();
}

class _HasilWithUploadScreenState extends State<HasilWithUploadScreen> {
  // 🔥 GLOBAL STATIC - Akses dari mana saja
  static List<Map<String, dynamic>> globalKunciList = [];

  late List<Map<String, dynamic>> kunciList;

  @override
  void initState() {
    super.initState();
    kunciList = List.from(globalKunciList);
  }

  /// 🔥 UPDATE GLOBAL LIST
  void _updateKunciList(List<Map<String, dynamic>> updatedList) {
    setState(() {
      kunciList = updatedList;
      globalKunciList = updatedList; // 🔥 SYNC GLOBAL
    });
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder:
          (_) => AddKunciJawabanPopup(
            onAdd: (data) {
              final newList = [...kunciList, data];
              _updateKunciList(newList);
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: KunciTab(data: kunciList, onChanged: _updateKunciList),
            ),
          ],
        ),
      ),

      // FAB - Enhanced with tooltip and hero
      floatingActionButton: Hero(
        tag: 'add-kunci-fab',
        child: Tooltip(
          message: 'Tambah Kunci Jawaban Baru',
          child: GestureDetector(
            onTap: _showAddDialog,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.blue.shade700,
                borderRadius: BorderRadius.circular(32),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Icon(
                  Icons.add,
                  color: Colors.white,
                  size: 28,
                  shadows: [
                    Shadow(
                      color: Colors.black26,
                      offset: Offset(0, 1),
                      blurRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
