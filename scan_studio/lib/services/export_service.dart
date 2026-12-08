import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:scan_studio/models/scan_record.dart';

enum ExportFormat { csv, json }

/// Xuất lịch sử ra file CSV (mở bằng Excel) hoặc JSON.
class ExportService {
  ExportService._();

  static const _columns = [
    'id',
    'thoi_gian',
    'cong_cu',
    'dinh_dang',
    'loai_noi_dung',
    'yeu_thich',
    'noi_dung',
  ];

  /// Escape 1 ô CSV theo RFC 4180: bọc trong dấu " nếu có dấu phẩy,
  /// xuống dòng hoặc dấu "; dấu " bên trong được nhân đôi.
  ///
  /// Nội dung mã QR do người khác tạo: ô bắt đầu bằng = + - @ sẽ bị Excel
  /// chạy như công thức (CSV injection) → thêm dấu ' phía trước.
  static String _cell(Object? v) {
    var s = '${v ?? ''}';
    if (s.startsWith(RegExp(r'[=+\-@\t\r]'))) s = "'$s";
    if (s.contains(RegExp(r'[",\r\n]'))) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  static String toCsv(List<ScanRecord> records) {
    final b = StringBuffer()..writeln(_columns.join(','));
    for (final r in records) {
      b.writeln(
        [
          r.id,
          r.time.toIso8601String(),
          r.source,
          r.format,
          r.type.name,
          r.isFavorite ? 1 : 0,
          r.value,
        ].map(_cell).join(','),
      );
    }
    return b.toString();
  }

  static String toJson(List<ScanRecord> records) =>
      const JsonEncoder.withIndent('  ').convert({
        'app': 'Scan Studio',
        'exported_at': DateTime.now().toIso8601String(),
        'count': records.length,
        'records': [
          for (final r in records) {'id': r.id, ...r.toJson()},
        ],
      });

  /// Ghi file vào thư mục tạm rồi mở bảng chia sẻ của hệ thống.
  /// Dữ liệu chỉ rời máy khi người dùng tự chọn nơi chia sẻ.
  static Future<File> exportAndShare(
    List<ScanRecord> records,
    ExportFormat format,
  ) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ext = format == ExportFormat.csv ? 'csv' : 'json';
    final file = File(p.join(dir.path, 'scan_studio_history_$stamp.$ext'));
    // CSV có BOM UTF-8 để Excel hiển thị đúng tiếng Việt.
    final content = format == ExportFormat.csv
        ? '﻿${toCsv(records)}'
        : toJson(records);
    await file.writeAsString(content, encoding: utf8);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: format == ExportFormat.csv
                ? 'text/csv'
                : 'application/json',
          ),
        ],
        subject: 'Lịch sử quét Scan Studio',
      ),
    );
    return file;
  }
}
