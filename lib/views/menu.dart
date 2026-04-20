import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../controllers/dashboard_controller.dart';
import 'package:ljk2/features/camera/camera.dart'; // Updated CameraFitur
import 'package:ljk2/features/dashboard/dashboard_screen.dart';
import 'package:ljk2/features/hasil/hasil_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0; // 0=Dashboard, 1=Hasil
  List<Map<String, dynamic>> images = []; // LJK + YOLO data

  SharedPreferences? _prefs;
  static const String _ljkImagesKey = 'ljk_images';

  Future<void> _loadImagesFromPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    final String? jsonStr = _prefs!.getString(_ljkImagesKey);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final List<dynamic> jsonList = json.decode(jsonStr);
        if (mounted) {
          setState(() {
            images = jsonList.cast<Map<String, dynamic>>();
          });
        }
        print('💾 Loaded ${images.length} LJK images from prefs');
      } catch (e) {
        print('❌ Load LJK images error: $e');
      }
    }
  }

  Future<void> _saveImagesToPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    try {
      final String jsonStr = json.encode(images);
      await _prefs!.setString(_ljkImagesKey, jsonStr);
      print('💾 Saved ${images.length} LJK images to prefs');
    } catch (e) {
      print('❌ Save LJK images error: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadImagesFromPrefs();
    // 🔥 Init YOLO model saat app start
    CameraFitur.init();
  }

  // ✅ FIXED - Handle YOLO detection result
  Future<void> _onCameraTap() async {
    await CameraFitur.show(
      context,
      onResult: (Map<String, dynamic> result) {
        // Convert YOLO result ke LJK format
        final imageData = {
          'imagePath': result['imagePath'],
          'imageFile': result['imagePath'], // Backward compatible
          'name': result['name'] ?? '',
          'score': '${result['count']} objek (${result['category']})',
          'detections': result['detections'], // 🆕 YOLO data
          'category': result['category'],
          'exam': result['exam'] ?? 'UTS',
          'confidence': result['count'] > 0 ? 85.0 : 0.0, // Auto score
          'timestamp': DateTime.now().toIso8601String(),
          'isYolo': true, // Flag untuk YOLO result
        };

        _addImage(imageData);
      },
    );
  }

  // ✅ UPDATED - Handle YOLO + LJK data
  Future<void> _addImage(Map<String, dynamic> imageData) async {
    setState(() {
      images.add(imageData);
    });

    // Sync ke dashboard
    _safeSyncToDashboard([imageData]);
    await _saveImagesToPrefs();

    // 🆕 YOLO-specific snackbar
    final detections = imageData['detections'] as List? ?? [];
    final count = detections.length;
    final topDetection =
        detections.isNotEmpty
            ? '${detections[0]['className']} (${(detections[0]['confidence'] * 100).toStringAsFixed(1)}%)'
            : 'Tidak ada objek';

    Get.snackbar(
      count > 0 ? 'YOLO: $count Objek' : '⚠️ Tidak Terdeteksi',
      '$topDetection\n${imageData['category']}',
      backgroundColor: count > 0 ? Colors.green : Colors.orange,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.all(16),
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onItemsChanged(List<Map<String, dynamic>> updatedImages) async {
    setState(() {
      images = updatedImages;
    });
    _safeSyncToDashboard(updatedImages);
    await _saveImagesToPrefs();
  }

  // 🔥 SAFE Dashboard sync (no crash)
  void _safeSyncToDashboard(List<Map<String, dynamic>> data) {
    try {
      final ctrl = Get.find<DashboardController>();
      ctrl.addSiswaFromLJK(data);
      debugPrint('🔄 Dashboard synced: ${data.length} items');
    } catch (e) {
      debugPrint('⚠️ Dashboard sync skipped: $e');
    }
  }

  void _clearAllData() {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus Semua Data'),
        content: const Text('Yakin hapus semua data?'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              setState(() {
                images.clear();
              });
              await _saveImagesToPrefs();
              // Safe clear dashboard
              Get.back();
              try {
                final ctrl = Get.find<DashboardController>();
                ctrl.clearAllData();
              } catch (e) {}
              Get.snackbar(
                'Hapus Semua Data',
                'Semua data berhasil dihapus!',
                backgroundColor: Colors.red.shade400,
                colorText: Colors.white,
                duration: const Duration(seconds: 3),
              );
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget? _buildAppBar() {
    if (_selectedIndex != 0) return null;

    return AppBar(
      title: const Text(
        'Dashboard',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      actions: [
        // 🔥 Live counter dengan error handling
        Obx(() {
          try {
            final ctrl = Get.find<DashboardController>();
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue[600]!, Colors.blue[800]!],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${ctrl.totalSiswa.value} Siswa | ${images.length} LJK',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (images.isNotEmpty)
                    Positioned(
                      right: 6,
                      top: 2,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            );
          } catch (e) {
            return const SizedBox(width: 120, height: 32); // Empty space
          }
        }),

        // Menu hapus
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) => value == 'clear' ? _clearAllData() : null,
          itemBuilder:
              (context) => [
                PopupMenuItem(
                  value: 'clear',
                  child: const Row(
                    children: [
                      Icon(Icons.delete_forever, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Hapus Semua Data'),
                    ],
                  ),
                ),
              ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _widgetOptions = <Widget>[
      DashboardScreen(),
      HasilScreen(initialImages: images, onItemsChanged: _onItemsChanged),
    ];

    return Scaffold(
      appBar: _buildAppBar(),
      body: _widgetOptions[_selectedIndex],

      // 🔥 FAB Camera dengan YOLO Auto-detect
      bottomNavigationBar: SizedBox(
        height: 105,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // Bottom nav curve
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: CustomPaint(
                painter: _BottomNavPainter(),
                child: Container(
                  height: 80,
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildNavItem(
                        index: 0,
                        assetPath: 'assets/menuapp/dashboard.svg',
                        label: 'Dashboard',
                        isSelected: _selectedIndex == 0,
                      ),
                      _buildNavItem(
                        index: 1,
                        assetPath: 'assets/menuapp/hasil.svg',
                        label: 'Hasil',
                        isSelected: _selectedIndex == 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 🔥 YOLO Camera FAB
            Positioned(
              top: 8,
              child: GestureDetector(
                onTap: _onCameraTap, // ✅ FIXED Handler
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4BA0E0), Color(0xFF2E7BC8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4BA0E0).withOpacity(0.4),
                        blurRadius: 24,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String assetPath,
    required String label,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : Colors.transparent,
                shape: BoxShape.circle,
                boxShadow:
                    isSelected
                        ? [
                          const BoxShadow(
                            color: Colors.black12,
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ]
                        : [],
              ),
              child: SvgPicture.asset(
                assetPath,
                width: 26,
                height: 26,
                colorFilter: ColorFilter.mode(
                  isSelected ? const Color(0xFF2E7BC8) : Colors.grey,
                  BlendMode.srcIn,
                ),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? const Color(0xFF2E7BC8) : Colors.grey,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}

// Custom curve painter
class _BottomNavPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = Colors.grey.shade200
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke;

    final path = Path();
    final radius = 36.0;
    final centerX = size.width / 2;

    path.moveTo(0, 0);
    path.lineTo(centerX - radius - 10, 0);
    path.quadraticBezierTo(
      centerX - radius,
      0,
      centerX - radius + 10,
      -radius / 2,
    );
    path.arcToPoint(
      Offset(centerX + radius - 10, -radius / 2),
      radius: Radius.circular(radius),
      clockwise: true,
    );
    path.quadraticBezierTo(centerX + radius, 0, centerX + radius + 10, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
