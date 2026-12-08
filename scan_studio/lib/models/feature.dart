import 'package:flutter/material.dart';

import '../screens/camera_screen.dart';
import '../screens/document_scanner_screen.dart';
import '../screens/mlkit_scanner_screen.dart';
import '../screens/mobile_scanner_screen.dart';
import '../screens/simple_scanner_screen.dart';
import '../theme/app_theme.dart';

/// Thông tin 1 đề tài trong Chủ đề 10 — dùng cho trang chủ và
/// bảng giới thiệu (nút ⓘ) phục vụ thuyết trình.
class Feature {
  const Feature({
    required this.index,
    required this.title,
    required this.packageName,
    required this.shortDesc,
    required this.icon,
    required this.colors,
    required this.highlights,
    required this.codeSample,
    required this.builder,
  });

  final int index;
  final String title;
  final String packageName;
  final String shortDesc;
  final IconData icon;
  final List<Color> colors;
  final List<String> highlights;
  final String codeSample;
  final WidgetBuilder builder;

  String get pubUrl => 'https://pub.dev/packages/$packageName';
}

final features = <Feature>[
  Feature(
    index: 1,
    title: 'Camera',
    packageName: 'camera',
    shortDesc: 'Chụp ảnh, quay video, flash, zoom, đổi camera',
    icon: Icons.photo_camera_rounded,
    colors: AppColors.camera,
    highlights: const [
      'Plugin chính thức của Flutter team',
      'Hiển thị preview trực tiếp với CameraPreview',
      'Chụp ảnh (takePicture) và quay video (start/stopVideoRecording)',
      'Điều khiển flash, zoom, chuyển camera trước/sau',
      'Lưu ảnh/video vào thư viện máy bằng package gal',
    ],
    codeSample: '''final cameras = await availableCameras();
final controller = CameraController(
  cameras.first,
  ResolutionPreset.high,
);
await controller.initialize();

// Hiển thị
CameraPreview(controller);

// Chụp ảnh
final XFile photo = await controller.takePicture();''',
    builder: (_) => const CameraScreen(),
  ),
  Feature(
    index: 2,
    title: 'Simple Barcode Scanner',
    packageName: 'simple_barcode_scanner',
    shortDesc: 'Gọi 1 hàm là có màn hình quét hoàn chỉnh',
    icon: Icons.qr_code_2_rounded,
    colors: AppColors.simple,
    highlights: const [
      'API cực kỳ đơn giản: 1 dòng lệnh trả về chuỗi kết quả',
      'Chạy trên Android, iOS, Web và Windows',
      'Hỗ trợ quét 1 lần hoặc quét liên tục (stream)',
      'Tuỳ chỉnh màu tia quét, nút flash, camera trước/sau',
      'Trả về "-1" khi người dùng huỷ',
    ],
    codeSample: '''String? res = await SimpleBarcodeScanner.scanBarcode(
  context,
  lineColor: '#2196F3',
  cancelButtonText: 'Huỷ',
  isShowFlashIcon: true,
  scanType: ScanType.defaultMode,
);
if (res != null && res != '-1') {
  print('Kết quả: \$res');
}''',
    builder: (_) => const SimpleScannerScreen(),
  ),
  Feature(
    index: 3,
    title: 'Mobile Scanner',
    packageName: 'mobile_scanner',
    shortDesc: 'Quét realtime, vùng quét, đèn, zoom, ảnh thư viện',
    icon: Icons.qr_code_scanner_rounded,
    colors: AppColors.mobile,
    highlights: const [
      'Package quét mã phổ biến nhất trên pub.dev',
      'Android dùng ML Kit / CameraX, iOS dùng Apple Vision',
      'Widget MobileScanner nhúng thẳng vào giao diện',
      'Giới hạn vùng quét (scanWindow), bật đèn, zoom, đổi camera',
      'analyzeImage(): quét mã từ ảnh trong thư viện',
    ],
    codeSample: '''final controller = MobileScannerController(
  detectionSpeed: DetectionSpeed.noDuplicates,
);

MobileScanner(
  controller: controller,
  scanWindow: scanRect,
  onDetect: (BarcodeCapture capture) {
    final code = capture.barcodes.first.rawValue;
  },
);

controller.toggleTorch();
controller.switchCamera();''',
    builder: (_) => const MobileScannerScreen(),
  ),
  Feature(
    index: 4,
    title: "Google's ML Kit Barcode",
    packageName: 'google_mlkit_barcode_scanning',
    shortDesc: 'Nhận diện nhiều mã trong ảnh + khung bao + dữ liệu',
    icon: Icons.auto_awesome_rounded,
    colors: AppColors.mlkit,
    highlights: const [
      'Dùng trực tiếp Google ML Kit, xử lý on-device (không cần mạng)',
      'Nhận diện NHIỀU mã trong cùng 1 ảnh',
      'Trả về boundingBox / cornerPoints để vẽ khung',
      'Phân loại dữ liệu: URL, Wi-Fi, liên hệ, email, SMS, vị trí...',
      'Hỗ trợ 13 định dạng: QR, EAN, UPC, Code128, PDF417, Aztec...',
    ],
    codeSample: '''final scanner = BarcodeScanner(
  formats: [BarcodeFormat.all],
);
final input = InputImage.fromFilePath(path);
final List<Barcode> barcodes =
    await scanner.processImage(input);

for (final b in barcodes) {
  print(b.rawValue);
  print(b.boundingBox); // vị trí mã
  print(b.type);        // url, wifi, ...
}''',
    builder: (_) => const MlKitScannerScreen(),
  ),
  Feature(
    index: 5,
    title: 'Document Scanner',
    packageName: 'google_mlkit_document_scanner',
    shortDesc: 'Quét tài liệu, tự cắt viền, lọc màu, xuất PDF',
    icon: Icons.document_scanner_rounded,
    colors: AppColors.document,
    highlights: const [
      'Giao diện quét tài liệu có sẵn của Google',
      'Tự phát hiện mép giấy, cắt và nắn phẳng',
      'Bộ lọc màu, xoay, xoá vết bẩn (mode full)',
      'Quét nhiều trang, xuất JPEG và PDF',
      'Cho phép nhập ảnh từ thư viện',
    ],
    codeSample: '''final scanner = DocumentScanner(
  options: DocumentScannerOptions(
    documentFormats: {DocumentFormat.jpeg,
                      DocumentFormat.pdf},
    mode: ScannerMode.full,
    pageLimit: 10,
    isGalleryImport: true,
  ),
);
final result = await scanner.scanDocument();
print(result.images);   // ảnh từng trang
print(result.pdf?.uri); // file PDF''',
    builder: (_) => const DocumentScannerScreen(),
  ),
];
