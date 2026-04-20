import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/dashboard_controller.dart';

// import dashboard
import 'dashboard_all.dart';
import 'dashboard_matematika.dart';
import 'dashboard_ipas.dart';
import 'dashboard_pkn.dart';
import 'dashboard_bahasaindonesia.dart';
import 'dashboard_pjok.dart';
import 'dashboard_seni.dart';
import 'dashboard_agama.dart';
import 'dashboard_binggris.dart';
import 'dashboard_bdaerah.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String selected = "Semuanya";

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<DashboardController>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            /// 🔹 HEADER FILTER (SEJAJAR)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  /// 🔹 CATEGORY FILTER
                  PopupMenuButton<String>(
                    icon: Icon(Icons.filter_list, color: Colors.blue[700]),
                    onSelected: (value) {
                      setState(() {
                        selected = value;
                      });
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: "Semuanya", child: Text("Semuanya")),
                      const PopupMenuItem(value: "Matematika", child: Text("Matematika")),
                      const PopupMenuItem(value: "IPAS", child: Text("IPAS")),
                      const PopupMenuItem(value: "PKN", child: Text("PKN")),
                      const PopupMenuItem(value: "Bahasa Indonesia", child: Text("Bahasa Indonesia")),
                      const PopupMenuItem(value: "PJOK", child: Text("PJOK")),
                      const PopupMenuItem(value: "Seni", child: Text("Seni")),
                      const PopupMenuItem(value: "Agama", child: Text("Agama")),
                      const PopupMenuItem(value: "Bahasa Inggris", child: Text("Bahasa Inggris")),
                      const PopupMenuItem(value: "Bahasa Daerah", child: Text("Bahasa Daerah")),
                    ],
                  ),

                  const SizedBox(width: 12),

                  /// 🔹 EXAM FILTER (UTS/UAS)
                  Expanded(
                    child: Obx(() {
                      final selectedExam = ctrl.selectedExamFilter.value;

                      final exams = [
                        'semua',
                        ...ctrl.availableExams.where((e) => e != 'semua'),
                      ];

                      return SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: exams.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final exam = exams[index];
                            final isSelected = selectedExam == exam;

                            return GestureDetector(
                              onTap: () => ctrl.updateExamFilter(exam),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.blue
                                      : Colors.grey[200],
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  exam == 'semua'
                                      ? 'Semua'
                                      : exam.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            /// 🔹 CONTENT
            Expanded(
              child: _getDashboard(selected),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getDashboard(String value) {
    switch (value) {
      case "Matematika":
        return DashboardMatematika();
      case "IPAS":
        return DashboardIpas();
      case "PKN":
        return DashboardPkn();
      case "Bahasa Indonesia":
        return DashboardBahasaindonesia();
      case "PJOK":
        return DashboardPjok();
      case "Seni":
        return DashboardSeni();
      case "Agama":
        return DashboardAgama();
      case "Bahasa Inggris":
        return DashboardBinggris();
      case "Bahasa Daerah":
        return DashboardBdaerah();
      case "Semuanya":
      default:
        return const DashboardAll();
    }
  }
}