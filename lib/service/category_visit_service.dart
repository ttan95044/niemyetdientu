import 'package:shared_preferences/shared_preferences.dart';

class CategoryVisitService {
  static const String _keyPrefix = 'category_visit_count_';
  static const String _savedCodesKey = 'category_codes';

  static String _keyForCode(String code) => '$_keyPrefix$code';

  static Future<int> increment(String code) async {
    if (code.isEmpty) {
      throw ArgumentError.value(
        code,
        'code',
        'Mã danh mục không được để trống',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final nextCount = (prefs.getInt(_keyForCode(code)) ?? 0) + 1;
    final saved = await prefs.setInt(_keyForCode(code), nextCount);
    if (!saved) {
      throw StateError('Không thể lưu lượt xem cho danh mục "$code"');
    }

    return nextCount;
  }

  static Future<int> getCount(String code) async {
    if (code.isEmpty) {
      throw ArgumentError.value(
        code,
        'code',
        'Mã danh mục không được để trống',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyForCode(code)) ?? 0;
  }

  static Future<void> saveCodes(Iterable<String> codes) async {
    final prefs = await SharedPreferences.getInstance();
    final savedCodes =
        codes
            .map((code) => code.trim())
            .where((code) => code.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    final saved = await prefs.setStringList(_savedCodesKey, savedCodes);
    if (!saved) {
      throw StateError('Không thể lưu danh sách mã lĩnh vực');
    }
  }

  static Future<List<String>> getSavedCodes() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCodes = prefs.getStringList(_savedCodesKey);
    if (savedCodes != null) return savedCodes;

    final legacyCodes = <String>[];
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_keyPrefix) && (prefs.getInt(key) ?? 0) > 0) {
        legacyCodes.add(key.substring(_keyPrefix.length));
      }
    }

    legacyCodes.sort();
    return legacyCodes;
  }
}
