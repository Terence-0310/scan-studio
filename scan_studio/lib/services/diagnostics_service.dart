import 'dart:io';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart'
    as mlkit;
import 'package:mobile_scanner/mobile_scanner.dart' as ms;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

import 'package:scan_studio/core/constants/samples.dart';
import 'package:scan_studio/services/app_services.dart';
import 'package:scan_studio/services/doc_processing.dart';
import 'package:scan_studio/services/platform_service.dart';

enum CheckStatus { pending, running, passed, warning, failed, notChecked }

/// Kết quả một mục kiểm tra.
class CheckResult {
  const CheckResult(this.status, this.detail);
  final CheckStatus status;
  final String detail;
}

/// Một mục trong màn hình "Kiểm tra khả năng demo".
class DiagnosticCheck {
  const DiagnosticCheck(this.title, this.run);
  final String title;
  final Future<CheckResult> Function() run;
}

/// Các bước kiểm tra THẬT trên thiết bị. Nguyên tắc:
/// - Chỉ báo "Đạt" khi đã thực sự chạy và thành công.
/// - Mục không thể tự kiểm tra (cần mở camera của package) → "Chưa kiểm tra".
/// - Chạy tuần tự, không bao giờ mở 2 engine camera cùng lúc.
class DiagnosticsService {
  DiagnosticsService._();

  static List<DiagnosticCheck> checks() => [
    DiagnosticCheck('Camera của thiết bị', _cameras),
    DiagnosticCheck('Quyền Camera', () => _permission(Permission.camera)),
    DiagnosticCheck('Quyền Micro (quay video có tiếng)', () {
      return _permission(Permission.microphone, optional: true);
    }),
    DiagnosticCheck('Google Play Services / Play Store', _playServices),
    DiagnosticCheck('Database SQLite', _database),
    DiagnosticCheck('Ảnh mẫu offline', _samples),
    DiagnosticCheck('Engine ML Kit Barcode (ảnh mẫu)', _mlkitBarcode),
    DiagnosticCheck('Engine Mobile Scanner (ảnh mẫu)', _mobileScanner),
    DiagnosticCheck('Engine PDF', _pdf),
    DiagnosticCheck('Simple Barcode Scanner', _simpleScanner),
    DiagnosticCheck('ML Kit Document Scanner', _docScanner),
  ];

