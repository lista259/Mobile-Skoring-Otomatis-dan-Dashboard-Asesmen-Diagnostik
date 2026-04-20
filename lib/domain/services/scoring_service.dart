import 'package:collection/collection.dart';
import '../../../core/exam_constants.dart';

/**
 * PRODUCTION ScoringService - Single source of truth
 * Merged from _improved + service/ (YOLO-ready, full-featured, debug logs)
 * 
 * Features:
 * ✅ YOLO label conversion: option_a → A
 * ✅ nomor-matching + auto-sort (int/string safe)
 * ✅ Single/multi-choice (comma, sorted)
 * ✅ Full normalization + debug logs
 * ✅ Detailed per-question results
 */

class ScoringService {
  /// Converts YOLO labels to standard A/B/C/D/E
  static String convertYoloLabel(dynamic rawLabel) {
    if (rawLabel == null) return '';
    final label = rawLabel.toString().trim().toUpperCase();
    switch (label) {
      case 'OPTION_A':
      case 'OPTIONA':
      case 'A_OPTION':
        return 'A';
      case 'OPTION_B':
      case 'OPTIONB':
      case 'B_OPTION':
        return 'B';
      case 'OPTION_C':
      case 'OPTIONC':
      case 'C_OPTION':
        return 'C';
      case 'OPTION_D':
      case 'OPTIOND':
      case 'D_OPTION':
        return 'D';
      case 'OPTION_E':
      case 'OPTIONE':
      case 'E_OPTION':
        return 'E';
      default:
        return label;
    }
  }

  /// Normalizes single answer (YOLO-safe, trim/upper)
  static String normalizeAnswer(dynamic jawaban) {
    if (jawaban == null) return '';
    final converted = convertYoloLabel(jawaban);
    return converted.trim().toUpperCase();
  }

  /// Sorts answers by nomor key (int/string safe)
  static List<Map<String, dynamic>> sortAnswersByNomor(
    List<Map<String, dynamic>> answers,
  ) {
    return List<Map<String, dynamic>>.from(
      answers.map((item) {
        final nomorStr = item['nomor']?.toString().trim() ?? '';
        return Map<String, dynamic>.from(item)..['nomorStr'] = nomorStr;
      }),
    )..sort((a, b) => int.parse(a['nomorStr']).compareTo(int.parse(b['nomorStr'])));
  }

  /// Normalize List<Map> → clean nomor/jawaban + raw preserve
  static List<Map<String, dynamic>> normalizeAnswerList(
    List<Map<String, dynamic>> answers,
  ) {
    return answers.map((item) {
      final rawJawaban = item['jawaban'];
      final normalizedJawaban = normalizeAnswer(rawJawaban);
      final map = {
        'nomor': item['nomor'],
        'jawaban': normalizedJawaban,
        'jawabanRaw': rawJawaban,
      };
      if (item.containsKey('nomorStr')) map['nomorStr'] = item['nomorStr'];
      return map;
    }).toList();
  }

  /// MAIN: nomor-matched scoring (YOLO/LJK-ready w/ full debug)
  static Map<String, dynamic> scoreByNomor(
    List<Map<String, dynamic>> studentAnswers,
    List<Map<String, dynamic>> teacherAnswers,
  ) {
    print('🔍 === SCORING START ===');
    print(
      '📊 Student: ${studentAnswers.length}, Teacher: ${teacherAnswers.length}',
    );

    final sortedStudent = sortAnswersByNomor(
      normalizeAnswerList(studentAnswers),
    );
    final sortedTeacher = sortAnswersByNomor(
      normalizeAnswerList(teacherAnswers),
    );

    final teacherMap = {
      for (var t in sortedTeacher)
        t['nomorStr'] ?? t['nomor'].toString(): t['jawaban'],
    };

    int correct = 0;
    int totalMatched = 0;
    List<Map<String, dynamic>> details = [];

    for (var s in sortedStudent) {
      final nomor = s['nomor'];
      final nomorKey = s['nomorStr'] ?? nomor.toString();
      final sJawab = s['jawaban'];
      final sRaw = s['jawabanRaw'];
      final tJawab = teacherMap[nomorKey];

      print('🔎 $nomor | S:"$sJawab" (raw:$sRaw) | T:"$tJawab"');

      if (tJawab == null) {
        print('  ❌ No teacher for $nomor');
        details.add({
          'nomor': nomor,
          'student': sJawab,
          'studentRaw': sRaw,
          'teacher': null,
          'isCorrect': false,
          'reason': 'No teacher answer',
        });
        continue;
      }

      totalMatched++;
      final isCorrect = _compareAnswers(sJawab, tJawab);
      details.add({
        'nomor': nomor,
        'studentRaw': sRaw,
        'student': sJawab,
        'teacher': tJawab,
        'isCorrect': isCorrect,
        'reason': isCorrect ? 'Correct' : 'Mismatch',
      });

      print('  ${isCorrect ? '✅' : '❌'} $sJawab == $tJawab');
      if (isCorrect) correct++;
    }

    final percentage =
        totalMatched > 0 ? (correct / totalMatched * 100.0) : 0.0;
    print('🏆 $correct/$totalMatched = ${percentage.toStringAsFixed(1)}%');
    print('🔍 === SCORING END ===');

    return {
      'score': correct,
      'totalMatched': totalMatched,
      'percentage': percentage.roundToDouble(),
      'details': details,
      'debugInfo': {
        'studentCount': studentAnswers.length,
        'teacherCount': teacherAnswers.length,
      },
    };
  }

  /// Enhanced single/multi comparison
  static bool _compareAnswers(String s, String t) {
    if (s.isEmpty || t.isEmpty) return false;

    if (!s.contains(',') && !t.contains(',')) {
      return s == t;
    }

    final sOptions =
        s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
          ..sort();
    final tOptions =
        t.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
          ..sort();

    return sOptions.length == tOptions.length &&
        ListEquality().equals(sOptions, tOptions);
  }

  /// Index-based (List<String>) for legacy/UI preview
  static Map<String, dynamic> detailedScore(
    List<String> studentAnswers,
    List<String> teacherAnswers,
  ) {
    final scoreResult = scoreByNomor(
      List.generate(
        studentAnswers.length,
        (i) => {'nomor': i + 1, 'jawaban': studentAnswers[i]},
      ),
      List.generate(
        teacherAnswers.length,
        (i) => {'nomor': i + 1, 'jawaban': teacherAnswers[i]},
      ),
    );
    return {
      'score': scoreResult['score'],
      'total': studentAnswers.length,
      'percentage': scoreResult['percentage'],
      'details': scoreResult['details'],
    };
  }

  /// Legacy compat
  static int calculateScore(
    List<String> studentAnswers,
    List<String> teacherAnswers,
  ) {
    return detailedScore(studentAnswers, teacherAnswers)['score'] as int;
  }

  static bool isCorrectAnswer(String studentAns, String teacherAns) {
    return _compareAnswers(
      normalizeAnswer(studentAns),
      normalizeAnswer(teacherAns),
    );
  }

  /// Legacy Indonesian naming
  static Map<String, dynamic> hitungHasil(
    List<Map<String, dynamic>> siswa,
    List<Map<String, dynamic>> kunci,
  ) {
    return scoreByNomor(siswa, kunci);
  }
}

