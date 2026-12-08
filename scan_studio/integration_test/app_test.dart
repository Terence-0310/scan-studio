import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/main.dart';
import 'package:scan_studio/models/scan_document.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/repositories/document_repository.dart';
import 'package:scan_studio/screens/home/home_shell.dart';
import 'package:scan_studio/services/app_services.dart';

/// Kiểm thử tích hợp chạy TRÊN THIẾT BỊ/EMULATOR THẬT:
///   flutter test integration_test/app_test.dart -d emulator-5554
///
/// Dùng database + thư mục riêng (`integration_test.db`, `it_documents/`)
/// nên KHÔNG đụng vào dữ liệu thật của người dùng.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  late String dbPath;

  /// Chép ảnh mẫu từ assets ra file (ML Kit cần đường dẫn file).
  Future<String> sampleFile(String asset) async {
    final data = await rootBundle.load(asset);
    final f = File(p.join(tmp.path, p.basename(asset)));
    await f.writeAsBytes(data.buffer.asUint8List());
    return f.path;
  }

  setUpAll(() async {
    tmp = await Directory(p.join((await getTemporaryDirectory()).path, 'it'))
        .create(recursive: true);
    dbPath = p.join(await getDatabasesPath(), 'integration_test.db');
    await deleteDatabase(dbPath);
  });

  Future<AppServices> openServices() async => AppServices.init(
    dbPath: dbPath,
    documentsRoot: Directory(
      p.join((await getApplicationDocumentsDirectory()).path, 'it_documents'),
    ),
  );

  tearDownAll(() async {
    await AppServices.instance.database.close();
    await deleteDatabase(dbPath);
    await tmp.delete(recursive: true);
  });

  testWidgets('SQLite thật: dữ liệu còn sau khi đóng và mở lại DB', (_) async {
    final s = await openServices();
    await s.history.clear();
    await s.history.add(
      ScanRecord(
        value: 'https://hutech.edu.vn',
        format: 'QR_CODE',
        source: ScanSource.mobile,
      ),
    );
    final reopened = await openServices(); // đóng DB cũ, mở lại từ file
    expect(
      reopened.history.records.value.single.value,
      'https://hutech.edu.vn',
    );
  });

  testWidgets('ML Kit thật: ảnh nhiều mã → nhiều kết quả, ảnh không mã → 0', (
    _,
  ) async {
    final scanner = BarcodeScanner(formats: [BarcodeFormat.all]);
    addTearDown(scanner.close);

    final multi = await scanner.processImage(
      InputImage.fromFilePath(
        await sampleFile('assets/samples/multi_codes.png'),
      ),
    );
    expect(multi.length, greaterThanOrEqualTo(2));

    final wifi = await scanner.processImage(
      InputImage.fromFilePath(await sampleFile('assets/samples/qr_wifi.png')),
    );
    expect(wifi.single.type, BarcodeType.wifi);

    final none = await scanner.processImage(
      InputImage.fromFilePath(await sampleFile('assets/samples/no_code.png')),
    );
    expect(none, isEmpty);
  });

  testWidgets('Tài liệu: lưu ảnh mẫu thành PDF và đọc lại từ DB', (_) async {
    final s = await openServices();
    final page = await sampleFile('assets/samples/document_sample.jpg');
    final doc = await s.documents.create(
      title: 'Kiểm thử tích hợp',
      engine: DocEngine.builtIn,
      drafts: [PageDraft(page, 'enhance')],
    );
    expect(File(doc.filePath).existsSync(), isTrue);
    expect(s.documents.documents.value.map((d) => d.id), contains(doc.id));
    await s.documents.delete(doc.id!);
    expect(File(doc.filePath).existsSync(), isFalse);
  });

  testWidgets('Giao diện: 4 tab hoạt động với dữ liệu thật', (tester) async {
    final s = await openServices();
    await s.history.add(
      ScanRecord(
        value: 'Xin chào HUTECH',
        format: 'QR_CODE',
        source: ScanSource.mlkit,
      ),
    );
    await tester.pumpWidget(const ScanStudioApp(home: HomeShell()));
    await tester.pumpAndSettle();
    expect(find.text('Chủ đề 10 · 5 công cụ chính'), findsOneWidget);

    await tester.tap(find.text('Lịch sử').last);
    await tester.pumpAndSettle();
    expect(find.text('Xin chào HUTECH'), findsOneWidget);

    await tester.tap(find.text('Tài liệu').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cài đặt').last);
    await tester.pumpAndSettle();
    expect(find.text('GIAO DIỆN'), findsOneWidget);
  });
}
