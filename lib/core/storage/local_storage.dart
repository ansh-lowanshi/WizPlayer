import 'package:hive/hive.dart';

class LocalStorage {
  static const String boxName = 'app_storage';

  static final Box _box = Hive.box(boxName);

  // ── String lists ─────────────────────────────────────────────────────────
  static List<String> getList(String key) {
    final list = _box.get(key);
    if (list == null) return [];
    return List<String>.from(list);
  }

  static void saveList(String key, List<String> data) {
    _box.put(key, data);
  }

  // ── Maps (used by UserPlaylistService) ───────────────────────────────────
  static Map<String, dynamic>? getMap(String key) {
    final raw = _box.get(key);
    if (raw == null) return null;
    return Map<String, dynamic>.from(raw as Map);
  }

  static void saveMap(String key, Map<String, dynamic> data) {
    _box.put(key, data);
  }

  static void delete(String key) {
    _box.delete(key);
  }
}