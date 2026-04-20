class CategoryUtils {
  static const Map<String, String> categoryMap = {
    // Canonical lowercase
    'mtk': 'matematika',

    'ipas': 'ipas',

    'pkn': 'pkn',

    'bahasaindonesia': 'bahasaindonesia',
    'b indo': 'bahasaindonesia',
    'bindo': 'bahasaindonesia',

    'pjok': 'pjok',

    'seni': 'seni',

    'agama': 'agama',

    'bahasainggris': 'bahasainggris',
    'bing': 'bahasainggris',

    'bahasadaerah': 'bahasadaerah',
    'bdaerah': 'bahasadaerah',
  };

  static String normalize(String input) {
    if (input.isEmpty) return '';
    final normalized = input.trim().toLowerCase();
    return categoryMap[normalized] ?? normalized;
  }

  static bool matches(String itemCat, String filterCat) {
    return normalize(itemCat) == normalize(filterCat);
  }

  static String getImagePath(Map<String, dynamic> item) {
    try {
      return (item['imagePath'] ?? item['image'] ?? item['imageFile'] ?? '')
              as String? ??
          '';
    } catch (e) {
      return '';
    }
  }

  static bool isValidImagePath(String path) {
    return path.isNotEmpty &&
        (path.endsWith('.jpg') ||
            path.endsWith('.jpeg') ||
            path.endsWith('.png') ||
            path.endsWith('.webp'));
  }
}
