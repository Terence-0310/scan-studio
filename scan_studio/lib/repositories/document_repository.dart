import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:scan_studio/core/errors/app_exception.dart';
import 'package:scan_studio/models/scan_document.dart';
import 'package:scan_studio/repositories/app_database.dart';
import 'package:scan_studio/services/doc_processing.dart';

/// Một trang chuẩn bị lưu: đường dẫn ảnh tạm + bộ lọc đã dùng.
class PageDraft {
  const PageDraft(this.imagePath, [this.filterType = 'original']);
  final String imagePath;
  final String filterType;
}

/// Quản lý tài liệu đã quét: file trên bộ nhớ + dữ liệu trong SQLite.
///
/// Cấu trúc thư mục (bên trong [rootDir]):
/// ```
/// documents/
///   doc_1733650000000/
///     page_001.jpg
///     page_002.jpg
///     document.pdf
/// ```
/// Database lưu ĐƯỜNG DẪN TƯƠNG ĐỐI so với [rootDir] — nếu hệ điều hành đổi
/// đường dẫn thư mục ứng dụng (vd. sau khi cập nhật) dữ liệu vẫn dùng được.
class DocumentRepository {
  DocumentRepository(this._database, this.rootDir);

  final AppDatabase _database;
  final Directory rootDir;
  Database get _db => _database.db;

  static const docs = 'documents';
  static const pages = 'document_pages';

  String _abs(String rel) => p.join(rootDir.path, rel);
  String _rel(String abs) => p.relative(abs, from: rootDir.path);

  ScanDocument _resolve(
    Map<String, Object?> m, [
    List<DocumentPage> pg = const [],
  ]) {
    final d = ScanDocument.fromMap(m, pages: pg);
    final cover = m['cover'] as String?;
    return d.copyWith(
      filePath: _abs(d.filePath),
      coverPath: cover == null ? null : _abs(cover),
    );
  }

  DocumentPage _resolvePage(Map<String, Object?> m) {
    final pg = DocumentPage.fromMap(m);
    return DocumentPage(
      id: pg.id,
      documentId: pg.documentId,
      imagePath: _abs(pg.imagePath),
      pageOrder: pg.pageOrder,
      filterType: pg.filterType,
    );
  }

  /// Tạo tài liệu mới: chép ảnh vào thư mục riêng, dựng PDF A4,
  /// ghi database trong 1 transaction. Nếu bước nào lỗi thì dọn thư mục
  /// vừa tạo để không để lại file rác.
  Future<ScanDocument> create({
    required String title,
    required DocEngine engine,
    required List<PageDraft> drafts,
  }) async {
    if (drafts.isEmpty) {
      throw const AppException('Tài liệu cần ít nhất 1 trang');
    }
    final now = DateTime.now();
    final dir = Directory(
      p.join(rootDir.path, 'doc_${now.microsecondsSinceEpoch}'),
    );
    try {
      await dir.create(recursive: true);
      final pagePaths = <String>[];
      for (var i = 0; i < drafts.length; i++) {
        final src = File(drafts[i].imagePath);
        if (!await src.exists()) {
          throw AppException('Không tìm thấy ảnh trang ${i + 1}');
        }
        final dest = p.join(dir.path, _pageName(i));
        await src.copy(dest);
        pagePaths.add(dest);
      }
      final pdfPath = p.join(dir.path, 'document.pdf');
      await DocProcessing.buildPdf(pagePaths, pdfPath, title: title);
      final size = await File(pdfPath).length();

      final doc = ScanDocument(
        title: _cleanTitle(title),
        filePath: _rel(pdfPath),
        pageCount: drafts.length,
        fileSize: size,
        createdAt: now,
        updatedAt: now,
        engine: engine,
      );
      final id = await _db.transaction((txn) async {
        final id = await txn.insert(docs, doc.toMap());
        for (var i = 0; i < pagePaths.length; i++) {
          await txn.insert(
            pages,
            DocumentPage(
              documentId: id,
              imagePath: _rel(pagePaths[i]),
              pageOrder: i,
              filterType: drafts[i].filterType,
            ).toMap(),
          );
        }
        return id;
      });
      return (await getById(id))!;
    } catch (e) {
      if (await dir.exists()) await dir.delete(recursive: true);
      if (e is AppException) rethrow;
      throw AppException('Không lưu được tài liệu: ${describeError(e)}', e);
    }
  }

  static String _pageName(int i) =>
      'page_${(i + 1).toString().padLeft(3, '0')}_'
      '${DateTime.now().microsecondsSinceEpoch}.jpg';

