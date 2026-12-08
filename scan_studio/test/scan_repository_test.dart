import 'package:flutter_test/flutter_test.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/repositories/app_database.dart';
import 'package:scan_studio/repositories/scan_repository.dart';

import 'helpers/test_env.dart';

void main() {
  late AppDatabase db;
  late ScanRepository repo;
  final t0 = DateTime(2026, 12, 8, 9);

  ScanRecord rec(String v, {String src = ScanSource.mobile, DateTime? at}) =>
      ScanRecord(value: v, format: 'QR_CODE', source: src, time: at ?? t0);

  setUp(() async {
    db = await openTestDb();
    repo = ScanRepository(db);
  });
  tearDown(() => db.close());

  test('insert trả về bản ghi có id và đọc lại đúng dữ liệu', () async {
    final saved = await repo.insert(rec('https://hutech.edu.vn'));
    expect(saved.id, isNotNull);
    final back = await repo.findById(saved.id!);
    expect(back!.value, 'https://hutech.edu.vn');
    expect(back.type, ContentType.url);
    expect(back.time, t0);
  });

  test(
    'quét trùng (cùng mã + cùng công cụ) trong 60 giây không tạo bản mới',
    () async {
      final a = await repo.insert(rec('abc'));
      final b = await repo.insert(
        rec('abc', at: t0.add(const Duration(seconds: 30))),
      );
      expect(b.id, a.id);
      expect(await repo.count(), 1);
      // thời gian được cập nhật → bản ghi lên đầu danh sách
      expect(
        (await repo.search()).first.time,
        t0.add(const Duration(seconds: 30)),
      );
    },
  );

  test('cùng mã nhưng khác công cụ, hoặc sau 60 giây → bản ghi mới', () async {
    await repo.insert(rec('abc'));
    await repo.insert(rec('abc', src: ScanSource.mlkit));
    await repo.insert(rec('abc', at: t0.add(const Duration(minutes: 5))));
    expect(await repo.count(), 3);
  });

  test(
    'ghi đồng thời nhiều lần cùng mã chỉ tạo 1 bản ghi (transaction)',
    () async {
      await Future.wait([for (var i = 0; i < 5; i++) repo.insert(rec('same'))]);
      expect(await repo.count(), 1);
    },
  );

  test(
    'search: mới nhất trước, tìm theo từ khoá không phân biệt hoa thường',
    () async {
      await repo.insert(rec('Hello HUTECH', at: t0));
      await repo.insert(rec('other', at: t0.add(const Duration(hours: 1))));
      final all = await repo.search();
      expect(all.map((e) => e.value), ['other', 'Hello HUTECH']);
      final found = await repo.search(const ScanQuery(keyword: 'hutech'));
      expect(found.single.value, 'Hello HUTECH');
    },
  );

  test('từ khoá chứa % và _ được hiểu là ký tự thường', () async {
    await repo.insert(rec('giam 50% hom nay'));
    await repo.insert(
      rec('giam 50 hom nay', at: t0.add(const Duration(hours: 1))),
    );
    await repo.insert(rec('a_b', at: t0.add(const Duration(hours: 2))));
    await repo.insert(rec('axb', at: t0.add(const Duration(hours: 3))));
    expect((await repo.search(const ScanQuery(keyword: '50%'))).length, 1);
    expect(
      (await repo.search(const ScanQuery(keyword: 'a_b'))).single.value,
      'a_b',
    );
  });

  test('lọc theo công cụ, theo khoảng ngày và yêu thích', () async {
    final a = await repo.insert(rec('a', src: ScanSource.mlkit));
    await repo.insert(rec('b', at: DateTime(2026, 11, 1)));
    await repo.setFavorite(a.id!, true);

    expect(
      (await repo.search(const ScanQuery(source: ScanSource.mlkit)))
          .single
          .value,
      'a',
    );
    final recent = await repo.search(ScanQuery(from: DateTime(2026, 12, 1)));
    expect(recent.single.value, 'a');
    final fav = await repo.search(const ScanQuery(favoritesOnly: true));
    expect(fav.single.isFavorite, isTrue);
  });

  test('xoá 1, xoá nhiều, xoá toàn bộ', () async {
    final ids = <int>[];
    for (var i = 0; i < 4; i++) {
      ids.add(
        (await repo.insert(rec('v$i', at: t0.add(Duration(hours: i))))).id!,
      );
    }
    await repo.delete(ids[0]);
    expect(await repo.count(), 3);
    expect(await repo.deleteMany([ids[1], ids[2]]), 2);
    expect(await repo.deleteMany([]), 0);
    expect(await repo.count(), 1);
    await repo.clear();
    expect(await repo.count(), 0);
  });
}
