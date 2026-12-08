import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart' show Offset;
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Bộ lọc cho trang tài liệu (tên enum được lưu vào cột filter_type).
enum DocFilter { original, enhance, gray, blackWhite }

extension DocFilterX on DocFilter {
  String get label => switch (this) {
    DocFilter.original => 'Gốc',
    DocFilter.enhance => 'Làm rõ',
    DocFilter.gray => 'Xám',
    DocFilter.blackWhite => 'Đen trắng',
  };

  /// Tên hiển thị từ giá trị lưu trong DB (cột filter_type).
  static String labelOf(String name) {
    for (final f in DocFilter.values) {
      if (f.name == name) return f.label;
    }
    return name;
  }
}

/// Ảnh đã chuẩn hoá (xoay theo EXIF, thu nhỏ) + 4 góc tự phát hiện
/// (toạ độ chuẩn hoá 0..1, thứ tự: TL, TR, BR, BL).
class PreparedImage {
  PreparedImage(this.bytes, this.width, this.height, this.corners);
  final Uint8List bytes;
  final int width;
  final int height;
  final List<Offset> corners;
}

/// Trình xử lý tài liệu "tích hợp" (không cần Google Play Services).
/// Mọi tác vụ nặng chạy trong Isolate để không giật giao diện.
class DocProcessing {
  static Future<PreparedImage> prepare(String path) =>
      Isolate.run(() => _prepare(path));

  static Future<Uint8List> warp(
    Uint8List jpg,
    List<Offset> corners,
    DocFilter filter,
  ) => Isolate.run(() => _warp(jpg, corners, filter));

  /// Xoay ảnh 90° theo chiều kim đồng hồ.
  static Future<Uint8List> rotate(Uint8List jpg) => Isolate.run(() {
    final src = img.decodeImage(jpg);
    if (src == null) throw const FormatException('Ảnh không hợp lệ');
    return img.encodeJpg(img.copyRotate(src, angle: 90), quality: 92);
  });

  /// Chuẩn hoá ảnh trước khi đưa cho ML Kit Barcode:
  /// xoay theo EXIF (ảnh chụp dọc trên điện thoại thường lưu nằm ngang +
  /// cờ EXIF) và thu nhỏ cạnh dài về [maxSide]. Nhờ vậy toạ độ khung bao
  /// ML Kit trả về khớp đúng với ảnh hiển thị trên màn hình.
  /// Trả về (đường dẫn ảnh mới, rộng, cao).
  static Future<(String, int, int)> normalize(
    String path,
    String outPath, {
    int maxSide = 2000,
  }) => Isolate.run(() {
    final decoded = img.decodeImage(File(path).readAsBytesSync());
    if (decoded == null) throw const FormatException('Không đọc được ảnh');
    var src = img.bakeOrientation(decoded);
    if (math.max(src.width, src.height) > maxSide) {
      src = src.width >= src.height
          ? img.copyResize(src, width: maxSide)
          : img.copyResize(src, height: maxSide);
    }
    File(outPath).writeAsBytesSync(img.encodeJpg(src, quality: 92));
    return (outPath, src.width, src.height);
  });

