import 'package:flutter/widgets.dart';

/// Thông tin cố định của ứng dụng và đồ án.
///
/// Gom vào một chỗ để màn hình Cài đặt, Chế độ báo cáo và tài liệu
/// dùng chung, tránh mỗi nơi ghi một kiểu.
class AppInfo {
  AppInfo._();

  static const appName = 'Scan Studio';
  static const version = '2.0.0';
  static const buildNumber = 2;

  static const studentName = 'Nguyễn Đức Anh Tài';
  static const studentId = '2280602799';
  static const school = 'Đại học Công nghệ TP.HCM – HUTECH';
  static const course = 'Lập trình thiết bị di động';
  static const reportType = 'Báo cáo giữa kỳ';
  static const topic = 'Chủ đề 10: Quét mã / Camera';
}

/// Tên "nguồn" ghi vào lịch sử — mỗi công cụ quét một hằng số.
///
/// Dùng hằng số thay vì gõ chuỗi tay ở từng màn hình để bộ lọc
/// theo công cụ trong tab Lịch sử luôn khớp.
class ScanSource {
  ScanSource._();

  static const camera = 'Camera';
  static const simple = 'Simple Barcode Scanner';
  static const mobile = 'Mobile Scanner';
  static const mlkit = 'ML Kit Barcode';
  static const document = 'Document Scanner';

  /// Tên cũ ở bản 1.0 → tên mới (dùng khi chuyển dữ liệu cũ sang SQLite).
  static String normalize(String legacy) => switch (legacy) {
    'ML Kit' || "Google's ML Kit Barcode" => mlkit,
    _ => legacy,
  };

  static const all = [simple, mobile, mlkit, document];
}

/// Observer dùng chung để màn hình biết khi nào một route phía trên nó
/// bị đóng (RouteAware.didPopNext). Đăng ký trong MaterialApp.
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();
