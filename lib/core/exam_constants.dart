/// Core constants for exam types and categories
/// Part of Clean Architecture refactor

enum ExamType {
  uts('UTS'),
  uas('UAS'),
  tryout('Tryout');

  const ExamType(this.displayName);
  final String displayName;

  static ExamType fromString(String value) {
    return ExamType.values.firstWhere(
      (e) => e.name == value.toLowerCase(),
      orElse: () => ExamType.uts,
    );
  }

  static List<ExamType> get all => ExamType.values;
}

/// Subject categories (from existing utils/category_utils.dart)
class SubjectCategory {
  static const List<String> all = [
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

  static const Map<String, String> icons = {
    'Matematika': 'assets/categorymapel/mtk.svg',
    'IPAS': 'assets/categorymapel/ipas.svg',
    'PKN': 'assets/categorymapel/pkn.svg',
    'Bahasa Indonesia': 'assets/categorymapel/bindonesia.svg',
    'PJOK': 'assets/categorymapel/PJOK.svg',
    // Add more as needed
  };
}
