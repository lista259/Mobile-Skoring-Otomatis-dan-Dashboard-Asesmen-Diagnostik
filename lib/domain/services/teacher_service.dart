import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/models/answer_models.dart';
import '../../../core/exam_constants.dart';
import 'package:collection/collection.dart';

/// PRODUCTION TeacherService - Persistent answer keys management
class TeacherService {
  static const String _keysKey = 'teacher_keys';
  static List<AnswerItem> _teacherKeys = [];
  static bool _initialized = false;
  static SharedPreferences? _prefs;

  /// Initialize (call in main.dart or init)
  static Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    await _loadKeys();
    _initialized = true;
  }

  /// Add new teacher key + auto-save
  static Future<void> addKey(AnswerItem key) async {
    await init();
    _teacherKeys.add(key);
    await _saveKeys();
    print('✅ Added teacher key: ${key.subject}/${key.examType}');
  }

  /// Remove key by ID + auto-save
  static Future<void> removeKey(String id) async {
    await init();
    _teacherKeys.removeWhere((k) => k.id == id);
    await _saveKeys();
  }

  /// Update entire list + auto-save
  static Future<void> setKeys(List<AnswerItem> keys) async {
    await init();
    _teacherKeys = keys;
    await _saveKeys();
  }

  /// Get all keys (unmodifiable)
  static List<AnswerItem> get keys => List.unmodifiable(_teacherKeys);

  /// Clear all + save
  static Future<void> clear() async {
    await init();
    _teacherKeys.clear();
    await _saveKeys();
  }

  /// Find best matching key (exact exam + subject)
  static AnswerItem? findByExamCategory(String examName, String subject) {
    final exam = ExamType.fromString(examName);
    return _teacherKeys.firstWhereOrNull(
      (key) =>
          key.isTeacherKey &&
          key.examType == exam &&
          key.subject.toLowerCase() == subject.toLowerCase(),
    );
  }

  /// Get filtered keys
  static List<AnswerItem> getKeysBy({String? examName, String? subject}) {
    final exam = examName != null ? ExamType.fromString(examName) : null;
    return _teacherKeys.where((key) {
      final matchesExam = exam == null || key.examType == exam;
      final matchesSubject =
          subject == null ||
          key.subject.toLowerCase().contains(subject.toLowerCase());
      return key.isTeacherKey && matchesExam && matchesSubject;
    }).toList();
  }

  /// Convert legacy Map → AnswerItem
  static AnswerItem fromLegacyMap(Map<String, dynamic> data) {
    return AnswerItem.fromJson({...data, 'type': 'teacher_key'});
  }

  /// PRIVATE: Load from prefs
  static Future<void> _loadKeys() async {
    final jsonString = _prefs?.getString(_keysKey) ?? '[]';
    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      _teacherKeys =
          jsonList
              .map<AnswerItem>((json) => AnswerItem.fromJson(json))
              .toList();
      print('📂 Loaded ${_teacherKeys.length} teacher keys');
    } catch (e) {
      print('⚠️ Load keys error: $e');
      _teacherKeys = [];
    }
  }

  /// PRIVATE: Save to prefs
  static Future<void> _saveKeys() async {
    if (_prefs == null) return;
    final jsonList = _teacherKeys.map((key) => key.toJson()).toList();
    final jsonString = jsonEncode(jsonList);
    await _prefs!.setString(_keysKey, jsonString);
    print('💾 Saved ${_teacherKeys.length} keys');
  }
}