  /// Dựng file PDF khổ A4, mỗi ảnh một trang (giữ tỉ lệ, căn giữa).
  /// Ảnh quá lớn (> [maxSide] px) được thu nhỏ để PDF không quá nặng.
  static Future<String> buildPdf(
    List<String> pages,
    String outPath, {
    String title = 'Scan Studio',
    int maxSide = 2000,
  }) => Isolate.run(() async {
    final doc = pw.Document(title: title, author: 'Scan Studio');
    for (final path in pages) {
      var bytes = File(path).readAsBytesSync();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw FormatException('Ảnh trang không hợp lệ: $path');
      }
      // Chỉ mã hoá lại khi cần (ảnh có cờ xoay EXIF hoặc quá lớn) để
      // không làm giảm chất lượng ảnh không cần thiết.
      final rotated = (decoded.exif.imageIfd.orientation ?? 1) != 1;
      final fixed = rotated ? img.bakeOrientation(decoded) : decoded;
      if (rotated || math.max(fixed.width, fixed.height) > maxSide) {
        final resized = math.max(fixed.width, fixed.height) > maxSide
            ? (fixed.width >= fixed.height
                  ? img.copyResize(fixed, width: maxSide)
                  : img.copyResize(fixed, height: maxSide))
            : fixed;
        bytes = img.encodeJpg(resized, quality: 85);
      }
      final image = pw.MemoryImage(bytes);
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(16),
          build: (_) =>
              pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
        ),
      );
    }
    await File(outPath).writeAsBytes(await doc.save());
    return outPath;
  });

  // ---------------------------------------------------------------------------

  static PreparedImage _prepare(String path) {
    final decoded = img.decodeImage(File(path).readAsBytesSync());
    if (decoded == null) throw const FormatException('Không đọc được ảnh');
    var src = decoded;
    src = img.bakeOrientation(src);
    const maxSide = 2000;
    if (math.max(src.width, src.height) > maxSide) {
      src = src.width >= src.height
          ? img.copyResize(
              src,
              width: maxSide,
              interpolation: img.Interpolation.average,
            )
          : img.copyResize(
              src,
              height: maxSide,
              interpolation: img.Interpolation.average,
            );
    }
    final corners = _detectCorners(src);
    return PreparedImage(
      img.encodeJpg(src, quality: 92),
      src.width,
      src.height,
      corners,
    );
  }

  /// Dò viền giấy đơn giản: tờ giấy thường sáng hơn nền.
  /// 1) thu nhỏ + xám, 2) ngưỡng Otsu, 3) lấy 4 điểm cực trị của vùng sáng.
  static List<Offset> _detectCorners(img.Image src) {
    const fallback = [
      Offset(.08, .08),
      Offset(.92, .08),
      Offset(.92, .92),
      Offset(.08, .92),
    ];
    final small = img.grayscale(img.copyResize(src, width: 240));
    final w = small.width, h = small.height;
    final lum = List<int>.filled(w * h, 0);
    final hist = List<int>.filled(256, 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final v = small.getPixel(x, y).r.toInt().clamp(0, 255);
        lum[y * w + x] = v;
        hist[v]++;
      }
    }
    // Otsu
    final total = w * h;
    var sum = 0.0;
    for (var i = 0; i < 256; i++) {
      sum += i * hist[i];
    }
    var sumB = 0.0, wB = 0, best = 0.0, threshold = 128;
    for (var t = 0; t < 256; t++) {
      wB += hist[t];
      if (wB == 0) continue;
      final wF = total - wB;
      if (wF == 0) break;
      sumB += t * hist[t];
      final mB = sumB / wB, mF = (sum - sumB) / wF;
      final between = wB * wF * (mB - mF) * (mB - mF);
      if (between > best) {
        best = between;
        threshold = t;
      }
    }

    bool bright(int x, int y) =>
        x >= 0 && y >= 0 && x < w && y < h && lum[y * w + x] > threshold;

    var count = 0;
    Offset? tl, tr, br, bl;
    double minSum = 1e9, maxSum = -1e9, minDiff = 1e9, maxDiff = -1e9;
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        // "co" vùng sáng 1 pixel để loại nhiễu lẻ tẻ
        if (!(bright(x, y) &&
            bright(x - 1, y) &&
            bright(x + 1, y) &&
            bright(x, y - 1) &&
            bright(x, y + 1))) {
          continue;
        }
        count++;
        final s = (x + y).toDouble(), d = (x - y).toDouble();
        if (s < minSum) {
          minSum = s;
          tl = Offset(x.toDouble(), y.toDouble());
        }
        if (s > maxSum) {
          maxSum = s;
          br = Offset(x.toDouble(), y.toDouble());
        }
        if (d > maxDiff) {
          maxDiff = d;
          tr = Offset(x.toDouble(), y.toDouble());
        }
        if (d < minDiff) {
          minDiff = d;
          bl = Offset(x.toDouble(), y.toDouble());
        }
      }
    }
    final ratio = count / total;
    if (tl == null || ratio < .12 || ratio > .93) return fallback;
    Offset n(Offset p) => Offset(p.dx / (w - 1), p.dy / (h - 1));
    return [n(tl), n(tr!), n(br!), n(bl!)];
  }

  /// Nắn phối cảnh (perspective transform): ánh xạ tứ giác 4 góc người dùng
  /// chọn thành hình chữ nhật. Kích thước đầu ra lấy theo cạnh dài nhất của
  /// tứ giác để không làm mất chi tiết. Sau đó áp dụng bộ lọc.
  static Uint8List _warp(Uint8List jpg, List<Offset> c, DocFilter filter) {
    final src = img.decodeImage(jpg);
    if (src == null) throw const FormatException('Ảnh không hợp lệ');
    final pts = c
        .map((o) => Offset(o.dx * (src.width - 1), o.dy * (src.height - 1)))
        .toList();
    double dist(Offset a, Offset b) => (a - b).distance;
    var outW = math.max(dist(pts[0], pts[1]), dist(pts[3], pts[2])).round();
    var outH = math.max(dist(pts[0], pts[3]), dist(pts[1], pts[2])).round();
    outW = outW.clamp(100, 2400);
    outH = outH.clamp(100, 2400);

    img.Point p(Offset o) => img.Point(o.dx, o.dy);
    var out = img.copyRectify(
      src,
      topLeft: p(pts[0]),
      topRight: p(pts[1]),
      bottomRight: p(pts[2]),
      bottomLeft: p(pts[3]),
      interpolation: img.Interpolation.linear,
      toImage: img.Image(width: outW, height: outH),
    );

    switch (filter) {
      case DocFilter.original:
        break;
      case DocFilter.enhance:
        out = img.adjustColor(
          out,
          contrast: 1.18,
          brightness: 1.03,
          saturation: 1.15,
        );
      case DocFilter.gray:
        out = img.adjustColor(
          img.grayscale(out),
          contrast: 1.25,
          brightness: 1.05,
        );
      case DocFilter.blackWhite:
        out = img.luminanceThreshold(
          img.adjustColor(img.grayscale(out), contrast: 1.4, brightness: 1.1),
          threshold: .6,
        );
    }
    return img.encodeJpg(out, quality: 90);
  }
}
