import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/student_data.dart';
import '../data/models/answer_models.dart';
import '../domain/services/student_service.dart';
import '../domain/services/teacher_service.dart';

class CategoryStats {
  final String category;
  final int count;
  final double average;
  final List<int> distribution;
  final int highest;
  final int lowest;
  final double difficulty;

  CategoryStats({
    required this.category,
    required this.count,
    required this.average,
    required this.distribution,
    required this.highest,
    required this.lowest,
    required this.difficulty,
  });
}

class DashboardController extends GetxController {
  var allSiswa = <SiswaModel>[].obs;
  var filteredAllSiswa = <SiswaModel>[].obs;
  var siswaByCategory = <String, List<SiswaModel>>{}.obs;
  var categoryStats = <String, CategoryStats>{}.obs;
  var uniqueStudents = <UniqueStudent>[].obs;
  var selectedExamFilter = 'semua'.obs;
  var totalSiswa = 0.obs;
  var rataRataNilai = 0.0.obs;

  List<String> get availableExams => ['semua', 'UTS', 'UAS', 'Tryout'];

  SharedPreferences? _prefs;
  static const String _oldStudentsKey = 'dashboard_students';
  static String _getCategoryKey(String category) =>
      'dashboard_students_$category';
  static const Map<String, List<String>> categoryGroups = {
    'Math': ['Matematika', 'mtk'],
    'Language': [
      'Bahasa Indonesia',
      'Bahasa Inggris',
      'bahasaindonesia',
      'bahasainggris',
    ],
    'Others': ['IPAS', 'PKN', 'PJOK', 'Seni', 'Agama', 'Bahasa Daerah'],
  };

  @override
  void onInit() {
    super.onInit();
    print('🚀 DashboardController initialized with auto-scoring');
  }

  @override
  void onReady() {
    super.onReady();
    loadStudentsFromPrefs();
  }

  Future<void> loadStudentsFromPrefs() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();

      // Migrate old single-key data if exists
      await _migrateOldData();

      // Load per-category data
      siswaByCategory.clear();
      allSiswa.clear();
      final keys = _prefs!.getKeys();
      final categoryKeys =
          keys.where((k) => k.startsWith('dashboard_students_')).toList();

      for (String key in categoryKeys) {
        final category = key.replaceFirst('dashboard_students_', '');
        final jsonString = _prefs!.getString(key) ?? '[]';
        try {
          final List<dynamic> jsonList = json.decode(jsonString);
          final categoryList =
              jsonList
                  .map<SiswaModel>((json) => SiswaModel.fromJson(json))
                  .toList();
          siswaByCategory[category] = categoryList;
          allSiswa.addAll(categoryList);
        } catch (e) {
          print('❌ Error loading category $category: $e');
        }
      }

      // FIXED: Bootstrap samples ONLY if NO prefs key exists (avoid overwrite empty)
      final bootstrapCategories = [
        'Matematika',
        'IPAS',
        'PKN',
        'Bahasa Indonesia',
        'PJOK',
        'Seni',
        'Agama',
        'Bahasa Inggris',
        'Bahasa Daerah',
      ];
      final names = ['Siswa A', 'Siswa B', 'Siswa C'];
      final scores = [85, 78, 92];
      for (String cat in bootstrapCategories) {
        final catKey = _getCategoryKey(cat);
        if (!_prefs!.containsKey(catKey)) {
          final samples = <SiswaModel>[];
          for (int i = 0; i < 3; i++) {
            samples.add(
              SiswaModel(
                nama: '${names[i]} ($cat)',
                nilai: scores[i],
                category: cat,
                imagePath: 'sample_${cat}_$i.jpg',
                questionCorrect: List.generate(15, (j) => (j % 3 != 0)),
                numQuestions: 15,
              ),
            );
          }
          siswaByCategory[cat] = samples;
          allSiswa.addAll(samples);
          await _saveCategory(cat, samples);
          print(
            '📦 Bootstrapped ${samples.length} samples for $cat (new category)',
          );
        }
      }

