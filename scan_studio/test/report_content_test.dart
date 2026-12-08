import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:scan_studio/core/constants/report_content.dart';
import 'package:scan_studio/core/constants/samples.dart';
import 'package:scan_studio/models/feature.dart';

/// Nội dung "Chế độ thuyết trình" phải khớp với mã nguồn thật,
/// để khi giảng viên hỏi "đoạn này nằm ở đâu?" thì mở ra đúng file.
void main() {
  String squash(String s) => s.replaceAll(RegExp(r'\s+'), '');

  test('có đủ 5 chủ đề, khớp thứ tự với danh sách công cụ', () {
    expect(reports.length, 5);
    expect(reports.map((r) => r.featureIndex), [1, 2, 3, 4, 5]);
    expect(features.length, 5);
  });

  test('mỗi chủ đề có đủ các mục bắt buộc (không bỏ trống)', () {
    for (final r in reports) {
      final name = 'chủ đề ${r.featureIndex}';
      for (final s in [r.intro, r.purpose, r.install, r.principle]) {
        expect(s.trim(), isNotEmpty, reason: name);
      }
      for (final l in [
        r.permissions,
        r.classes,
        r.flow,
        r.pros,
        r.cons,
        r.applications,
      ]) {
        expect(l, isNotEmpty, reason: name);
      }
      expect(r.code, isNotEmpty, reason: name);
      expect(r.questions.length, greaterThanOrEqualTo(5), reason: name);
    }
  });

  test('mọi đoạn code trích dẫn đều có thật trong file nguồn', () {
    for (final r in reports) {
      for (final c in r.code) {
        final file = File(c.file);
        expect(file.existsSync(), isTrue, reason: c.file);
        expect(
          squash(file.readAsStringSync()).contains(squash(c.code)),
          isTrue,
          reason: 'Đoạn code không khớp nguồn trong ${c.file}:\n${c.code}',
        );
      }
    }
  });

  test('tổng số câu hỏi vấn đáp ≥ 30', () {
    final total =
        reports.fold<int>(0, (n, r) => n + r.questions.length) +
        generalQuestions.length;
    expect(total, greaterThanOrEqualTo(30));
  });

  test('bảng so sánh: mọi hàng có đúng số cột', () {
    for (final row in comparisonRows) {
      expect(row.length, comparisonHeader.length, reason: row.first);
    }
  });

  test('mọi ảnh mẫu offline đều tồn tại trong assets', () {
    expect(Samples.all.length, greaterThanOrEqualTo(8));
    for (final s in Samples.all) {
      expect(File(s.asset).existsSync(), isTrue, reason: s.asset);
    }
  });
}
