import 'package:flutter/foundation.dart';

import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/repositories/scan_repository.dart';

/// Trạng thái lịch sử quét cho giao diện.
///
/// Giữ danh sách bản ghi trong một [ValueNotifier]; widget nào cần thì bọc
/// bằng `ValueListenableBuilder` để tự vẽ lại khi dữ liệu đổi.
/// Mọi thao tác ghi đi qua [ScanRepository] (SQLite) rồi nạp lại danh sách.
class HistoryController {
  HistoryController(this._repo);

  final ScanRepository _repo;

  /// Toàn bộ lịch sử, mới nhất trước.
  final ValueNotifier<List<ScanRecord>> records = ValueNotifier(const []);

  Future<void> load() async {
    records.value = await _repo.search();
  }

  /// Lưu kết quả quét. Bỏ qua chuỗi rỗng (vd. người dùng huỷ quét).
  Future<ScanRecord?> add(ScanRecord record) async {
    if (record.value.trim().isEmpty) return null;
    final saved = await _repo.insert(record);
    await load();
    return saved;
  }

  Future<List<ScanRecord>> search(ScanQuery query) => _repo.search(query);

  Future<ScanRecord> toggleFavorite(ScanRecord record) async {
    final id = record.id;
    if (id == null) return record;
    final updated = record.copyWith(isFavorite: !record.isFavorite);
    await _repo.setFavorite(id, updated.isFavorite);
    await load();
    return updated;
  }

  Future<void> remove(ScanRecord record) async {
    final id = record.id;
    if (id == null) return;
    await _repo.delete(id);
    await load();
  }

  Future<void> removeMany(Iterable<int> ids) async {
    await _repo.deleteMany(ids);
    await load();
  }

  Future<void> clear() async {
    await _repo.clear();
    await load();
  }
}
