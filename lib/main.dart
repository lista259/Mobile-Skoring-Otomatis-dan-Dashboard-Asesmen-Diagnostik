import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'domain/services/teacher_service.dart';
import 'controllers/dashboard_controller.dart';
import 'views/menu.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'LJK Scanner',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.black87,
        ),
      ),
      initialBinding: BindingsBuilder(() {
        TeacherService.init();
        Get.put(DashboardController(), permanent: true);
      }),
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
