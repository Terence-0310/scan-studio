import 'package:flutter_test/flutter_test.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/repositories/scan_repository.dart';
import 'package:scan_studio/services/app_services.dart';

import 'helpers/test_env.dart';

void main() {
  late AppServices s;
  setUp(() async => s = await initTestServices());
  tearDown(() => s.database.close());

  ScanRecord rec(String v, [String src = ScanSource.mobile]) =>
      ScanRecord(value: v, format: 'QR_CODE', source: src);

  test('add bỏ qua kết quả rỗng (người dùng huỷ quét)', () async {
    expect(await s.history.add(rec('   ')), isNull);
    expect(s.history.records.value, isEmpty);
  });

  test('add cập nhật danh sách để giao diện tự vẽ lại', () async {
    var notified = 0;
    s.history.records.addListener(() => notified++);
    await s.history.add(rec('a'));
    expect(s.history.records.value.single.value, 'a');
    expect(notified, greaterThan(0));
  });

  test('toggleFavorite đảo trạng thái và lưu vào DB', () async {
    final saved = (await s.history.add(rec('a')))!;
    final fav = await s.history.toggleFavorite(saved);
    expect(fav.isFavorite, isTrue);
    expect((await s.scans.findById(saved.id!))!.isFavorite, isTrue);
    expect((await s.history.toggleFavorite(fav)).isFavorite, isFalse);
  });

  test('remove / removeMany / clear', () async {
    final a = (await s.history.add(rec('a')))!;
    final b = (await s.history.add(rec('b')))!;
    final c = (await s.history.add(rec('c')))!;
    await s.history.remove(a);
    expect(s.history.records.value.length, 2);
    await s.history.removeMany([b.id!, c.id!]);
    expect(s.history.records.value, isEmpty);
    await s.history.add(rec('d'));
    await s.history.clear();
    expect(s.history.records.value, isEmpty);
  });

  test('search lọc theo công cụ', () async {
    await s.history.add(rec('a', ScanSource.mlkit));
    await s.history.add(rec('b'));
    final res = await s.history.search(
      const ScanQuery(source: ScanSource.mlkit),
    );
    expect(res.single.value, 'a');
  });

  test('AppServices.init tự chuyển lịch sử cũ khi mở app lần đầu', () async {
    await s.database.close();
    s = await initTestServices(
      prefs: {LegacyHistoryMigrator.legacyKey: legacyData()},
    );
    expect(s.migratedRecords, 2);
    expect(s.history.records.value.length, 2);
  });
}
