import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:get/get.dart';
import '../../../models/student_data.dart';
import '../../../controllers/dashboard_controller.dart';

class StudentAnalysisScreen extends StatelessWidget {
  final UniqueStudent? uniqueStudent;
  final SiswaModel? student;
  final String? subject;

  const StudentAnalysisScreen({
    Key? key,
    this.uniqueStudent,
    this.student,
    this.subject,
  }) : super(key: key);

  bool get isMultiSubject => uniqueStudent != null;
  String get displayName => uniqueStudent?.nama ?? student?.nama ?? '';
  double get mainScore => uniqueStudent?.avgNilai ?? student!.nilai.toDouble();
  int get mainScoreInt => mainScore.round();
  Color get mainColor => _getKategoriColor(mainScoreInt);

  String kategoriNilai(int nilai) {
    if (nilai < 70) return "Remedial";
    if (nilai < 85) return "Medium";
    return "Excellent";
  }

  Color _getKategoriColor(int nilai) {
    if (nilai < 70) return Colors.red;
    if (nilai < 85) return Colors.orange;
    return Colors.green;
  }

  List<double> getExamScores() {
    if (isMultiSubject) {
      // Average across subjects
      final allScores = uniqueStudent!.subjectAverages.values.toList();
      return allScores;
    }
    // Single subject mock
    final qc = student!.questionCorrect;
    if (qc.isEmpty) return [student!.nilai.toDouble()];
    const exams = 3;
    final qPerExam = (qc.length / exams).ceil();
    final scores = <double>[];
    for (int e = 0; e < exams; e++) {
      final start = e * qPerExam;
      final end = (start + qPerExam).clamp(0, qc.length);
      final correct = qc.sublist(start, end).where((c) => c).length;
      scores.add((correct / (end - start) * 100));
    }
    return scores;
  }

  double getErrorRate() {
    if (isMultiSubject) {
      // Average error rate across all entries
      double totalWrongs = 0;
      int totalQs = 0;
      for (final s in uniqueStudent!.allEntries) {
        final wrongs = s.questionCorrect.where((c) => !c).length;
        totalWrongs += wrongs;
        totalQs += s.questionCorrect.length;
      }
      return totalQs > 0 ? (totalWrongs / totalQs) * 100 : 0;
    }
    final wrongs = student!.questionCorrect.where((c) => !c).length;
    return student!.questionCorrect.isEmpty
        ? 0
        : (wrongs / student!.questionCorrect.length) * 100;
  }

