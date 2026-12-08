import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:scan_studio/controllers/documents_controller.dart';
import 'package:scan_studio/controllers/history_controller.dart';
import 'package:scan_studio/repositories/app_database.dart';
import 'package:scan_studio/repositories/document_repository.dart';
import 'package:scan_studio/repositories/scan_repository.dart';

/// Nơi khởi tạo và giữ các đối tượng dùng chung (database, repository,
/// controller) — một dạng "service locator" đơn giản, không cần thư viện.
///
/// Gọi [init] một lần trong `main()`. Test có thể truyền database trong bộ
/// nhớ và thư mục tạm để không đụng vào dữ liệu thật.
class AppServices {
  AppServices._({
    required this.database,
    required this.scans,
    required this.documentsRepo,
    required this.history,
    required this.documents,
    required this.migratedRecords,
  });

  static AppServices? _instance;

  static AppServices get instance {
    final i = _instance;
    if (i == null) {
      throw StateError('Chưa gọi AppServices.init()');
    }
    return i;
  }

  static bool get isReady => _instance != null;

  final AppDatabase database;
  final ScanRepository scans;
  final DocumentRepository documentsRepo;
  final HistoryController history;
  final DocumentsController documents;

  /// Số bản ghi đã chuyển từ bản 1.0 trong lần khởi động này.
  final int migratedRecords;

  static Future<AppServices> init({
    DatabaseFactory? factory,
    String? dbPath,
    Directory? documentsRoot,
  }) async {
    final old = _instance;
    if (old != null) await old.database.close();

    final database = await AppDatabase.open(factory: factory, path: dbPath);
    final prefs = await SharedPreferences.getInstance();
    final migrated = await LegacyHistoryMigrator(database).migrate(prefs);

    final root =
        documentsRoot ??
        Directory(
          p.join((await getApplicationDocumentsDirectory()).path, 'documents'),
        );
    if (!await root.exists()) await root.create(recursive: true);

    final scans = ScanRepository(database);
    final docsRepo = DocumentRepository(database, root);
    final services = AppServices._(
      database: database,
      scans: scans,
      documentsRepo: docsRepo,
      history: HistoryController(scans),
      documents: DocumentsController(docsRepo),
      migratedRecords: migrated,
    );
    await Future.wait([services.history.load(), services.documents.load()]);
    _instance = services;
    return services;
  }
}
