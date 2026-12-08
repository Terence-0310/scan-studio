import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/repositories/app_database.dart';

/// Điều kiện lọc lịch sử.
class ScanQuery {
  const ScanQuery({
    this.keyword = '',
    this.source,
    this.from,
    this.to,
    this.favoritesOnly = false,
  });

  /// Tìm trong nội dung mã (không phân biệt hoa thường).
  final String keyword;

  /// Lọc theo công cụ quét (null = tất cả).
  final String? source;

  /// Khoảng thời gian [from, to).
  final DateTime? from;
  final DateTime? to;
  final bool favoritesOnly;
}

/// Truy cập bảng `scan_records` (CRUD + tìm kiếm + lọc).
///
/// Repository là lớp duy nhất được viết SQL cho lịch sử; giao diện chỉ gọi
/// các hàm có tên dễ hiểu như [insert], [search], [toggleFavorite].
class ScanRepository {
  ScanRepository(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  static const table = 'scan_records';

  /// Khoảng thời gian coi là "quét trùng" (cùng mã + cùng công cụ).
  static const duplicateWindow = Duration(seconds: 60);

  /// Thêm bản ghi. Nếu cùng nội dung + công cụ đã được lưu trong
  /// [duplicateWindow] gần đây thì KHÔNG thêm mới mà chỉ cập nhật thời gian
  /// (đưa lên đầu danh sách). Trả về bản ghi đã lưu (có id).
  ///
  /// Kiểm tra và ghi nằm trong cùng 1 transaction nên hai lần quét gần như
  /// đồng thời cũng không tạo ra bản trùng.
  Future<ScanRecord> insert(ScanRecord record) async {
    return _db.transaction((txn) async {
      final since = record.time.subtract(duplicateWindow);
      final dup = await txn.query(
        table,
        where: 'raw_value = ? AND source = ? AND created_at >= ?',
        whereArgs: [record.value, record.source, since.millisecondsSinceEpoch],
        orderBy: 'created_at DESC',
        limit: 1,
      );
      if (dup.isNotEmpty) {
        final existing = ScanRecord.fromMap(dup.first);
        await txn.update(
          table,
          {'created_at': record.time.millisecondsSinceEpoch},
          where: 'id = ?',
          whereArgs: [existing.id],
        );
        return ScanRecord(
          id: existing.id,
          value: existing.value,
          format: existing.format,
          source: existing.source,
          time: record.time,
          type: existing.type,
          isFavorite: existing.isFavorite,
        );
      }
      final id = await txn.insert(table, record.toMap());
      return record.copyWith(id: id);
    });
  }

  /// Lấy danh sách theo điều kiện, mới nhất trước.
  Future<List<ScanRecord>> search([ScanQuery q = const ScanQuery()]) async {
    final where = <String>[];
    final args = <Object?>[];
    if (q.keyword.trim().isNotEmpty) {
      // LIKE với ESCAPE để ký tự % và _ trong từ khoá không bị hiểu sai.
      final k = q.keyword
          .trim()
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      where.add(r"raw_value LIKE ? ESCAPE '\'");
      args.add('%$k%');
    }
    if (q.source != null) {
      where.add('source = ?');
      args.add(q.source);
    }
    if (q.from != null) {
      where.add('created_at >= ?');
      args.add(q.from!.millisecondsSinceEpoch);
    }
    if (q.to != null) {
      where.add('created_at < ?');
      args.add(q.to!.millisecondsSinceEpoch);
    }
    if (q.favoritesOnly) where.add('is_favorite = 1');

    final rows = await _db.query(
      table,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(ScanRecord.fromMap).toList();
  }

  Future<ScanRecord?> findById(int id) async {
    final rows = await _db.query(table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : ScanRecord.fromMap(rows.first);
  }

  Future<int> count() async =>
      Sqflite.firstIntValue(
        await _db.rawQuery('SELECT COUNT(*) FROM $table'),
      ) ??
      0;

  Future<void> setFavorite(int id, bool value) => _db.update(
    table,
    {'is_favorite': value ? 1 : 0},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<int> delete(int id) =>
      _db.delete(table, where: 'id = ?', whereArgs: [id]);

  /// Xoá nhiều bản ghi trong 1 câu lệnh.
  Future<int> deleteMany(Iterable<int> ids) {
    final list = ids.toList();
    if (list.isEmpty) return Future.value(0);
    final marks = List.filled(list.length, '?').join(',');
    return _db.delete(table, where: 'id IN ($marks)', whereArgs: list);
  }

  Future<int> clear() => _db.delete(table);
}

/// Chuyển lịch sử bản 1.0 (SharedPreferences, khoá `scan_history_v1`)
/// sang SQLite.
///
/// Đảm bảo:
/// 1. Idempotent: chạy nhiều lần không tạo bản trùng (INSERT OR IGNORE +
///    chỉ mục UNIQUE trên raw_value, source, created_at).
/// 2. Không mất dữ liệu: chỉ xoá dữ liệu nguồn SAU KHI kiểm tra mọi bản ghi
///    cũ đều đã có trong database.
class LegacyHistoryMigrator {
  LegacyHistoryMigrator(this._database);

  final AppDatabase _database;

  static const legacyKey = 'scan_history_v1';
  static const doneKey = 'history_migrated_to_sqlite';

  /// Trả về số bản ghi đã chuyển (0 nếu không có gì để chuyển).
  Future<int> migrate(SharedPreferences prefs) async {
    if (prefs.getBool(doneKey) ?? false) return 0;
    final raw = prefs.getStringList(legacyKey);
    if (raw == null || raw.isEmpty) {
      await prefs.setBool(doneKey, true);
      return 0;
    }

    // Đọc từng dòng; dòng hỏng bị bỏ qua thay vì làm hỏng cả quá trình.
    final records = <ScanRecord>[];
    for (final line in raw) {
      try {
        final r = ScanRecord.fromJson(jsonDecode(line) as Map<String, dynamic>);
        records.add(
          ScanRecord(
            value: r.value,
            format: r.format,
            source: ScanSource.normalize(r.source),
            time: r.time,
            type: r.type,
          ),
        );
      } catch (_) {
        // dòng dữ liệu hỏng
      }
    }

    final db = _database.db;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final r in records) {
        batch.insert(
          ScanRepository.table,
          r.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
    });

    // Kiểm chứng: mọi bản ghi cũ phải tồn tại trong database.
    for (final r in records) {
      final found = await db.query(
        ScanRepository.table,
        columns: ['id'],
        where: 'raw_value = ? AND source = ? AND created_at = ?',
        whereArgs: [r.value, r.source, r.time.millisecondsSinceEpoch],
        limit: 1,
      );
      if (found.isEmpty) return 0; // giữ nguyên dữ liệu cũ, lần sau thử lại
    }
    await prefs.setBool(doneKey, true);
    await prefs.remove(legacyKey);
    return records.length;
  }
}
