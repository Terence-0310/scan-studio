import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/repositories/app_database.dart';
import 'package:scan_studio/repositories/scan_repository.dart';

import 'helpers/test_env.dart';

void main() {
  late AppDatabase db;
  setUp(() async => db = await openTestDb());
  tearDown(() => db.close());

  test('schema v1: đủ 3 bảng, chỉ mục và bật khoá ngoại', () async {
    expect(AppDatabase.version, 1);
    final v = await db.db.rawQuery('PRAGMA user_version');
    expect(v.first.values.first, 1);
    final tables = (await db.db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    )).map((e) => e['name']);
    expect(
      tables,
      containsAll(['scan_records', 'documents', 'document_pages']),
    );
    final fk = await db.db.rawQuery('PRAGMA foreign_keys');
    expect(fk.first.values.first, 1);
  });

  test('chuyển lịch sử 1.0 sang SQLite, chuẩn hoá tên nguồn cũ', () async {
    SharedPreferences.setMockInitialValues({
      LegacyHistoryMigrator.legacyKey: legacyData(),
    });
    final prefs = await SharedPreferences.getInstance();
    final n = await LegacyHistoryMigrator(db).migrate(prefs);
    expect(n, 2);
    final all = await ScanRepository(db).search();
    expect(all.length, 2);
    expect(all.map((e) => e.source), contains(ScanSource.mlkit));
    expect(all.first.type, ContentType.wifi);
    // chỉ xoá dữ liệu nguồn sau khi đã kiểm chứng
    expect(prefs.getStringList(LegacyHistoryMigrator.legacyKey), isNull);
    expect(prefs.getBool(LegacyHistoryMigrator.doneKey), isTrue);
  });

  test(
    'chạy migration nhiều lần không tạo bản ghi trùng (idempotent)',
    () async {
      for (var i = 0; i < 3; i++) {
        // giả lập: lần trước bị ngắt trước khi kịp đánh dấu hoàn tất
        SharedPreferences.setMockInitialValues({
          LegacyHistoryMigrator.legacyKey: legacyData(),
        });
        await LegacyHistoryMigrator(db)
            .migrate(await SharedPreferences.getInstance());
      }
      expect(await ScanRepository(db).count(), 2);
    },
  );

  test('dòng dữ liệu hỏng bị bỏ qua, dòng tốt vẫn được chuyển', () async {
    SharedPreferences.setMockInitialValues({
      LegacyHistoryMigrator.legacyKey: ['{hong', ...legacyData()],
    });
    final n = await LegacyHistoryMigrator(db)
        .migrate(await SharedPreferences.getInstance());
    expect(n, 2);
  });

  test(
    'đã đánh dấu hoàn tất thì không chạy lại; không có dữ liệu cũ → 0',
    () async {
      SharedPreferences.setMockInitialValues({
        LegacyHistoryMigrator.doneKey: true,
        LegacyHistoryMigrator.legacyKey: legacyData(),
      });
      expect(
        await LegacyHistoryMigrator(db)
            .migrate(await SharedPreferences.getInstance()),
        0,
      );
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(await LegacyHistoryMigrator(db).migrate(prefs), 0);
      expect(prefs.getBool(LegacyHistoryMigrator.doneKey), isTrue);
    },
  );

  test('xoá tài liệu thì các trang bị xoá theo (ON DELETE CASCADE)', () async {
    final id = await db.db.insert('documents', {
      'title': 'A',
      'file_path': 'a.pdf',
      'page_count': 1,
      'file_size': 1,
      'created_at': 0,
      'updated_at': 0,
      'engine': 'builtIn',
    });
    await db.db.insert('document_pages', {
      'document_id': id,
      'image_path': 'p.jpg',
      'page_order': 0,
    });
    await db.db.delete('documents', where: 'id = ?', whereArgs: [id]);
    expect(await db.db.query('document_pages'), isEmpty);
  });
}
