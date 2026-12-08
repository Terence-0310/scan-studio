import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:scan_studio/core/errors/app_exception.dart';
import 'package:scan_studio/models/scan_document.dart';
import 'package:scan_studio/repositories/app_database.dart';
import 'package:scan_studio/repositories/document_repository.dart';

import 'helpers/test_env.dart';

void main() {
  late AppDatabase db;
  late Directory root;
  late Directory src;
  late DocumentRepository repo;

  setUp(() async {
    db = await openTestDb();
    root = await tempDir('docs_root');
    src = await tempDir('docs_src');
    repo = DocumentRepository(db, root);
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
    await src.delete(recursive: true);
  });

  Future<ScanDocument> create3() async => repo.create(
    title: '  Hợp   đồng  ',
    engine: DocEngine.builtIn,
    drafts: [
      PageDraft(await writeTestJpg(src, 'a.jpg'), 'enhance'),
      PageDraft(await writeTestJpg(src, 'b.jpg', w: 500, h: 300)),
      PageDraft(await writeTestJpg(src, 'c.jpg')),
    ],
  );

  bool isPdf(String path) =>
      String.fromCharCodes(File(path).readAsBytesSync().take(4)) == '%PDF';

  test('tạo tài liệu: chép ảnh vào thư mục app, dựng PDF, ghi DB', () async {
    final d = await create3();
    expect(d.title, 'Hợp đồng'); // tên được chuẩn hoá khoảng trắng
    expect(d.pageCount, 3);
    expect(d.pages.map((e) => e.pageOrder), [0, 1, 2]);
    expect(d.pages.first.filterType, 'enhance');
    expect(isPdf(d.filePath), isTrue);
    expect(d.fileSize, File(d.filePath).lengthSync());
    for (final p in d.pages) {
      expect(p.imagePath.startsWith(root.path), isTrue);
      expect(File(p.imagePath).existsSync(), isTrue);
    }
  });

  test('DB lưu đường dẫn TƯƠNG ĐỐI; danh sách có ảnh bìa trang đầu', () async {
    final d = await create3();
    final raw = await db.db.query('documents');
    expect(File(raw.first['file_path'] as String).isAbsolute, isFalse);
    final list = await repo.getAll();
    expect(list.single.coverPath, d.pages.first.imagePath);
  });

  test('đổi tên tài liệu', () async {
    final d = await create3();
    await repo.rename(d.id!, 'Bài tập');
    expect((await repo.getById(d.id!))!.title, 'Bài tập');
  });

  test('sắp xếp lại trang → thứ tự mới, PDF dựng lại', () async {
    final d = await create3();
    final ids = d.pages.map((e) => e.id!).toList();
    final r = await repo.reorderPages(d.id!, ids.reversed.toList());
    expect(r.pages.map((e) => e.id), ids.reversed);
    expect(isPdf(r.filePath), isTrue);
  });

  test(
    'xoá 1 trang: xoá file ảnh, đánh số lại; xoá trang cuối → xoá tài liệu',
    () async {
      final d = await create3();
      final first = d.pages.first;
      final r = await repo.deletePage(d.id!, first.id!);
      expect(r!.pageCount, 2);
      expect(r.pages.map((e) => e.pageOrder), [0, 1]);
      expect(File(first.imagePath).existsSync(), isFalse);

      var cur = r;
      while (cur.pages.length > 1) {
        cur = (await repo.deletePage(cur.id!, cur.pages.first.id!))!;
      }
      expect(await repo.deletePage(cur.id!, cur.pages.first.id!), isNull);
      expect(await repo.getAll(), isEmpty);
    },
  );

  test('xoá tài liệu: xoá dòng DB và cả thư mục file', () async {
    final d = await create3();
    final dir = Directory(File(d.filePath).parent.path);
    await repo.delete(d.id!);
    expect(await repo.getById(d.id!), isNull);
    expect(dir.existsSync(), isFalse);
    expect(await db.db.query('document_pages'), isEmpty);
  });

  test('PDF bị mất → phát hiện và dựng lại được từ ảnh trang', () async {
    final d = await create3();
    await File(d.filePath).delete();
    expect(File(d.filePath).existsSync(), isFalse);
    final r = await repo.rebuildPdf(d.id!);
    expect(isPdf(r.filePath), isTrue);
  });

  test(
    'ảnh nguồn không tồn tại → AppException, không để lại thư mục rác',
    () async {
      await expectLater(
        repo.create(
          title: 'x',
          engine: DocEngine.builtIn,
          drafts: [PageDraft('${src.path}/khong_co.jpg')],
        ),
        throwsA(isA<AppException>()),
      );
      expect(root.listSync(), isEmpty);
      expect(await repo.getAll(), isEmpty);
    },
  );

  test('không có trang nào → báo lỗi thân thiện', () async {
    await expectLater(
      repo.create(title: 'x', engine: DocEngine.builtIn, drafts: []),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          contains('ít nhất 1 trang'),
        ),
      ),
    );
  });
}
