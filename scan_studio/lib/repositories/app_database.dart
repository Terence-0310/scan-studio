import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Quản lý kết nối SQLite của ứng dụng.
///
/// - Một file database duy nhất: `scan_studio.db`.
/// - Có số phiên bản [version] và danh sách migration [_migrations]:
///   khi nâng cấp app, chỉ cần thêm phần tử mới vào danh sách,
///   sqflite tự chạy các bước còn thiếu trong `onUpgrade`.
/// - Bật khoá ngoại (foreign key) để xoá tài liệu thì các trang
///   trong `document_pages` tự bị xoá theo (ON DELETE CASCADE).
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const fileName = 'scan_studio.db';

  /// Phiên bản schema hiện tại = số bước migration.
  static int get version => _migrations.length;

  /// Mỗi phần tử là các câu SQL để nâng từ phiên bản i lên i + 1.
  static const List<List<String>> _migrations = [
    // v1: tạo 3 bảng chính
    [
      '''
      CREATE TABLE scan_records (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        raw_value     TEXT    NOT NULL,
        format        TEXT    NOT NULL,
        content_type  TEXT    NOT NULL,
        source        TEXT    NOT NULL,
        created_at    INTEGER NOT NULL,
        is_favorite   INTEGER NOT NULL DEFAULT 0
      )''',
      // Chỉ mục để sắp xếp theo thời gian và lọc theo công cụ nhanh hơn.
      'CREATE INDEX idx_scan_created ON scan_records(created_at DESC)',
      'CREATE INDEX idx_scan_source ON scan_records(source)',
      // Chống trùng tuyệt đối khi chuyển dữ liệu cũ (migration idempotent):
      // cùng nội dung + nguồn + thời điểm chỉ tồn tại 1 dòng.
      'CREATE UNIQUE INDEX uq_scan_identity '
          'ON scan_records(raw_value, source, created_at)',
      '''
      CREATE TABLE documents (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        title       TEXT    NOT NULL,
        file_path   TEXT    NOT NULL,
        page_count  INTEGER NOT NULL,
        file_size   INTEGER NOT NULL,
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL,
        engine      TEXT    NOT NULL
      )''',
      'CREATE INDEX idx_doc_updated ON documents(updated_at DESC)',
      '''
      CREATE TABLE document_pages (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        document_id  INTEGER NOT NULL
                     REFERENCES documents(id) ON DELETE CASCADE,
        image_path   TEXT    NOT NULL,
        page_order   INTEGER NOT NULL,
        filter_type  TEXT    NOT NULL DEFAULT 'original'
      )''',
      'CREATE INDEX idx_page_doc ON document_pages(document_id, page_order)',
    ],
  ];

  /// Mở database. [factory] và [path] cho phép test truyền database
  /// trong bộ nhớ (sqflite_common_ffi) thay vì file thật trên điện thoại.
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), fileName);
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, v) => _upgrade(db, 0, v),
        onUpgrade: _upgrade,
      ),
    );
    return AppDatabase._(db);
  }

  /// Chạy lần lượt các migration từ [from] đến [to] trong 1 transaction:
  /// nếu một câu lệnh lỗi, toàn bộ bước nâng cấp được hoàn tác.
  static Future<void> _upgrade(Database db, int from, int to) async {
    await db.transaction((txn) async {
      for (var v = from; v < to; v++) {
        for (final sql in _migrations[v]) {
          await txn.execute(sql);
        }
      }
    });
  }

  Future<void> close() => db.close();
}
