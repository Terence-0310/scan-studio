# Scan Studio 2.0

[![CI](https://github.com/Terence-0310/scan-studio/actions/workflows/ci.yml/badge.svg)](https://github.com/Terence-0310/scan-studio/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Ứng dụng Flutter gộp 5 đề tài của **Chủ đề 10: Quét mã / Camera**. Đây là báo cáo giữa kỳ môn Lập trình thiết bị di động, Trường Đại học Công nghệ TP.HCM (HUTECH).

- Sinh viên: **Nguyễn Đức Anh Tài**, MSSV **2280602799**.
- Phiên bản **2.0.0** (build 2).
- Chạy **hoàn toàn offline**: không đăng nhập, không máy chủ, dữ liệu lưu bằng SQLite trên máy.

| # | Đề tài | Package | Chức năng chính |
| --- | --- | --- | --- |
| 1 | Camera | `camera` | Chụp ảnh, quay video (micro tuỳ chọn), flash, zoom, chạm lấy nét, hẹn giờ 3/10 giây, phát lại, lưu, chia sẻ, xoá |
| 2 | Simple Barcode Scanner | `simple_barcode_scanner` | Quét 1 lần / liên tục (stream) bằng màn hình có sẵn; kiểm tra Google Play Services; không đoán loại mã |
| 3 | Mobile Scanner | `mobile_scanner` | Quét realtime, vùng quét, đèn, zoom, đổi camera, quét liên tục chống trùng, chọn mã khi ảnh có nhiều mã |
| 4 | Google's ML Kit Barcode | `google_mlkit_barcode_scanning` | Nhiều mã trong 1 ảnh, khung đánh số, đo thời gian, xoay EXIF, 9 ảnh mẫu (kể cả ảnh mờ, ảnh không có mã) |
| 5 | Document Scanner | `google_mlkit_document_scanner` + engine tích hợp | Tự dò viền, kéo 4 góc, nắn phối cảnh, 4 bộ lọc, nhiều trang (sắp xếp/xoay/xoá), PDF A4, lưu lâu dài |

### Tính năng chung

- **4 tab**: Trang chủ · Lịch sử · Tài liệu · Cài đặt.
- **Lịch sử**:
  - Tìm kiếm; lọc theo ngày, công cụ, yêu thích.
  - Chọn nhiều để xoá, vuốt để xoá có hoàn tác.
  - Xuất CSV/JSON.
- **Kho tài liệu PDF**: đổi tên, sắp xếp/xoá trang, xem trước, chia sẻ.
- **Kết quả quét an toàn**:
  - Không tự mở gì sau khi quét.
  - Liên kết phải xác nhận và chỉ nhận `http/https`.
  - Mật khẩu Wi-Fi bị che.
  - Tách trường SMS/vCard.
- **Chế độ báo cáo** (Cài đặt):
  - 5 chủ đề × 14 mục, code trích nguyên văn từ mã nguồn.
  - Bảng so sánh, 36 câu hỏi vấn đáp, bộ mã mẫu offline.
  - **Kiểm tra khả năng demo** ngay trên máy.
- Giao diện Material 3 **Sáng / Tối / Tự động**, font Be Vietnam Pro.

## Ảnh chụp màn hình

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/03_home_light.png" width="190" alt="Trang chủ giao diện sáng"><br>Trang chủ – Sáng</td>
    <td align="center"><img src="docs/screenshots/04_home_dark.png" width="190" alt="Trang chủ giao diện tối"><br>Trang chủ – Tối</td>
    <td align="center"><img src="docs/screenshots/12_history.png" width="190" alt="Lịch sử quét có tìm kiếm và bộ lọc, mã Wi-Fi chỉ hiện tên mạng"><br>Lịch sử</td>
    <td align="center"><img src="docs/screenshots/13_documents.png" width="190" alt="Tab Tài liệu"><br>Tài liệu</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/05_camera.png" width="190" alt="Màn hình Camera"><br>1. Camera</td>
    <td align="center"><img src="docs/screenshots/06_simple_scanner.png" width="190" alt="Simple Barcode Scanner: chọn loại mã, camera; cảnh báo khi máy thiếu Play Services"><br>2. Simple Barcode Scanner</td>
    <td align="center"><img src="docs/screenshots/21_mobile_multi.png" width="190" alt="Mobile Scanner: ảnh có 4 mã, chọn mã muốn xem"><br>3. Mobile Scanner</td>
    <td align="center"><img src="docs/screenshots/09_mlkit_multi.png" width="190" alt="ML Kit nhận diện nhiều mã, khung đánh số"><br>4. ML Kit Barcode</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/10_doc_crop.png" width="190" alt="Căn chỉnh 4 góc tài liệu"><br>5. Căn 4 góc</td>
    <td align="center"><img src="docs/screenshots/11_doc_result.png" width="190" alt="Chọn bộ lọc sau khi nắn thẳng"><br>5. Bộ lọc</td>
    <td align="center"><img src="docs/screenshots/16_doc_detail.png" width="190" alt="Chi tiết tài liệu 2 trang"><br>5. Chi tiết tài liệu</td>
    <td align="center"><img src="docs/screenshots/17_result_wifi.png" width="190" alt="Kết quả Wi-Fi, mật khẩu bị che"><br>Kết quả Wi-Fi</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/18_presentation.png" width="190" alt="Chế độ báo cáo"><br>Chế độ báo cáo</td>
    <td align="center"><img src="docs/screenshots/19_topic_report.png" width="190" alt="Báo cáo 14 mục của một chủ đề"><br>Báo cáo chủ đề</td>
    <td align="center"><img src="docs/screenshots/15_demo_check.png" width="190" alt="Kiểm tra khả năng demo"><br>Kiểm tra demo</td>
    <td align="center"><img src="docs/screenshots/07_simple_scanner_web.png" width="190" alt="Simple Barcode Scanner bản Web"><br>2. Bản Web</td>
  </tr>
</table>

APK, video demo (8 phút 24 giây, có cả app BlueScan Pro) và slide thuyết trình (PPTX/PDF) nằm trong [Release v2.0.0](https://github.com/Terence-0310/scan-studio/releases/tag/v2.0.0).

## Chạy nhanh trên Windows

| Script | Việc làm |
| --- | --- |
| `CHECK_ENVIRONMENT.bat` | Kiểm tra Flutter, Java, Android SDK, AVD, thiết bị (chỉ đọc, không sửa gì) |
| `CHAY_APP_ANDROID.bat` | Chọn thiết bị / khởi động AVD có sẵn rồi `flutter run` |
| `CAI_APK_NHANH.bat` | Cài `ScanStudio.apk` có sẵn bằng adb rồi mở app |
| `CHAY_WEB_SIMPLE_SCANNER.bat` | Bản web của đề tài 2 trên Chrome (webcam) |
| `BUILD_RELEASE.bat` | analyze → test → build APK release → `ScanStudio.apk` |

Script tự dò thư mục repo và tự tạo ổ ảo khi đường dẫn có dấu tiếng Việt hoặc khoảng trắng. Script không tạo hay sửa AVD.

## Chạy bằng dòng lệnh

Yêu cầu: Flutter 3.50+ (Dart 3.14+), JDK 21, Android SDK (minSdk 24, compileSdk 37).

```bash
cd scan_studio
flutter pub get
flutter run                                                   # emulator / điện thoại
flutter test                                                  # 147 test trên máy tính
flutter test integration_test/app_test.dart -d emulator-5554  # 4 test trên thiết bị
flutter build apk --release
```

Bản web của Simple Barcode Scanner: `cd simple_scanner_web && flutter run -d chrome`.

App BlueScan Pro (simple_barcode_scanner, phần của thành viên NguyenThanhDat2059): `cd bluescan_pro && flutter run`. Xem [bluescan_pro/README.md](bluescan_pro/README.md).

> `simple_barcode_scanner` (Android) và ML Kit Document Scanner cần module tải qua Google Play. Trên emulator image *Google APIs* (không có Play Store), app phát hiện điều này, giải thích lý do và gợi ý engine khác (ghi rõ là engine khác). App không bao giờ tự thay engine. Chi tiết: [docs/KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md).

## Kiến trúc

```text
scan_studio/lib/
  core/          hằng số, theme Material 3, ContentParser, định dạng, lỗi
  models/        ScanRecord, ScanDocument, DocumentPage, Feature (bất biến)
  repositories/  AppDatabase (SQLite + migration), ScanRepository, DocumentRepository
  controllers/   HistoryController, DocumentsController (ValueNotifier)
  services/      AppServices, DocProcessing (Isolate), Export, Platform (MethodChannel), Diagnostics
  screens/       mỗi tính năng một thư mục: camera/, mlkit/, documents/, presentation/...
  widgets/       component dùng chung
scan_studio/test/              147 test (unit, repository, migration, widget...)
scan_studio/integration_test/  test chạy trên emulator
simple_scanner_web/            bản web của đề tài 2
bluescan_pro/                  app BlueScan Pro của thành viên (simple_barcode_scanner)
docs/                          tài liệu dự án (bên dưới)
tools/                         phần dùng chung của các script .bat
```

## Tài liệu

| Tài liệu | Nội dung |
| --- | --- |
| [BAO_CAO_GIUA_KY.md](docs/BAO_CAO_GIUA_KY.md) | Báo cáo giữa kỳ: phân tích, use case, hoạt động, tuần tự, lớp, ER, 5 chủ đề × 14 mục |
| [SLIDE_CONTENT.md](docs/SLIDE_CONTENT.md) | Nội dung 15 slide giới thiệu sản phẩm + lời nói |
| [DEMO_SCRIPT.md](docs/DEMO_SCRIPT.md) | Kịch bản demo 7 phút + phương án dự phòng |
| [CAU_HOI_VAN_DAP.md](docs/CAU_HOI_VAN_DAP.md) | 36 câu hỏi vấn đáp có đáp án |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | Kiến trúc, vòng đời camera, nguyên tắc bảo mật |
| [DATABASE.md](docs/DATABASE.md) | Schema SQLite, chỉ mục, migration idempotent |
| [FEATURE_COMPARISON.md](docs/FEATURE_COMPARISON.md) | So sánh 3 package quét mã; so sánh bản 1.0 → 2.0 |
| [TEST_REPORT.md](docs/TEST_REPORT.md) | Kết quả test tự động + 26 test thủ công + lỗi đã sửa |
| [SETUP.md](docs/SETUP.md) | Cài đặt, script, emulator, CI, xử lý sự cố |
| [AUDIT.md](docs/AUDIT.md) | Audit bản 1.0 trước khi nâng cấp |
| [KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md) | Giới hạn đã biết |
| [CHANGELOG.md](docs/CHANGELOG.md) | Nhật ký thay đổi |
| [FINAL_AUDIT_REPORT.md](docs/FINAL_AUDIT_REPORT.md) | Báo cáo rà soát cuối: số liệu trước/sau, lỗi đã sửa, kết quả demo |

## CI

Mỗi lần push lên `main` hoặc mở pull request, GitHub Actions chạy:
- `flutter analyze` + `flutter test` cho app.
- `analyze` + build web cho bản web.
- `analyze` + `test` + build APK debug cho app BlueScan Pro.
- Build APK release.

APK nằm trong mục *Artifacts* của lần chạy. Push tag `v*` thì APK được gắn vào Release cùng tên.

## Giấy phép

Mã nguồn phát hành theo giấy phép [MIT](LICENSE). Các thành phần bên thứ ba giữ giấy phép gốc của chúng.

## Ghi nhận

- Giao diện splash và onboarding dựa trên [Flutter-Splash-Screen-Animation](https://github.com/afgprogrammer/Flutter-Splash-Screen-Animation) và [Flutter-App-Intro-With-Indicator](https://github.com/afgprogrammer/Flutter-App-Intro-With-Indicator) của afgprogrammer (Apache-2.0, xem `scan_studio/assets/LICENSE-afgprogrammer.txt`).
- Font [Be Vietnam Pro](https://fonts.google.com/specimen/Be+Vietnam+Pro) (SIL Open Font License, xem `scan_studio/assets/fonts/OFL.txt`).
