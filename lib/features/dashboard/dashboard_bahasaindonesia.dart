import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../controllers/dashboard_controller.dart';
import 'student_analysis_screen.dart';

class DashboardBahasaindonesia extends StatelessWidget {
  DashboardBahasaindonesia({Key? key}) : super(key: key);

  String kategoriNilai(int nilai) {
    if (nilai < 70) return "Remedial";
    if (nilai < 85) return "Medium";
    return "Excellent";
  }

  Color getKategoriColor(int nilai) {
    if (nilai < 70) return Colors.red;
    if (nilai < 85) return Colors.orange;
    return Colors.green;
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<DashboardController>();
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {},
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🏠 HEADER DENGAN STATISTIK
              Obx(() {
                final ctrl = Get.find<DashboardController>();
                final bahasaindonesiaSiswa = ctrl.getSiswaByCategory('Bahasa Indonesia');
                final total = bahasaindonesiaSiswa.length;
                final avg =
                    total > 0
                        ? bahasaindonesiaSiswa
                                .map((s) => s.nilai)
                                .reduce((a, b) => a + b) /
                            total
                        : 0.0;

                return Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          SvgPicture.asset(
                            'assets/categorymapel/bahasaindonesia.svg',
                            width: 32,
                            height: 32,
                            colorFilter: ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                          SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'BAHASA INDONESIA',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Dashboard Analitik',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          Spacer(),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$total Siswa',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Ø ${avg.toStringAsFixed(1)}',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Text(
                            'Live Data',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),

              SizedBox(height: 24),

              // 📋 TABEL RINGKASAN
              Text(
                "📋 Ringkasan Data",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),

              Obx(() {
                final ctrl = Get.find<DashboardController>();
                final siswaBahasaindonesia = ctrl.getSiswaByCategory('Bahasa Indonesia');

                final tertinggi =
                    siswaBahasaindonesia.isNotEmpty
                        ? siswaBahasaindonesia.first.nilai
                        : 0;
                final terendah =
                    siswaBahasaindonesia.isNotEmpty ? siswaBahasaindonesia.last.nilai : 0;

                final remedial =
                    siswaBahasaindonesia.where((s) => s.nilai < 70).length;
                final unggul =
                    siswaBahasaindonesia.where((s) => s.nilai >= 85).length;

                return Column(
                  children: [
                    /// 🔹 ROW 1
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.trending_up,
                            label: "Tertinggi",
                            value: "$tertinggi",
                            color: Colors.green,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.trending_down,
                            label: "Terendah",
                            value: "$terendah",
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 12),

                    /// 🔹 ROW 2
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.remove_red_eye,
                            label: "Remedial",
                            value: "$remedial",
                            color: Colors.red,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.star,
                            label: "Unggul",
                            value: "$unggul",
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }),

              SizedBox(height: 24),

              // 📈 PIE CHART KATEGORI
              Text(
                "Student Categories",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Obx(() {
                final ctrl = Get.find<DashboardController>();
                final siswaBahasaindonesia = ctrl.getSiswaByCategory('Bahasa Indonesia');
                siswaBahasaindonesia.sort((a, b) => b.nilai.compareTo(a.nilai));

                int remedial =
                    siswaBahasaindonesia.where((s) => s.nilai < 70).length;
                int sedang =
                    siswaBahasaindonesia
                        .where((s) => s.nilai >= 70 && s.nilai < 85)
                        .length;
                int unggul = siswaBahasaindonesia.where((s) => s.nilai >= 85).length;

                return SizedBox(
                  height: 220,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: [
                        PieChartSectionData(
                          value: remedial.toDouble(),
                          color: Colors.red.shade400,
                          title: "Remedial\\n$remedial",
                          radius: 60,
                          titleStyle: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        PieChartSectionData(
                          value: sedang.toDouble(),
                          color: Colors.orange.shade400,
                          title: "Sedang\\n$sedang",
                          radius: 60,
                          titleStyle: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        PieChartSectionData(
                          value: unggul.toDouble(),
                          color: Colors.green.shade400,
                          title: "Unggul\\n$unggul",
                          radius: 60,
                          titleStyle: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              SizedBox(height: 32),

              // 📊 BAR CHART: ERROR DISTRIBUTION PER QUESTION
              Text(
                "Error Distribution per Question",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Obx(() {
                final ctrl = Get.find<DashboardController>();
                final errorCounts = ctrl.getQuestionErrorCounts('Bahasa Indonesia');

                List<BarChartGroupData> barGroups = [];
                for (int i = 0; i < errorCounts.length; i++) {
                  barGroups.add(
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: errorCounts[i].toDouble(),
                          color: Colors.red.withOpacity(0.8 - i * 0.04),
                          width: 16,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                  );
                }

                final maxY =
                    (errorCounts.isNotEmpty
                            ? errorCounts.reduce((a, b) => a > b ? a : b)
                            : 0)
                        .toDouble() +
                    1;

                return SizedBox(
                  height: 220,
                  child: BarChart(
                    BarChartData(
                      minY: 0,
                      maxY: maxY,
                      barGroups: barGroups,
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final qNum = (value + 1).toInt();
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Q$qNum',
                                  style: TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 35,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              if (value % 1 != 0) return const SizedBox();
                              return Text(
                                '${value.toInt()}',
                                style: TextStyle(fontSize: 10),
                              );
                            },
                          ),
                        ),
                        topTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        horizontalInterval: 1,
                        drawVerticalLine: false,
                      ),
                      borderData: FlBorderData(show: false),
                      barTouchData: BarTouchData(enabled: false),
                    ),
                  ),
                );
              }),

              SizedBox(height: 32),

              // 🥇 RANKING
              Text(
                "🏆 Ranking Siswa",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Obx(() {
                final ctrl = Get.find<DashboardController>();
                final siswaBahasaindonesia = ctrl.getSiswaByCategory('Bahasa Indonesia');
                siswaBahasaindonesia.sort((a, b) => b.nilai.compareTo(a.nilai));

                return ListView.separated(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: siswaBahasaindonesia.length,
                  separatorBuilder:
                      (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final s = siswaBahasaindonesia[index];
                    return InkWell(
                      onTap:
                          () => Get.to(
                            () => StudentAnalysisScreen(
                              student: s,
                              subject: 'Bahasa Indonesia',
                            ),
                          ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: getKategoriColor(s.nilai).withOpacity(0.3),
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
                              backgroundColor: getKategoriColor(s.nilai),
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
                            SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.nama,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    "${kategoriNilai(s.nilai)} • Nilai: ${s.nilai}",
                                    style: TextStyle(
                                      color: getKategoriColor(s.nilai),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              s.nilai >= 85 ? Icons.star : Icons.trending_up,
                              color: getKategoriColor(s.nilai),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }),

              SizedBox(height: 32),

              // 📋 TABLE: SUMMARY OF INCORRECT ANSWERS PER QUESTION
              Text(
                "Summary of Incorrect Answers per Question",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Obx(() {
                final ctrl = Get.find<DashboardController>();
                final errorCounts = ctrl.getQuestionErrorCounts('Bahasa Indonesia');
                final totalStudents = ctrl.getTotalStudents('Bahasa Indonesia');

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 16,
                    columns: [
                      const DataColumn(label: Text('#')),
                      const DataColumn(label: Text('Question')),
                      const DataColumn(label: Text('Errors')),
                      const DataColumn(label: Text('% of Students')),
                    ],
                    rows: List.generate(errorCounts.length, (index) {
                      final errors = errorCounts[index];
                      final percentage =
                          totalStudents > 0
                              ? (errors / totalStudents * 100).toStringAsFixed(
                                1,
                              )
                              : '0.0';
                      return DataRow(
                        cells: [
                          DataCell(Text('${index + 1}')),
                          DataCell(Text('Q${index + 1}')),
                          DataCell(Text('$errors')),
                          DataCell(Text('$percentage%')),
                        ],
                      );
                    }),
                  ),
                );
              }),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