  static Future<CheckResult> _cameras() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        return const CheckResult(
          CheckStatus.failed,
          'Không tìm thấy camera nào',
        );
      }
      final back = cams
          .where((c) => c.lensDirection == CameraLensDirection.back)
          .length;
      final front = cams
          .where((c) => c.lensDirection == CameraLensDirection.front)
          .length;
      return CheckResult(
        CheckStatus.passed,
        '${cams.length} camera (sau: $back, trước: $front)',
      );
    } on CameraException catch (e) {
      return CheckResult(CheckStatus.failed, e.description ?? e.code);
    }
  }

  static Future<CheckResult> _permission(
    Permission p, {
    bool optional = false,
  }) async {
    final s = await p.status;
    if (s.isGranted || s.isLimited) {
      return const CheckResult(CheckStatus.passed, 'Đã cấp');
    }
    final msg = s.isPermanentlyDenied
        ? 'Đã bị từ chối vĩnh viễn — vào Cài đặt hệ thống để cấp'
        : 'Chưa cấp — app sẽ hỏi khi cần';
    return CheckResult(
      optional || !s.isPermanentlyDenied
          ? CheckStatus.warning
          : CheckStatus.failed,
      msg,
    );
  }

  static Future<CheckResult> _playServices() async {
    final s = await PlatformService.playServices(refresh: true);
    if (!s.checked) return CheckResult(CheckStatus.notChecked, s.detail);
    if (s.canDownloadModules) {
      return const CheckResult(
        CheckStatus.passed,
        'Play Services sẵn sàng, có Play Store',
      );
    }
    return CheckResult(
      CheckStatus.warning,
      'Play Services: ${s.servicesAvailable ? 'có' : 'không sẵn sàng'} · '
      'Play Store: ${s.hasPlayStore ? 'có' : 'không có'} → Đề tài 2 và engine '
      'Google của Đề tài 5 có thể không hoạt động',
    );
  }

  static Future<CheckResult> _database() async {
    final db = AppServices.instance.database.db;
    final integrity = await db.rawQuery('PRAGMA integrity_check');
    final ok = integrity.first.values.first == 'ok';
    final scans =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM scan_records'),
        ) ??
        0;
    final docs =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM documents'),
        ) ??
        0;
    final version = await db.getVersion();
    return CheckResult(
      ok ? CheckStatus.passed : CheckStatus.failed,
      '${ok ? 'Toàn vẹn' : 'LỖI toàn vẹn'} · schema v$version · '
      '$scans bản ghi · $docs tài liệu',
    );
  }

  static Future<CheckResult> _samples() async {
    var ok = 0;
    final bad = <String>[];
    for (final s in Samples.all) {
      try {
        final data = await rootBundle.load(s.asset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        (await codec.getNextFrame()).image.dispose();
        codec.dispose();
        ok++;
      } catch (_) {
        bad.add(s.label);
      }
    }
    return bad.isEmpty
        ? CheckResult(
            CheckStatus.passed,
            'Đọc được $ok/${Samples.all.length} ảnh',
          )
        : CheckResult(CheckStatus.failed, 'Lỗi: ${bad.join(', ')}');
  }

  /// Ghi 1 ảnh mẫu ra file tạm để đưa cho engine.
  static Future<String> _sampleFile(String asset) async {
    final data = await rootBundle.load(asset);
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/diag_${asset.split('/').last}');
    await f.writeAsBytes(data.buffer.asUint8List());
    return f.path;
  }

  static Future<CheckResult> _mlkitBarcode() async {
    final scanner = mlkit.BarcodeScanner(formats: [mlkit.BarcodeFormat.all]);
    try {
      final path = await _sampleFile('assets/samples/multi_codes.png');
      final sw = Stopwatch()..start();
      final codes = await scanner.processImage(
        mlkit.InputImage.fromFilePath(path),
      );
      sw.stop();
      return codes.isEmpty
          ? const CheckResult(
              CheckStatus.failed,
              'Engine chạy nhưng không nhận ra mã nào trong ảnh mẫu',
            )
          : CheckResult(
              CheckStatus.passed,
              'Nhận ra ${codes.length} mã trong ${sw.elapsedMilliseconds} ms',
            );
    } catch (e) {
      return CheckResult(CheckStatus.failed, '$e');
    } finally {
      await scanner.close();
    }
  }

  /// analyzeImage() không bật camera nên kiểm tra an toàn.
  static Future<CheckResult> _mobileScanner() async {
    final controller = ms.MobileScannerController(autoStart: false);
    try {
      final path = await _sampleFile('assets/samples/qr_url.png');
      final capture = await controller.analyzeImage(path);
      final n = capture?.barcodes.length ?? 0;
      return n > 0
          ? CheckResult(CheckStatus.passed, 'analyzeImage nhận ra $n mã')
          : const CheckResult(
              CheckStatus.failed,
              'analyzeImage không nhận ra mã trong ảnh mẫu',
            );
    } catch (e) {
      return CheckResult(CheckStatus.failed, '$e');
    } finally {
      await controller.dispose();
    }
  }

  static Future<CheckResult> _pdf() async {
    final dir = await getTemporaryDirectory();
    final out = File(
      '${dir.path}/diag_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    try {
      final page = await _sampleFile(Samples.document.asset);
      await DocProcessing.buildPdf([page], out.path, title: 'Kiểm tra');
      final bytes = await out.readAsBytes();
      final header = String.fromCharCodes(bytes.take(4));
      return header == '%PDF'
          ? CheckResult(
              CheckStatus.passed,
              'Tạo PDF A4 1 trang (${(bytes.length / 1024).round()} KB)',
            )
          : const CheckResult(CheckStatus.failed, 'File tạo ra không phải PDF');
    } catch (e) {
      return CheckResult(CheckStatus.failed, '$e');
    } finally {
      if (await out.exists()) await out.delete();
    }
  }

  static Future<CheckResult> _simpleScanner() async {
    final s = await PlatformService.playServices();
    return CheckResult(
      CheckStatus.notChecked,
      'Cần mở màn hình quét của package để thử. '
      '${s.checked && !s.canDownloadModules ? 'Thiết bị thiếu Play Store → nhiều khả năng không nhận diện được.' : 'Hãy quét thử 1 mã mẫu.'}',
    );
  }

  static Future<CheckResult> _docScanner() async {
    final s = await PlatformService.playServices();
    return CheckResult(
      CheckStatus.notChecked,
      'Cần mở giao diện quét của Google để thử. '
      '${s.checked && !s.canDownloadModules ? 'Thiết bị thiếu Play Store → dùng engine tích hợp.' : ''}',
    );
  }
}
