import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/repositories/app_database.dart';
import 'package:scan_studio/services/app_services.dart';

/// Database SQLite trong bộ nhớ (chạy trên máy tính, không cần điện thoại).
/// Dùng phiên bản "NoIsolate" để chạy được trong môi trường test widget.
DatabaseFactory get testDbFactory {
  sqfliteFfiInit();
  return databaseFactoryFfiNoIsolate;
}

Future<AppDatabase> openTestDb() =>
    AppDatabase.open(factory: testDbFactory, path: inMemoryDatabasePath);

/// Thư mục tạm cho file tài liệu trong test.
Future<Directory> tempDir([String prefix = 'scan_studio_test']) =>
    Directory.systemTemp.createTemp(prefix);

/// Khởi tạo toàn bộ AppServices với DB trong bộ nhớ + thư mục tạm.
Future<AppServices> initTestServices({
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  return AppServices.init(
    factory: testDbFactory,
    dbPath: inMemoryDatabasePath,
    documentsRoot: await tempDir(),
  );
}

/// Tạo ảnh JPEG đơn sắc để làm trang tài liệu giả trong test.
Future<String> writeTestJpg(
  Directory dir,
  String name, {
  int w = 300,
  int h = 400,
  img.Color? color,
}) async {
  final image = img.Image(width: w, height: h);
  img.fill(image, color: color ?? img.ColorRgb8(240, 240, 240));
  final f = File('${dir.path}/$name');
  await f.writeAsBytes(img.encodeJpg(image));
  return f.path;
}

/// Nạp font Be Vietnam Pro thật để đo layout chính xác
/// (mặc định flutter_test dùng font Ahem — mỗi ký tự là 1 ô vuông).
Future<void> loadAppFonts() async {
  final loader = FontLoader(AppTheme.font);
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/BeVietnamPro-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Dữ liệu đúng định dạng bản 1.0 (SharedPreferences, khoá scan_history_v1).
List<String> legacyData() => [
  jsonEncode({
    'value': 'https://hutech.edu.vn',
    'format': 'QR_CODE',
    'source': 'Mobile Scanner',
    'time': '2026-12-01T10:00:00.000',
    'type': 'url',
  }),
  jsonEncode({
    'value': 'WIFI:T:WPA;S:Lab;P:123;;',
    'format': 'QR_CODE',
    'source': 'ML Kit', // tên cũ → phải đổi thành "ML Kit Barcode"
    'time': '2026-12-02T10:00:00.000',
    'type': 'wifi',
  }),
];
