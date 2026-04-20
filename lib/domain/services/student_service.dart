import '../../../data/models/answer_models.dart';
import '../../../core/exam_constants.dart';
import 'teacher_service.dart';
import 'scoring_service.dart'; // ✅ Use merged production service

/**
 * PRODUCTION StudentService - Full auto-scoring pipeline
 * 
 * Pipeline:
 * 1. Find matching teacher key (exam + subject)
 * 2. Build nomor-maps from List<String> answers
 * 3. scoreByNomor (YOLO-ready)
 * 4. Return ScoringResult w/ details
 */

class StudentService {
  /// MAIN: Auto-score student vs matching teacher key
  static ScoringResult scoreStudent(AnswerItem studentData) {
    print('🎯 === AUTO-SCORING START ===');
    print(
      '📄 ${studentData.name} | ${studentData.subject}/${studentData.examType} | ${studentData.answers.length} Qs',
    );

    final matchingKey = studentData.getMatchingTeacherKey(TeacherService.keys);

    if (matchingKey == null) {
      print('⚠️ No matching key found');
      final details = _buildEmptyDetails(studentData.answers.length);
      return ScoringResult(
        score: 0,
        correctCount: 0,
        totalQuestions: studentData.answers.length,
        details: details,
      );
    }

    print('✅ Key matched: ${matchingKey.name}');

    // Build nomor-maps (1-based)
    final studentAnswersMap = _buildNomorAnswers(
      studentData.answers,
      'student',
    );
    final teacherAnswersMap = _buildNomorAnswers(
      matchingKey.answers,
      'teacher',
    );

    print(
      '🔄 Student sample: ${studentAnswersMap.take(3).map((m) => '${m['nomor']}:${m['jawaban']}').toList()}',
    );
    print(
      '🔄 Teacher sample: ${teacherAnswersMap.take(3).map((m) => '${m['nomor']}:${m['jawaban']}').toList()}',
    );

    // Score using PRODUCTION service
    final scoreResult = ScoringService.scoreByNomor(
      studentAnswersMap,
      teacherAnswersMap,
    );

    // Convert details
    final details =
        scoreResult['details'].map<QuestionResult>((detail) {
          final raw =
              detail['studentRaw']?.toString() ?? detail['student'] ?? '';
          return QuestionResult(
            number: int.tryParse(detail['nomor'].toString()) ?? 0,
            studentAnswer: raw,
            teacherAnswer: detail['teacher']?.toString(),
            isCorrect: detail['isCorrect'] ?? false,
            reason: detail['reason'] ?? 'Unknown',
          );
        }).toList();

    final result = ScoringResult(
      score: scoreResult['percentage'],
      correctCount: scoreResult['score'],
      totalQuestions: scoreResult['totalMatched'],
      details: details,
      usedTeacherKey: matchingKey,
    );

    print(
      '🎉 FINAL: ${result.correctCount}/${result.totalQuestions} = ${result.score?.toStringAsFixed(1)}%',
    );
    print('🎯 === AUTO-SCORING END ===');
    return result;
  }

  /// Build [{'nomor':1, 'jawaban':norm, 'jawabanRaw':raw}, ...]
  static List<Map<String, dynamic>> _buildNomorAnswers(
    List<String> answers,
    String type,
  ) {
    return List.generate(answers.length, (index) {
      final raw = answers[index];
      final normalized = ScoringService.normalizeAnswer(raw);
      return {
        'nomor': (index + 1).toString(),
        'jawaban': normalized,
        'jawabanRaw': raw,
      };
    });
  }

  /// No-key fallback details
  static List<QuestionResult> _buildEmptyDetails(int length) {
    return List.generate(
      length,
      (i) => QuestionResult(
        number: i + 1,
        studentAnswer: '',
        teacherAnswer: null,
        isCorrect: false,
        reason: 'No matching teacher key',
      ),
    );
  }

  /// Raw scan → AnswerItem (for YOLO/LJK upload)
  static AnswerItem fromScanData({
    required String name,
    required String imagePath,
    required String examName,
    required String subject,
    List<String> answers = const [],
  }) {
    return AnswerItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      examType: ExamType.fromString(examName),
      subject: subject,
      answers: answers,
      updatedAt: DateTime.now(),
      isTeacherKey: false,
      imagePath: imagePath,
    );
  }
}