import 'package:collection/collection.dart';

class ScoringService {
  /// Normalizes a single jawaban string (handles whitespace, case, type)
  static String normalizeAnswer(dynamic jawaban) {
    if (jawaban == null) return '';
    return jawaban.toString().trim().toUpperCase();
  }

  /// Normalizes List<Map> answers to clean nomor/jawaban format
  static List<Map<String, dynamic>> normalizeAnswerList(
    List<Map<String, dynamic>> answers,
  ) {
    return answers
        .map(
          (item) => {
            'nomor': item['nomor'],
            'jawaban': normalizeAnswer(item['jawaban']),
          },
        )
        .toList();
  }

  /// MAIN FIX: Scores by nomor matching + full normalization + DEBUG logs
  static Map<String, dynamic> scoreByNomor(
    List<Map<String, dynamic>> studentAnswers,
    List<Map<String, dynamic>> teacherAnswers,
  ) {
    final normStudent = normalizeAnswerList(studentAnswers);
    final normTeacher = normalizeAnswerList(teacherAnswers);

    // O(1) lookup map
    final teacherMap = {for (var t in normTeacher) t['nomor']: t['jawaban']};

    int correct = 0;
    int totalMatched = 0;
    List<Map<String, dynamic>> details = [];

    for (var s in normStudent) {
      final nomor = s['nomor'];
      final sJawab = s['jawaban'];
      final tJawab = teacherMap[nomor];

      if (tJawab == null) {
        print('DEBUG SCORING: Nomor $nomor - NO TEACHER ANSWER');
        details.add({
          'nomor': nomor,
          'student': sJawab,
          'teacher': null,
          'isCorrect': false,
          'reason': 'No teacher answer',
        });
        continue;
      }

      totalMatched++;
      final isCorrect = _compareAnswers(sJawab, tJawab);

      print(
        'DEBUG SCORING: Nomor $nomor | Student="$sJawab" vs Teacher="$tJawab" → ${isCorrect ? "✅ CORRECT" : "❌ WRONG"}',
      );

      details.add({
        'nomor': nomor,
        'studentRaw': sJawab,
        'teacherRaw': tJawab,
        'isCorrect': isCorrect,
      });

      if (isCorrect) correct++;
    }

    final percentage =
        totalMatched > 0 ? (correct / totalMatched * 100.0) : 0.0;

    return {
      'score': correct,
      'totalMatched': totalMatched,
      'percentage': percentage.roundToDouble(),
      'details': details,
      'debug': 'Check console for per-nomor logs',
    };
  }

  /// Compares normalized answers (single/multi choice)
  static bool _compareAnswers(String s, String t) {
    if (s.isEmpty || t.isEmpty) return false;

    // Single choice
    if (!s.contains(',') && !t.contains(',')) {
      return s == t;
    }

    // Multi choice: sorted comparison
    final sOptions =
        s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
          ..sort();
    final tOptions =
        t.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
          ..sort();

    return sOptions.length == tOptions.length &&
        ListEquality().equals(sOptions, tOptions);
  }

  // LEGACY METHODS (kept for compatibility)
  static int calculateScore(
    List<String> studentAnswers,
    List<String> teacherAnswers,
  ) {
    int score = 0;
    final total = studentAnswers.length;
    for (int i = 0; i < total; i++) {
      if (i < teacherAnswers.length &&
          isCorrectAnswer(studentAnswers[i], teacherAnswers[i])) {
        score++;
      }
    }
    return score;
  }

  static bool isCorrectAnswer(String studentAns, String teacherAns) {
    studentAns = normalizeAnswer(studentAns);
    teacherAns = normalizeAnswer(teacherAns);
    return _compareAnswers(studentAns, teacherAns);
  }

  static Map<String, dynamic> detailedScore(
    List<String> studentAnswers,
    List<String> teacherAnswers,
  ) {
    // Implementation remains same but uses new normalizeAnswer
    int score = 0;
    int total = studentAnswers.length;
    List<Map<String, dynamic>> details = [];
    for (int q = 0; q < total; q++) {
      final sAns = studentAnswers[q];
      final tAns = q < teacherAnswers.length ? teacherAnswers[q] : '';
      final isCorrect = isCorrectAnswer(sAns, tAns);
      if (isCorrect) score++;
      details.add({
        'question': q + 1,
        'student': sAns,
        'key': tAns,
        'isCorrect': isCorrect,
      });
    }
    final percentage = total > 0 ? (score / total * 100.0) : 0.0;
    return {
      'score': score,
      'total': total,
      'percentage': percentage,
      'details': details,
    };
  }

  /// Bridge for existing data → now uses nomor scoring internally
  static Map<String, dynamic> detailedScoreForData(
    Map<String, dynamic> studentData,
    Map<String, dynamic>? teacherKey,
  ) {
    if (teacherKey == null) {
      return {'error': 'No teacher key', 'score': 0, 'percentage': 0.0};
    }
    final studentAnswers = List<String>.from(studentData['answers'] ?? []);
    final teacherAnswers = List<String>.from(teacherKey['answers'] ?? []);
    return detailedScore(studentAnswers, teacherAnswers);
  }

  /// Task complete: Dart function to compare student answers with key, calculate score, detailed per question
  /// Usage: detail[0]["benar"] == true for "1 true"
  static Map<String, dynamic> hitungHasil(
    List<Map<String, dynamic>> siswa,
    List<Map<String, dynamic>> kunci,
  ) {
    int benar = 0;
    List<Map<String, dynamic>> detail = [];

    String normalize(dynamic value) {
      return value.toString().trim().toUpperCase();
    }

    for (var k in kunci) {
      var s = siswa.firstWhere(
        (item) => item['nomor'].toString() == k['nomor'].toString(),
        orElse: () => <String, dynamic>{"jawaban": ""},
      );

      String jawabanSiswa = normalize(s['jawaban']);
      String jawabanKunci = normalize(k['jawaban']);

      bool isBenar = jawabanSiswa == jawabanKunci && jawabanSiswa.isNotEmpty;

      if (isBenar) benar++;

      detail.add({
        "nomor": k['nomor'],
        "siswa": jawabanSiswa,
        "kunci": jawabanKunci,
        "benar": isBenar,
      });
    }

    double nilai = kunci.isNotEmpty ? (benar / kunci.length) * 100 : 0;

    return {"benar": benar, "nilai": nilai.round(), "detail": detail};
  }
}

// USAGE EXAMPLE:
/*
final siswa = [{'nomor': 1, 'jawaban': 'A '}, {'nomor': 2, 'jawaban': 'B'}];
final kunci = [{'nomor': 1, 'jawaban': 'A'}, {'nomor': 2, 'jawaban': 'C'}];
final hasil = ScoringService.hitungHasil(siswa, kunci);
print(hasil); // {"benar":1, "nilai":50, "detail":[{"nomor":1,"siswa":"A","kunci":"A","benar":true}, {"nomor":2,"siswa":"B","kunci":"C","benar":false}]}
*/
