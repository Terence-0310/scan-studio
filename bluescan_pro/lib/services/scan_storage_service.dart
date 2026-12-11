import 'package:shared_preferences/shared_preferences.dart';
import '../models/scan_item.dart';

class ScanStorageService {
  static const String _storageKey = 'bluescan_history_v2';

  Future<List<ScanItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_storageKey);

    if (rawList == null || rawList.isEmpty) {
      return [];
    }

    return rawList.map((e) => ScanItem.fromJson(e)).toList()
      ..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
  }

  Future<void> saveItems(List<ScanItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = items.map((e) => e.toJson()).toList();
    await prefs.setStringList(_storageKey, encoded);
  }
}
