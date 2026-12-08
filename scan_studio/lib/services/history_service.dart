import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_record.dart';

/// Lưu lịch sử quét vào SharedPreferences (dạng JSON).
/// Dùng [ValueNotifier] để các màn hình tự cập nhật khi có kết quả mới.
class HistoryService {
  HistoryService._();
  static final instance = HistoryService._();

  static const _key = 'scan_history_v1';
  static const _maxItems = 200;

  final ValueNotifier<List<ScanRecord>> records = ValueNotifier([]);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    records.value = raw
        .map((e) => ScanRecord.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();
  }

  /// Thêm bản ghi mới lên đầu. Nếu cùng nội dung + nguồn đã được quét trong
  /// 1 phút gần đây (vd. phân tích lại cùng một ảnh) thì chỉ đưa lên đầu,
  /// không tạo bản trùng.
  Future<void> add(ScanRecord record) async {
    final list = [
      record,
      ...records.value.where(
        (e) =>
            !(e.value == record.value &&
                e.source == record.source &&
                record.time.difference(e.time).inSeconds.abs() < 60),
      ),
    ];
    if (list.length > _maxItems) list.removeRange(_maxItems, list.length);
    records.value = list;
    await _save();
  }

  Future<void> remove(ScanRecord record) async {
    records.value = records.value.where((e) => e != record).toList();
    await _save();
  }

  Future<void> clear() async {
    records.value = [];
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      records.value.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }
}
