import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/dashboard_controller.dart';
import '../../../models/student_data.dart';
import 'student_analysis_screen.dart';

class DashboardAll extends StatelessWidget {
  const DashboardAll({super.key});

  String kategoriNilai(double nilai) {
    final intVal = nilai.round();
    if (intVal < 70) return "Remedial";
    if (intVal < 85) return "Medium";
    return "Excellent";
  }

  Color getKategoriColor(double nilai) {
    final intVal = nilai.round();
    if (intVal < 70) return Colors.red;
    if (intVal < 85) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<DashboardController>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Obx(
                  () => _buildCard(
                    icon: Icons.group,
                    value: "${ctrl.totalSiswa.value}",
                    label: "Total Siswa",
                    color: Colors.blue,
                    subtitle: "Total siswa yang terdaftar",
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Obx(
                  () => _buildCard(
                    icon: Icons.bar_chart,
                    value: "${ctrl.rataRataNilai.value.toStringAsFixed(1)}",
                    label: "Rata-Rata",
                    color: Colors.green,
                    subtitle: "Nilai rata-rata semua mata pelajaran",
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 📊 CHART RINGKASAN PER KATEGORI
          Obx(() {
            final kategoriCount = ctrl.siswaByCategory.keys.length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Ringkasan per Kategori ($kategoriCount Mapel)",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                SizedBox(
                  height: 120,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: ctrl.siswaByCategory.keys.length,
                    itemBuilder: (context, index) {
                      final category = ctrl.siswaByCategory.keys.elementAt(
                        index,
                      );
                      final siswaList = ctrl.siswaByCategory[category] ?? [];
                      final siswaCount = siswaList.length;
                      final avgScore =
                          siswaCount > 0
                              ? (siswaList
                                          .map((s) => s.nilai)
                                          .reduce((a, b) => a + b) /
                                      siswaCount)
                                  .toStringAsFixed(1)
                              : '0.0';

                      return Container(
                        width: 140,
                        margin: EdgeInsets.only(right: 12),
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 8),
                            Text(
                              "$siswaCount siswa",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700],
                              ),
                            ),
                            Text(
                              "Ø $avgScore",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          }),

          // 🏆 RANKING UNIQUE STUDENTS
          const SizedBox(height: 32),
          Text(
            "Daftar Siswa",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Obx(() {
            final semuaUnique = ctrl.uniqueStudents;
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: semuaUnique.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final u = semuaUnique[index];
                final s = u.allEntries.first; // Use first entry for analysis
                return InkWell(
                  onTap:
                      () =>
                          Get.to(() => StudentAnalysisScreen(uniqueStudent: u)),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: getKategoriColor(u.avgNilai).withOpacity(0.3),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: getKategoriColor(u.avgNilai),
                          radius: 20,
                          child: Text(
                            "${index + 1}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                u.nama,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                "${kategoriNilai(u.avgNilai)} • Rata-rata: ${u.avgNilai.toStringAsFixed(1)} (${u.subjectCount} mapel)",
                                style: TextStyle(
                                  color: getKategoriColor(u.avgNilai),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          u.avgNilai.round() >= 85
                              ? Icons.star
                              : Icons.trending_up,
                          color: getKategoriColor(u.avgNilai),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required String subtitle,
  }) {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: color),
          SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}