      updateCategoryData();
      updateDashboardStats();
      updateExamFilter('semua');
      print(
        '💾 Loaded ${allSiswa.length} students from ${siswaByCategory.length} categories',
      );
    } catch (e) {
      print('❌ Load students error: $e');
      Get.snackbar('Load Error', 'Failed to load student data: $e');
    }
  }

  Future<void> saveStudentsToPrefs() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      // Save all categories
      for (String cat in siswaByCategory.keys) {
        await _saveCategory(cat, siswaByCategory[cat]!);
      }
      print(
        '💾 Saved ${allSiswa.length} students across ${siswaByCategory.length} categories',
      );
    } catch (e) {
      print('❌ Save students error: $e');
      Get.snackbar('Save Error', 'Failed to save student data: $e');
    }
  }

  Future<void> _saveCategory(String category, List<SiswaModel> students) async {
    final jsonList = students.map((s) => s.toJson()).toList();
    final jsonString = json.encode(jsonList);
    await _prefs!.setString(_getCategoryKey(category), jsonString);
  }

  /// ✅ FIXED: Always auto-score + normalize category
  Future<void> addSiswaFromLJK(List<Map<String, dynamic>> ljkData) async {
    print('📥 addSiswaFromLJK: ${ljkData.length} items (scores → dashboard)');

    // Group by category first
    final Map<String, List<SiswaModel>> categoryAdditions = {};

    for (int i = 0; i < ljkData.length; i++) {
      final item = Map<String, dynamic>.from(ljkData[i]);

      // ✅ ALWAYS auto-score for questionCorrect
      final answerItem = AnswerItem.fromJson({...item, 'isTeacherKey': false});
      final result = StudentService.scoreStudent(answerItem);
      item['score'] = result.score;
      final questionCorrect = result.details.map((d) => d.isCorrect).toList();
      final numQuestions = result.details.length;
      print(
        '🧮 Scored ${item['name'] ?? 'Unknown'}: ${result.score.toStringAsFixed(1)}',
      );

      final nama = _safeString(item['name'], 'Tanpa Nama');
      final scoreStr = _safeString(item['score']?.toString(), '0');
      final rawCategory = _safeString(item['category'], 'Matematika');
      final rawExamType = _safeString(item['exam'], 'UTS');
      final category = _normalizeCategory(rawCategory);
      final nilai = (double.tryParse(scoreStr) ?? 0).round();
      final imagePath = _extractImagePath(item);

      final siswa = SiswaModel(
        nama: nama,
        nilai: nilai,
        category: category,
        imagePath: imagePath,
        examType: rawExamType,
        questionCorrect: questionCorrect,
        numQuestions: numQuestions,
      );

      // Dedupe within category by name
      categoryAdditions.putIfAbsent(category, () => []);
      final categoryList = categoryAdditions[category]!;
      final existingIdx = categoryList.indexWhere((s) => s.nama == siswa.nama);
      if (existingIdx != -1) {
        categoryList[existingIdx] = siswa;
      } else {
        categoryList.add(siswa);
      }
      print('➕ Queued for $category: ${siswa.nama}');
    }

    // Apply grouped additions to main data
    for (String cat in categoryAdditions.keys) {
      final additions = categoryAdditions[cat]!;
      siswaByCategory.update(cat, (list) {
        // Merge with dedupe by name
        for (var newSiswa in additions) {
          final idx = list.indexWhere((s) => s.nama == newSiswa.nama);
          if (idx != -1) {
            list[idx] = newSiswa;
          } else {
            list.add(newSiswa);
          }
        }
        return list;
      }, ifAbsent: () => additions);
      await _saveCategory(cat, siswaByCategory[cat]!);
    }

    // Rebuild allSiswa
    allSiswa.value = siswaByCategory.values.expand((list) => list).toList();

    updateExamFilter(selectedExamFilter.value);
    print(
      '✅ Added to ${categoryAdditions.length} categories, total: ${allSiswa.length} siswa',
    );

    // Force refresh stats after data update
    updateDashboardStats();
  }

  Future<void> updateSiswaByImagePath(
    String imagePath, {
    String? nama,
    int? nilai,
    String? category,
  }) async {
    final index = allSiswa.indexWhere((s) => s.imagePath == imagePath);
    if (index != -1) {
      allSiswa[index] = SiswaModel(
        nama: nama ?? allSiswa[index].nama,
        nilai: nilai ?? allSiswa[index].nilai,
        category: category ?? allSiswa[index].category,
        imagePath: imagePath,
        examType: allSiswa[index].examType,
      );
      updateDashboardStats();
      await saveStudentsToPrefs();
    }
  }

  void updateExamFilter(String filter) {
    selectedExamFilter.value = filter;
    if (filter == 'semua') {
      filteredAllSiswa.value = allSiswa;
    } else {
      filteredAllSiswa.value =
          allSiswa
              .where(
                (s) => s.examType.toUpperCase().contains(filter.toUpperCase()),
              )
              .toList();
    }
    updateDashboardStats();
    updateCategoryData();
  }

  String _normalizeCategory(String raw) {
    final normalized = raw.toLowerCase().trim();
    if (normalized.contains('matematika') ||
        normalized.contains('mtk') ||
        normalized.contains('math'))
      return 'Matematika';
    if (normalized.contains('ipas')) return 'IPAS';
    if (normalized.contains('pkn')) return 'PKN';
    if (normalized.contains('bahasa indonesia') ||
        normalized.contains('bindonesia'))
      return 'Bahasa Indonesia';
    if (normalized.contains('pjok')) return 'PJOK';
    return raw; // fallback
  }

  String _safeString(dynamic value, String defaultValue) {
    if (value == null) return defaultValue;
    final str = value.toString().trim();
    return str.isEmpty ? defaultValue : str;
  }

  String _extractImagePath(dynamic item) {
    try {
      dynamic image = item['image'] ?? item['imagePath'];
      if (image == null) return '';
      if (image is File) return image.path;
      return image.toString().trim();
    } catch (e) {
      print('Image path error: $e');
      return '';
    }
  }

  List<int> _getScoreDistribution(List<int> scores) {
    final dist = [0, 0, 0, 0, 0];
    for (int score in scores) {
      if (score <= 59)
        dist[0]++;
      else if (score <= 69)
        dist[1]++;
      else if (score <= 79)
        dist[2]++;
      else if (score <= 89)
        dist[3]++;
      else
        dist[4]++;
    }
    return dist;
  }

  List<UniqueStudent> getUniqueStudents() {
    print(
      '🔍 getUniqueStudents: filteredAllSiswa=${filteredAllSiswa.length} (filter: ${selectedExamFilter.value})',
    );
    final Map<String, List<SiswaModel>> grouped = {};
    for (final s in filteredAllSiswa) {
      final key = s.nama.toLowerCase().trim();
      grouped.putIfAbsent(key, () => []).add(s);
    }
    print(
      '📈 Grouped keys: ${grouped.keys.length}, sizes: ${grouped.values.map((l) => l.length).toList()}',
    );

    final List<UniqueStudent> uniques = [];
    for (final entry in grouped.entries) {
      final entries = entry.value;
      if (entries.isEmpty) continue;

      final allNilai = entries.map((s) => s.nilai).toList();
      final totalNilai = allNilai.reduce((a, b) => a + b);
      final avgNilai = totalNilai / allNilai.length;

      final subjectGroups = <String, List<int>>{};
      for (final s in entries) {
        subjectGroups.putIfAbsent(s.category, () => []).add(s.nilai);
      }
      final subjectAverages = <String, double>{};
      for (final subEntry in subjectGroups.entries) {
        final subAvg =
            subEntry.value.reduce((a, b) => a + b) / subEntry.value.length;
        subjectAverages[subEntry.key] = subAvg;
      }

      final sortedNilai = allNilai..sort();
      uniques.add(
        UniqueStudent(
          nama: entry.value.first.nama,
          avgNilai: avgNilai,
          subjectCount: subjectGroups.length,
          subjectAverages: subjectAverages,
          bestNilai: sortedNilai.last,
          worstNilai: sortedNilai.first,
          allEntries: entries,
        ),
      );
    }
    uniques.sort((a, b) => b.avgNilai.compareTo(a.avgNilai));
    print('✨ Returning ${uniques.length} unique students');
    return uniques;
  }

  void updateCategoryData() {
    // Rebuild siswaByCategory from filteredAllSiswa
    siswaByCategory.clear();
    for (final s in filteredAllSiswa) {
      siswaByCategory.update(
        s.category,
        (list) => [...list, s],
        ifAbsent: () => [s],
      );
    }
    // Compute stats
    categoryStats.clear();
    for (String cat in siswaByCategory.keys) {
      final list = siswaByCategory[cat]!;
      if (list.isNotEmpty) {
        final scores = list.map((s) => s.nilai).toList();
        final avg = scores.reduce((a, b) => a + b) / scores.length;
        final sorted = List<int>.from(scores)..sort();
        final dist = _getScoreDistribution(scores);
        categoryStats[cat] = CategoryStats(
          category: cat,
          count: list.length,
          average: avg,
          distribution: dist,
          highest: sorted.last,
          lowest: sorted.first,
          difficulty: 0.3,
        );
      }
    }
  }

  void updateDashboardStats() {
    print('🔄 Updating dashboard stats... allSiswa: ${allSiswa.length}');
    uniqueStudents.value = getUniqueStudents();
    print('📊 uniqueStudents: ${uniqueStudents.length}');
    totalSiswa.value = uniqueStudents.length;
    if (uniqueStudents.isNotEmpty) {
      final total = uniqueStudents
          .map((u) => u.avgNilai)
          .reduce((a, b) => a + b);
      rataRataNilai.value = total / uniqueStudents.length;
    } else {
      rataRataNilai.value = 0;
    }
    print(
      '✅ Stats updated: totalSiswa=${totalSiswa.value}, rataRata=${rataRataNilai.value}',
    );
  }

  List<SiswaModel> getSiswaByCategory(String category) {
    String catLower = category.toLowerCase();
    final candidates =
        siswaByCategory.entries
            .where((entry) => entry.key.toLowerCase().contains(catLower))
            .expand((entry) => entry.value)
            .toList();
    candidates.sort((a, b) => b.nilai.compareTo(a.nilai));
    print('🔍 getSiswaByCategory("$category"): ${candidates.length} siswa');
    return candidates;
  }

  CategoryStats? getCategoryStats(String category) => categoryStats[category];

  Future<void> _migrateOldData() async {
    if (_prefs == null || !_prefs!.containsKey(_oldStudentsKey)) return;

    try {
      final oldJson = _prefs!.getString(_oldStudentsKey) ?? '[]';
      final List<dynamic> oldList = json.decode(oldJson);
      final oldStudents =
          oldList.map<SiswaModel>((j) => SiswaModel.fromJson(j)).toList();

      final Map<String, List<SiswaModel>> migrated = {};
      for (var student in oldStudents) {
        final cat = _normalizeCategory(student.category);
        migrated.putIfAbsent(cat, () => []).add(student);
      }

      // Save migrated data
      for (String cat in migrated.keys) {
        await _saveCategory(cat, migrated[cat]!);
      }

      // Clear old key
      await _prefs!.remove(_oldStudentsKey);
      print(
        '🔄 Migrated ${oldStudents.length} old students to per-category storage',
      );
    } catch (e) {
      print('❌ Migration error: $e');
    }
  }

  int getTotalStudents(String category) {
    final list = getSiswaByCategory(category);
    print('📊 Total $category students: ${list.length}');
    return list.length;
  }

  List<int> getQuestionErrorCounts(String category) {
    final siswa = getSiswaByCategory(category);
    print('📊 Error counts for $category: siswa=${siswa.length}');
    if (siswa.isEmpty) {
      print('   ⚠️ NO SISWA - charts will be 0');
      return [];
    }

    int maxQuestions = siswa.map((s) => s.numQuestions).reduce(math.max);
    List<int> errors = List.filled(math.max(maxQuestions, 15), 0);
    for (final s in siswa) {
      final qcLen = s.questionCorrect.length;
      print('   ${s.nama}: qcLen=$qcLen');
      for (int q = 0; q < math.min(qcLen, 15); q++) {
        if (!s.questionCorrect[q]) {
          errors[q]++;
        }
      }
    }
    print('   Final errors: $errors');
    return errors;
  }

  Map<String, CategoryStats> getGroupStats() {
    final groups = <String, CategoryStats>{};
    for (String group in categoryGroups.keys) {
      final groupScores = <int>[];
      for (String cat in categoryGroups[group]!) {
        groupScores.addAll(getSiswaByCategory(cat).map((s) => s.nilai));
      }
      if (groupScores.isNotEmpty) {
        final avg = groupScores.reduce((a, b) => a + b) / groupScores.length;
        groups[group] = CategoryStats(
          category: group,
          count: groupScores.length,
          average: avg,
          distribution: [0, 0, 0, 0, 0],
          highest: groupScores.reduce(math.max),
          lowest: groupScores.reduce(math.min),
          difficulty: 0.3,
        );
      }
    }
    return groups;
  }

  Future<void> clearAllData() async {
    // ✅ COMPLETE WIPE: Remove all persistent data including answer keys
    final prefs = await SharedPreferences.getInstance();
    final allKeys = prefs.getKeys();
    for (String key in allKeys) {
      if (key.startsWith('dashboard_students_') ||
          key == 'ljk_images' ||
          key == 'teacher_keys' ||
          key == 'dashboard_students') {
        await prefs.remove(key);
        print('🗑️ Wiped key: $key');
      }
    }

    // Clear teacher answer keys service
    await TeacherService.init();
    await TeacherService.clear();

    // Clear memory state
    allSiswa.clear();
    siswaByCategory.clear();
    categoryStats.clear();
    uniqueStudents.clear();
    totalSiswa.value = 0;
    rataRataNilai.value = 0;

    updateDashboardStats();
    await saveStudentsToPrefs(); // Save truly empty state

    Get.snackbar(
      'Complete Wipe ✅',
      'All students, LJK images & ANSWER KEYS permanently deleted!',
      backgroundColor: const Color(0xFF4CAF50),
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );
  }
}
