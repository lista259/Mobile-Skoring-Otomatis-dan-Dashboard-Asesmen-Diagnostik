import '../../core/exam_constants.dart';
import '../../domain/services/scoring_service.dart';
import 'package:collection/collection.dart';

/**
 * PRODUCTION Models - Unified for teacher/student w/ computed score
 */

/// Main data model (teacher keys + student LJK)
class AnswerItem {
  final String id;
  final String name;
  final ExamType examType;
  final String subject;
  final List<String> answers; // ['A', 'B,C', ...]
  final DateTime updatedAt;
  final bool isTeacherKey;
  final String? imagePath;
  final double? score; // ✅ NEW: Cached auto-score (null=not computed)

  AnswerItem({
    required this.id,
    required this.name,
    required this.examType,
    required this.subject,
    required this.answers,
    required this.updatedAt,
    required this.isTeacherKey,
    this.imagePath,
    this.score,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'exam': examType.name,
    'category': subject,
    'answers': answers,
    'type': isTeacherKey ? 'teacher_key' : 'student_answer',
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'imagePath': imagePath,
    'score': score,
  };

  factory AnswerItem.fromJson(Map<String, dynamic> json) {
    return AnswerItem(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: json['name'] ?? '',
      examType: ExamType.fromString(json['exam'] ?? 'uts'),
      subject: json['category'] ?? '',
      answers: List<String>.from(json['answers'] ?? []),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] ?? 0),
      isTeacherKey: json['type'] == 'teacher_key',
      imagePath: json['imagePath'],
      score: (json['score'] as num?)?.toDouble(),
    );
  }

  /// Auto-match teacher key
  AnswerItem? getMatchingTeacherKey(List<AnswerItem> teacherKeys) {
    return teacherKeys.firstWhereOrNull(
      (key) =>
          key.isTeacherKey &&
          key.examType == examType &&
          key.subject.toLowerCase() == subject.toLowerCase(),
    );
  }

  /// Quick score preview (requires teacherKeys)\n  AnswerItem? getMatchingTeacherKey(List<AnswerItem> teacherKeys) {\n    return teacherKeys.firstWhereOrNull((key) =>\n        key.isTeacherKey &&\n        key.examType == examType &&\n        key.subject.toLowerCase() == subject.toLowerCase());\n  }
}

/// Per-question result
class QuestionResult {
  final int number;
  final String studentAnswer;
  final String? teacherAnswer;
  final bool isCorrect;
  final String reason;

  QuestionResult({
    required this.number,
    required this.studentAnswer,
    this.teacherAnswer,
    required this.isCorrect,
    required this.reason,
  });
}

/// Full scoring output
class ScoringResult {
  final double score;
  final int correctCount;
  final int totalQuestions;
  final List<QuestionResult> details;
  final AnswerItem? usedTeacherKey;

  ScoringResult({
    required this.score,
    required this.correctCount,
    required this.totalQuestions,
    required this.details,
    this.usedTeacherKey,
  });

  /// Copy AnswerItem with computed score
  AnswerItem toAnswerItem(AnswerItem original) {
    return AnswerItem(
      id: original.id,
      name: original.name,
      examType: original.examType,
      subject: original.subject,
      answers: original.answers,
      updatedAt: DateTime.now(),
      isTeacherKey: false,
      imagePath: original.imagePath,
      score: score,
    );
  }
}