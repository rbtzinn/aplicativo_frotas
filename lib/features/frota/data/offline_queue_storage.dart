import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../app/config/constants.dart';

class OfflineQueueStorage {
  Future<List<Map<String, dynamic>>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(AppConstants.offlineQueueKey);
    if (stored == null) return [];

    try {
      final decoded = jsonDecode(stored);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<Map<String, dynamic>> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.offlineQueueKey, jsonEncode(queue));
  }
}
