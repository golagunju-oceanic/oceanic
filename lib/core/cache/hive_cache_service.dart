import 'dart:convert';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

class HiveCacheService {
  HiveCacheService._internal();
  static final HiveCacheService instance = HiveCacheService._internal();
  factory HiveCacheService() => instance;

  static const String _boxName = 'app_api_cache';

  /// Call this once in main.dart before runApp()
  Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(_boxName);
    }
  }

  Box get _box => Hive.box(_boxName);

  /// Save backend response to Hive.
  /// Accepts either a raw JSON String (e.g., from http) or a Map/List (e.g., from Dio).
  Future<void> save(String key, dynamic data) async {
    final String jsonString = data is String ? data : jsonEncode(data);

    await _box.put(key, {
      'payload': jsonString,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Returns decoded JSON (Map<String, dynamic> or List<dynamic>), or null if not cached.
  dynamic getJson(String key) {
    final entry = _box.get(key) as Map?;
    if (entry == null) return null;

    final payload = entry['payload'] as String?;
    if (payload == null) return null;

    return jsonDecode(payload);
  }

  /// Returns the raw cached JSON String, or null if not cached.
  String? getRaw(String key) {
    final entry = _box.get(key) as Map?;
    return entry?['payload'] as String?;
  }

  /// Check if a cache entry exists for this key
  bool hasCache(String key) {
    return _box.containsKey(key);
  }

  /// Optional: get when this screen's data was last fetched/cached
  DateTime? getLastUpdated(String key) {
    final entry = _box.get(key) as Map?;
    final timestamp = entry?['updatedAt'] as int?;
    if (timestamp == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(timestamp);
  }

  /// Delete cache for a specific feature/key
  Future<void> delete(String key) async {
    await _box.delete(key);
  }

  /// Clear ALL cached data (call this in your Auth logout flow)
  Future<void> clearAll() async {
    await _box.clear();
  }
}
