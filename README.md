# Scan Studio

[![CI](https://github.com/Terence-0310/scan-studio/actions/workflows/ci.yml/badge.svg)](https://github.com/Terence-0310/scan-studio/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Ứng dụng Flutter gộp 5 đề tài của **Chủ đề 10: Quét mã / Camera** (môn Lập trình thiết bị di động, HUTECH) vào một app duy nhất, có giao diện Sáng/Tối, lịch sử quét và engine quét tài liệu chạy offline.

| # | Đề tài | Package | Chức năng chính |
| --- | --- | --- | --- |
| 1 | Camera | `camera` | Chụp ảnh, quay video, flash, zoom, đổi camera |
| 2 | Simple Barcode Scanner | `simple_barcode_scanner` | Gọi 1 hàm là có màn hình quét hoàn chỉnh |
| 3 | Mobile Scanner | `mobile_scanner` | Quét realtime, vùng quét, đèn, zoom, quét ảnh thư viện |
| 4 | ML Kit Barcode | `google_mlkit_barcode_scanning` | Nhận diện nhiều mã trong 1 ảnh, vẽ khung, tách dữ liệu |
| 5 | Document Scanner | `google_mlkit_document_scanner` | Quét tài liệu, cắt viền, nắn thẳng, lọc màu, xuất PDF |

Tính năng chung: lịch sử quét (nhóm theo ngày, lọc theo nguồn, chống lưu trùng), màn hình kết quả tự nhận biết liên kết / Wi‑Fi / danh bạ / sản phẩm, 3 tab Trang chủ – Lịch sử – Cài đặt, giao diện Sáng / Tối / Tự động.

## Ảnh chụp màn hình

### Giao diện

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01_splash.png" width="200" alt="Màn hình splash"><br>Splash</td>
    <td align="center"><img src="docs/screenshots/02_onboarding.png" width="200" alt="Màn hình giới thiệu"><br>Giới thiệu</td>
    <td align="center"><img src="docs/screenshots/03_home_light.png" width="200" alt="Trang chủ giao diện sáng"><br>Trang chủ – Sáng</td>
    <td align="center"><img src="docs/screenshots/04_home_dark.png" width="200" alt="Trang chủ giao diện tối"><br>Trang chủ – Tối</td>
  </tr>
</table>

### 5 đề tài

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/05_camera.png" width="200" alt="Màn hình Camera"><br>1. Camera</td>
    <td align="center"><img src="docs/screenshots/06_simple_scanner.png" width="200" alt="Simple Barcode Scanner trên Android"><br>2. Simple Barcode Scanner</td>
    <td align="center"><img src="docs/screenshots/07_simple_scanner_web.png" width="200" alt="Simple Barcode Scanner bản Web"><br>2. Bản Web (webcam)</td>
    <td align="center"><img src="docs/screenshots/08_mobile_scanner.png" width="200" alt="Màn hình Mobile Scanner"><br>3. Mobile Scanner</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/09_mlkit_multi.png" width="200" alt="ML Kit nhận diện 4 mã trong một ảnh"><br>4. ML Kit – nhiều mã</td>
    <td align="center"><img src="docs/screenshots/10_doc_crop.png" width="200" alt="Căn chỉnh 4 góc tài liệu"><br>5. Căn 4 góc</td>
    <td align="center"><img src="docs/screenshots/11_doc_result.png" width="200" alt="Kết quả quét tài liệu và xuất PDF"><br>5. Kết quả PDF</td>
    <td></td>
  </tr>
</table>

### Tính năng chung

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/12_history.png" width="200" alt="Lịch sử quét"><br>Lịch sử</td>
    <td align="center"><img src="docs/screenshots/13_result_vcard.png" width="200" alt="Kết quả quét mã danh bạ vCard"><br>Kết quả – danh bạ</td>
    <td align="center"><img src="docs/screenshots/14_settings.png" width="200" alt="Màn hình cài đặt"><br>Cài đặt</td>
  </tr>
</table>

Video demo đầy đủ (4 phút 29 giây) nằm trong mục [Releases](https://github.com/Terence-0310/scan-studio/releases/tag/v1.0.0).

## Cấu trúc repo

```text
scan_studio/          App Flutter chính (Android)
  lib/
    main.dart                 Khởi tạo app, theme, lịch sử
    theme/app_theme.dart      Hệ thống thiết kế: màu, Palette Sáng/Tối, ThemeController
    models/                   Feature (5 đề tài), ScanRecord
    services/                 HistoryService, doc_processing (engine quét tài liệu, chạy trong Isolate)
    widgets/                  Component dùng chung, khung quét, animation
    screens/                  Splash, Onboarding, HomeShell (3 tab), 5 màn hình đề tài, Kết quả
  test/                       41 test (unit + smoke test giao diện Sáng/Tối, 2 cỡ màn hình)
  assets/                     Font Be Vietnam Pro, icon, ảnh mẫu để demo
simple_scanner_web/   Bản Web của đề tài 2 (quét bằng webcam, không cần Google Play Services)
HUONG_DAN_DEMO.md     Hướng dẫn chạy và kịch bản demo
docs/screenshots/     Ảnh chụp màn hình dùng trong README
*.bat                 Script chạy nhanh trên Windows (emulator, web, cài APK)
```

## Chạy dự án

Yêu cầu: Flutter 3.50+ (Dart 3.14+), Android SDK (minSdk 24, compileSdk 37).

```bash
cd scan_studio
flutter pub get
flutter run            # chạy trên emulator / điện thoại Android
flutter test           # chạy toàn bộ test
flutter build apk --release --no-tree-shake-icons
```

Bản Web của Simple Barcode Scanner:

```bash
cd simple_scanner_web
flutter run -d chrome
```

Lưu ý:

- Nếu đường dẫn thư mục có dấu tiếng Việt, Gradle có thể lỗi: map thư mục sang ổ ảo (`subst S: "<đường dẫn>"`) rồi build từ đó (các file `.bat` đã làm sẵn).
- `simple_barcode_scanner` (Android) và `google_mlkit_document_scanner` cần module tải qua Google Play Services; trên emulator image "Google APIs" (không có Play Store) hai package này không hoạt động đầy đủ. App có engine quét tài liệu tích hợp và bản Web để thay thế. Xem chi tiết trong [HUONG_DAN_DEMO.md](HUONG_DAN_DEMO.md).

## Tải về

APK bản release, video demo và slide thuyết trình nằm ở mục **Releases** của repo.

Mỗi lần push lên `main`, GitHub Actions tự chạy `flutter analyze`, `flutter test` và build APK; file APK của từng lần build nằm trong mục *Artifacts* của lần chạy đó. Khi push tag dạng `v*` (ví dụ `v1.1.0`), APK được gắn tự động vào Release cùng tên.

## Hướng phát triển

- Tạo mã QR (văn bản, Wi‑Fi, danh bạ) và chia sẻ
- Nhận dạng chữ (OCR) cho tài liệu đã quét
- Đồng bộ lịch sử lên cloud, xuất/nhập lịch sử
- Hỗ trợ iOS, đa ngôn ngữ (Việt / Anh)

## Giấy phép

Mã nguồn phát hành theo giấy phép [MIT](LICENSE). Các thành phần bên thứ ba giữ giấy phép gốc của chúng (xem mục Ghi nhận).

## Ghi nhận

- Giao diện splash và onboarding dựa trên [Flutter-Splash-Screen-Animation](https://github.com/afgprogrammer/Flutter-Splash-Screen-Animation) và [Flutter-App-Intro-With-Indicator](https://github.com/afgprogrammer/Flutter-App-Intro-With-Indicator) của afgprogrammer (Apache-2.0, xem `scan_studio/assets/LICENSE-afgprogrammer.txt`).
- Font [Be Vietnam Pro](https://fonts.google.com/specimen/Be+Vietnam+Pro) (SIL Open Font License, xem `scan_studio/assets/fonts/OFL.txt`).
