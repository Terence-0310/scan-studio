import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart' show BarcodeFormat;

import 'package:scan_studio/core/constants/app_info.dart';
import 'package:scan_studio/core/utils/formatters.dart';
import 'package:scan_studio/models/scan_record.dart';
import 'package:scan_studio/screens/mobile_scanner/mobile_scanner_screen.dart';
import 'package:scan_studio/screens/result/result_screen.dart';
import 'package:scan_studio/services/doc_processing.dart';
import 'package:scan_studio/services/export_service.dart';

ScanRecord r(String v, {String format = 'QR_CODE'}) =>
    ScanRecord(value: v, format: format, source: ScanSource.mobile);

void main() {
  group('ScanRecord', () {
    test('JSON round-trip (định dạng bản 1.0) giữ nguyên dữ liệu', () {
      final a = ScanRecord(
        value: 'https://a.b',
        format: 'QR_CODE',
        source: 'Test',
      );
      final back = ScanRecord.fromJson(a.toJson());
      expect(back.value, a.value);
      expect(back.type, ContentType.url);
      expect(back.time, a.time);
    });

    test('toMap/fromMap (cột DB) round-trip, kể cả yêu thích', () {
      final a = ScanRecord(
        id: 7,
        value: 'WIFI:S:x;;',
        format: 'QR_CODE',
        source: ScanSource.mlkit,
        time: DateTime(2026, 12, 8, 10, 30),
        isFavorite: true,
      );
      final map = a.toMap();
      expect(map['created_at'], a.time.millisecondsSinceEpoch);
      expect(ScanRecord.fromMap(map), a);
    });

    test('bản ghi tài liệu nhận diện qua format DOCUMENT', () {
      expect(
        r('Hợp đồng', format: ScanRecord.documentFormat).isDocument,
        isTrue,
      );
      expect(r('abc').isDocument, isFalse);
    });

    test('ScanSource.normalize đổi tên nguồn cũ', () {
      expect(ScanSource.normalize('ML Kit'), ScanSource.mlkit);
      expect(ScanSource.normalize('Mobile Scanner'), ScanSource.mobile);
    });
  });

  group('ResultAction — chỉ đề xuất hành động an toàn', () {
    test('URL http(s) → mở web, PHẢI xác nhận', () {
      final a = ResultAction.forRecord(r('https://hutech.edu.vn/tuyen-sinh'))!;
      expect(a.uri.host, 'hutech.edu.vn');
      expect(a.confirm, isNotNull);
    });

    test('văn bản thường → không có hành động (không tự gửi lên Google)', () {
      expect(ResultAction.forRecord(r('Xin chào HUTECH')), isNull);
      expect(ResultAction.forRecord(r('javascript:alert(1)')), isNull);
    });

    test('điện thoại, email, SMS → mở ứng dụng tương ứng', () {
      expect(ResultAction.forRecord(r('tel:0901234567'))!.uri.scheme, 'tel');
      expect(
        ResultAction.forRecord(r('a@hutech.edu.vn'))!.uri.scheme,
        'mailto',
      );
      expect(ResultAction.forRecord(r('SMSTO:0901:Hi'))!.uri.scheme, 'sms');
    });

    test('mã sản phẩm → tra cứu nhưng hỏi trước khi gửi ra ngoài', () {
      final a = ResultAction.forRecord(r('8935000000014', format: 'EAN_13'))!;
      expect(a.uri.queryParameters['q'], '8935000000014');
      expect(a.confirm, contains('Google'));
    });

    test('Wi-Fi và tài liệu không có nút mở ngoài', () {
      expect(ResultAction.forRecord(r('WIFI:T:WPA;S:Lab;P:1;;')), isNull);
      expect(
        ResultAction.forRecord(r('x', format: ScanRecord.documentFormat)),
        isNull,
      );
    });
  });

  group('Mobile Scanner — chống trùng và tên định dạng', () {
    test('DuplicateFilter bỏ mã lặp trong 3 giây, nhận lại sau đó', () {
      final f = DuplicateFilter();
      final t = DateTime(2026, 12, 8);
      expect(f.accept('A', t), isTrue);
      expect(f.accept('A', t.add(const Duration(seconds: 1))), isFalse);
      expect(f.accept('B', t.add(const Duration(seconds: 1))), isTrue);
      expect(f.accept('A', t.add(const Duration(seconds: 5))), isTrue);
    });

    test('DuplicateFilter.reset cho phép quét lại ngay', () {
      final f = DuplicateFilter();
      final t = DateTime(2026);
      f.accept('A', t);
      f.reset();
      expect(f.accept('A', t), isTrue);
    });

    test('mobileFormatName đổi camelCase → UPPER_SNAKE', () {
      expect(mobileFormatName(BarcodeFormat.qrCode), 'QR_CODE');
      expect(mobileFormatName(BarcodeFormat.ean13), 'EAN_13');
      expect(mobileFormatName(BarcodeFormat.dataMatrix), 'DATA_MATRIX');
    });
  });

  group('ExportService', () {
    test('CSV: có tiêu đề, escape dấu phẩy, ngoặc kép và xuống dòng', () {
      final csv = ExportService.toCsv([
        ScanRecord(
          id: 1,
          value: 'a,"b"\nc',
          format: 'QR_CODE',
          source: ScanSource.mobile,
          time: DateTime(2026, 12, 8),
        ),
      ]);
      final lines = const LineSplitter().convert(csv);
      expect(lines.first, startsWith('id,thoi_gian,cong_cu'));
      expect(csv, contains('"a,""b""\nc"'));
    });

    test('CSV: nội dung dạng công thức bị vô hiệu (chống CSV injection)', () {
      final csv = ExportService.toCsv([
        ScanRecord(
          value: '=HYPERLINK("http://x")',
          format: 'QR_CODE',
          source: ScanSource.mobile,
        ),
      ]);
      expect(csv, contains(''''=HYPERLINK'''));
      expect(csv, isNot(contains(',=HYPERLINK')));
    });

    test('JSON: đúng số bản ghi và đọc lại được', () {
      final json = jsonDecode(ExportService.toJson([r('x'), r('y')])) as Map;
      expect(json['count'], 2);
      final back = ScanRecord.fromJson(
        (json['records'] as List).first as Map<String, dynamic>,
      );
      expect(back.value, 'x');
    });
  });

  test('tên bộ lọc lưu trong DB hiển thị bằng tiếng Việt', () {
    expect(DocFilterX.labelOf('enhance'), 'Làm rõ');
    expect(DocFilterX.labelOf('blackWhite'), 'Đen trắng');
    expect(DocFilterX.labelOf('khong-ro'), 'khong-ro');
    expect(DocFilterX.labelOf(DocFilterX.mlKit), 'Google ML Kit');
  });

  group('Fmt', () {
    test('định dạng ngày giờ, thời lượng, dung lượng', () {
      final t = DateTime(2026, 12, 8, 14, 5);
      expect(Fmt.dateTime(t), '14:05 · 08/12/2026');
      expect(Fmt.clock(const Duration(minutes: 1, seconds: 7)), '01:07');
      expect(Fmt.fileSize(12), '12 B');
      expect(Fmt.fileSize(2048), '2 KB');
      expect(Fmt.fileSize(1572864), '1.5 MB');
    });

    test('nhóm ngày: Hôm nay / Hôm qua / ngày cụ thể', () {
      final now = DateTime(2026, 12, 8, 9);
      expect(Fmt.dayGroup(DateTime(2026, 12, 8, 1), now: now), 'Hôm nay');
      expect(Fmt.dayGroup(DateTime(2026, 12, 7, 23), now: now), 'Hôm qua');
      expect(Fmt.dayGroup(DateTime(2026, 12, 1), now: now), '01/12/2026');
    });
  });
}
