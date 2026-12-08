import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:scan_studio/services/doc_processing.dart';

import 'helpers/test_env.dart';

/// Ảnh giả lập "tờ giấy trắng trên bàn tối": nền xám đậm, giữa là hình
/// chữ nhật trắng từ 20% đến 80% chiều ngang/dọc.
Future<String> paperOnDesk(Directory dir) async {
  final image = img.Image(width: 400, height: 500);
  img.fill(image, color: img.ColorRgb8(40, 40, 40));
  img.fillRect(
    image,
    x1: 80,
    y1: 100,
    x2: 320,
    y2: 400,
    color: img.ColorRgb8(245, 245, 245),
  );
  final f = File('${dir.path}/paper.png')
    ..writeAsBytesSync(img.encodePng(image));
  return f.path;
}

void main() {
  late Directory dir;
  setUp(() async => dir = await tempDir('docproc'));
  tearDown(() => dir.delete(recursive: true));

  test('tự dò 4 góc tờ giấy sáng trên nền tối', () async {
    final p = await DocProcessing.prepare(await paperOnDesk(dir));
    expect(p.width, 400);
    expect(p.height, 500);
    const expected = [
      Offset(.2, .2),
      Offset(.8, .2),
      Offset(.8, .8),
      Offset(.2, .8),
    ];
    for (var i = 0; i < 4; i++) {
      expect(
        (p.corners[i] - expected[i]).distance,
        lessThan(.04),
        reason: 'góc $i',
      );
    }
  });

  test('ảnh đồng màu (không thấy viền) → dùng khung mặc định 8%', () async {
    final path = await writeTestJpg(dir, 'flat.jpg');
    final p = await DocProcessing.prepare(path);
    expect(p.corners.first, const Offset(.08, .08));
    expect(p.corners[2], const Offset(.92, .92));
  });

  test('nắn phối cảnh theo 4 góc → kích thước đúng vùng cắt', () async {
    final p = await DocProcessing.prepare(await paperOnDesk(dir));
    final out = await DocProcessing.warp(
      p.bytes,
      p.corners,
      DocFilter.original,
    );
    final warped = img.decodeJpg(out)!;
    expect(warped.width, closeTo(240, 12));
    expect(warped.height, closeTo(300, 15));
    // sau khi cắt, ảnh gần như toàn trắng (chỉ còn tờ giấy)
    final c = warped.getPixel(warped.width ~/ 2, warped.height ~/ 2);
    expect(c.r, greaterThan(200));
  });

  test('bộ lọc Đen trắng chỉ còn pixel đen hoặc trắng', () async {
    final p = await DocProcessing.prepare(await paperOnDesk(dir));
    const all = [Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)];
    final out = img.decodeJpg(
      await DocProcessing.warp(p.bytes, all, DocFilter.blackWhite),
    )!;
    var mid = 0;
    for (final px in out) {
      if (px.r > 60 && px.r < 195) mid++;
    }
    // JPEG có nhiễu nén ở mép, chấp nhận rất ít pixel trung gian
    expect(mid / (out.width * out.height), lessThan(.05));
  });

  test('xoay 90° đổi chiều rộng ↔ cao', () async {
    final bytes = File(await writeTestJpg(dir, 'r.jpg', w: 300, h: 100))
        .readAsBytesSync();
    final rotated = img.decodeJpg(await DocProcessing.rotate(bytes))!;
    expect((rotated.width, rotated.height), (100, 300));
  });

  test('normalize: áp dụng cờ xoay EXIF và thu nhỏ cạnh dài', () async {
    final image = img.Image(width: 600, height: 200);
    image.exif.imageIfd.orientation = 6; // xoay 90° khi hiển thị
    final src = File('${dir.path}/exif.jpg')
      ..writeAsBytesSync(img.encodeJpg(image));
    final (path, w, h) = await DocProcessing.normalize(
      src.path,
      '${dir.path}/out.jpg',
      maxSide: 300,
    );
    expect((w, h), (100, 300));
    final out = img.decodeJpg(File(path).readAsBytesSync())!;
    expect((out.width, out.height), (100, 300));
  });

  test('buildPdf tạo file PDF hợp lệ, mỗi ảnh 1 trang', () async {
    final pages = [
      await writeTestJpg(dir, 'p1.jpg'),
      await writeTestJpg(dir, 'p2.jpg', w: 500, h: 300),
    ];
    final out = await DocProcessing.buildPdf(pages, '${dir.path}/doc.pdf');
    final bytes = File(out).readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    final text = String.fromCharCodes(bytes);
    expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, 2);
  });

  test('ảnh hỏng → báo lỗi định dạng thay vì crash', () async {
    final bad = File('${dir.path}/bad.jpg')
      ..writeAsStringSync('khong phai anh');
    await expectLater(DocProcessing.prepare(bad.path), throwsA(anything));
  });
}
