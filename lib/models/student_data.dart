class SiswaModel {
  final String nama;
  final int nilai;
  final String category;
  final String imagePath;
  final String examType;
  final List<bool> questionCorrect; // true=correct, false=wrong
  final int numQuestions;

  SiswaModel({
    required this.nama,
    required this.nilai,
    required this.category,
    required this.imagePath,
    this.examType = 'UTS',
    this.questionCorrect = const [],
    this.numQuestions = 0,
  });

  factory SiswaModel.fromJson(Map<String, dynamic> json) {
    return SiswaModel(
      nama: json['nama'] ?? '',
      nilai: json['nilai'] ?? 0,
      category: json['category'] ?? '',
      imagePath: json['imagePath'] ?? '',
      examType: json['examType'] ?? 'UTS',
      questionCorrect: List<bool>.from(json['questionCorrect'] ?? []),
      numQuestions: json['numQuestions'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nama': nama,
      'nilai': nilai,
      'category': category,
      'imagePath': imagePath,
      'examType': examType,
      'questionCorrect': questionCorrect,
      'numQuestions': numQuestions,
    };
  }
}

class UniqueStudent {
  final String nama;
  final double avgNilai;
  final int subjectCount;
  final Map<String, double>
  subjectAverages; // category -> avg nilai in that subject
  final int bestNilai;
  final int worstNilai;
  final List<SiswaModel> allEntries;

  UniqueStudent({
    required this.nama,
    required this.avgNilai,
    required this.subjectCount,
    required this.subjectAverages,
    required this.bestNilai,
    required this.worstNilai,
    required this.allEntries,
  });
}