  static String _cleanTitle(String t) {
    final s = t.trim().replaceAll(RegExp(r'\s+'), ' ');
    return s.isEmpty ? 'Tài liệu không tên' : s;
  }

  /// Danh sách tài liệu (không kèm trang), mới cập nhật trước.
  ///
  /// Câu truy vấn con lấy ảnh trang đầu tiên làm ảnh bìa.
  Future<List<ScanDocument>> getAll() async {
    final rows = await _db.rawQuery('''
      SELECT d.*,
        (SELECT image_path FROM $pages pg
         WHERE pg.document_id = d.id
         ORDER BY pg.page_order LIMIT 1) AS cover
      FROM $docs d
      ORDER BY d.updated_at DESC, d.id DESC
    ''');
    return rows.map((m) => _resolve(m)).toList();
  }

  /// Chi tiết 1 tài liệu kèm danh sách trang theo thứ tự.
  Future<ScanDocument?> getById(int id) async {
    final rows = await _db.query(docs, where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final pageRows = await _db.query(
      pages,
      where: 'document_id = ?',
      whereArgs: [id],
      orderBy: 'page_order ASC',
    );
    return _resolve(rows.first, pageRows.map(_resolvePage).toList());
  }

  Future<void> rename(int id, String title) => _db.update(
    docs,
    {
      'title': _cleanTitle(title),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    },
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Xoá tài liệu: xoá dòng trong database trước (các trang tự xoá theo nhờ
  /// ON DELETE CASCADE), sau đó xoá thư mục file.
  Future<void> delete(int id) async {
    final doc = await getById(id);
    await _db.delete(docs, where: 'id = ?', whereArgs: [id]);
    if (doc != null) {
      final dir = Directory(p.dirname(doc.filePath));
      if (await dir.exists() && p.isWithin(rootDir.path, dir.path)) {
        await dir.delete(recursive: true);
      }
    }
  }

  /// Sắp xếp lại trang theo danh sách id mới rồi dựng lại PDF.
  Future<ScanDocument> reorderPages(int id, List<int> pageIds) async {
    await _db.transaction((txn) async {
      for (var i = 0; i < pageIds.length; i++) {
        await txn.update(
          pages,
          {'page_order': i},
          where: 'id = ? AND document_id = ?',
          whereArgs: [pageIds[i], id],
        );
      }
    });
    return rebuildPdf(id);
  }

  /// Xoá 1 trang. Nếu là trang cuối cùng thì xoá luôn tài liệu (trả về null).
  Future<ScanDocument?> deletePage(int id, int pageId) async {
    final doc = await getById(id);
    if (doc == null) return null;
    if (doc.pages.length <= 1) {
      await delete(id);
      return null;
    }
    final page = doc.pages.firstWhere(
      (e) => e.id == pageId,
      orElse: () => throw const AppException('Trang không tồn tại'),
    );
    await _db.delete(pages, where: 'id = ?', whereArgs: [pageId]);
    final f = File(page.imagePath);
    if (await f.exists()) await f.delete();
    final remain = doc.pages.where((e) => e.id != pageId).map((e) => e.id!);
    return reorderPages(id, remain.toList());
  }

  /// Dựng lại PDF từ ảnh các trang (sau khi sắp xếp/xoá trang, hoặc khi
  /// file PDF bị mất). Ghi ra file tạm rồi mới thay file cũ để không bao giờ
  /// còn lại PDF hỏng nửa chừng.
  Future<ScanDocument> rebuildPdf(int id) async {
    final doc = await getById(id);
    if (doc == null) throw const AppException('Tài liệu không tồn tại');
    final missing = doc.pages.where((e) => !File(e.imagePath).existsSync());
    if (missing.isNotEmpty) {
      throw AppException(
        'Thiếu ảnh của ${missing.length} trang — không thể dựng lại PDF',
      );
    }
    final tmp = '${doc.filePath}.tmp';
    await DocProcessing.buildPdf(
      doc.pages.map((e) => e.imagePath).toList(),
      tmp,
      title: doc.title,
    );
    final out = await File(tmp).rename(doc.filePath);
    final size = await out.length();
    await _db.update(
      docs,
      {
        'page_count': doc.pages.length,
        'file_size': size,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    return (await getById(id))!;
  }

  /// Kiểm tra file PDF còn tồn tại trên bộ nhớ không.
  Future<bool> pdfExists(ScanDocument doc) => File(doc.filePath).exists();
}