  List<BarChartGroupData> getQuestionErrors() {
    if (isMultiSubject) {
      // Aggregate average errors per position across subjects
      final maxQ = 15; // assume max
      var avgErrors = List<double>.filled(maxQ, 0.0);
      int count = 0;
      for (final s in uniqueStudent!.allEntries) {
        final errors =
            s.questionCorrect
                .asMap()
                .entries
                .map((e) => e.value ? 0.0 : 1.0)
                .toList()
                .cast<double>();
        for (int i = 0; i < math.min(errors.length, maxQ); i++) {
          avgErrors[i] += errors[i];
        }
        count++;
      }
      avgErrors =
          avgErrors
              .map((e) => count > 0 ? e / count : 0.0)
              .cast<double>()
              .toList();
      return List.generate(
        avgErrors.length,
        (i) => BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(toY: avgErrors[i], color: Colors.red, width: 12),
          ],
        ),
      );
    }
    // Single
    final errors =
        student!.questionCorrect
            .asMap()
            .entries
            .map((e) => e.value ? 0.0 : 1.0)
            .toList();
    return List.generate(
      errors.length,
      (i) => BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(toY: errors[i], color: Colors.red, width: 12),
        ],
      ),
    );
  }

  List<PieChartSectionData> getSubjectPieData() {
    if (!isMultiSubject) {
      return [
        PieChartSectionData(
          value: student!.nilai.toDouble(),
          color: mainColor,
          radius: 70,
          title: '${student!.nilai}%',
        ),
      ];
    }
    // Per subject
    final sections = <PieChartSectionData>[];
    int index = 0;
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
    ];
    uniqueStudent!.subjectAverages.forEach((sub, avg) {
      sections.add(
        PieChartSectionData(
          value: avg,
          color: colors[index % colors.length],
          title: '$sub\n${avg.round()}',
          radius: 70,
        ),
      );
      index++;
    });
    return sections;
  }

  @override
  Widget build(BuildContext context) {
    final examScores = getExamScores();
    final highest = examScores.reduce((a, b) => a > b ? a : b).round();
    final lowest = examScores.reduce((a, b) => a < b ? a : b).round();
    final avgScore = examScores.reduce((a, b) => a + b) / examScores.length;
    final errorRate = getErrorRate();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isMultiSubject
              ? '$displayName - All Subjects Report Card'
              : '$displayName - $subject',
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async {},
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [mainColor, mainColor.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      isMultiSubject
                          ? 'All Subjects (${uniqueStudent!.subjectCount} Mapel)'
                          : '$subject Analysis',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    SizedBox(height: 16),
                    Text(
                      '${mainScoreInt}%',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      kategoriNilai(mainScoreInt),
                      style: TextStyle(fontSize: 18, color: Colors.white70),
                    ),
                    if (isMultiSubject) ...[
                      SizedBox(height: 12),
                      Wrap(
                        children:
                            uniqueStudent!.subjectAverages.entries
                                .take(3)
                                .map(
                                  (e) => Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Chip(
                                      label: Text(
                                        '${e.key}: ${e.value.round()}',
                                      ),
                                      backgroundColor: Colors.white.withOpacity(
                                        0.3,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 24),

              // Stats
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      Icons.trending_up,
                      'Highest',
                      '$highest%',
                      Colors.green,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      Icons.trending_down,
                      'Lowest',
                      '$lowest%',
                      Colors.red,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      Icons.analytics,
                      'Avg Score',
                      '${avgScore.round()}%',
                      Colors.blue,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      Icons.error,
                      'Error Rate',
                      '${errorRate.round()}%',
                      Colors.orange,
                    ),
                  ),
                ],
              ),
              if (isMultiSubject) ...[
                SizedBox(height: 24),
                Text(
                  'Subjects (${uniqueStudent!.subjectCount})',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                ...uniqueStudent!.subjectAverages.entries.map(
                  (e) => ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade100,
                      child: Text(e.key[0]),
                    ),
                    title: Text(e.key),
                    subtitle: Text(
                      '${e.value.round()}% (${kategoriNilai(e.value.round())} )',
                    ),
                  ),
                ),
              ],
              SizedBox(height: 32),

              // Score Trend
              Text(
                isMultiSubject
                    ? 'Score Across Subjects'
                    : 'Score Trend (Mock Exams)',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    lineBarsData: [
                      LineChartBarData(
                        spots:
                            getExamScores()
                                .asMap()
                                .entries
                                .map((e) => FlSpot(e.key.toDouble(), e.value))
                                .toList(),
                        isCurved: true,
                        color: Colors.blue,
                        barWidth: 4,
                      ),
                    ],
                    titlesData: FlTitlesData(show: true),
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(show: true),
                  ),
                ),
              ),
              SizedBox(height: 32),

              // Errors
              Text(
                'Weakest Questions (Avg)',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    barGroups: getQuestionErrors(),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, m) => Text('Q${v.toInt() + 1}'),
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(show: true),
                  ),
                ),
              ),
              SizedBox(height: 32),

              // Performance Pie
              Text(
                'Performance Breakdown',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              SizedBox(
                height: 220,
                child: PieChart(
                  PieChartData(
                    sections: getSubjectPieData(),
                    centerSpaceRadius: isMultiSubject ? 30 : 50,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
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
}
