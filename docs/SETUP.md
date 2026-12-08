# Cài đặt & chạy Scan Studio 2.0

## 1. Yêu cầu

| Công cụ | Phiên bản đã kiểm tra | Ghi chú |
| --- | --- | --- |
| Flutter | 3.50.1 (Dart 3.14) | `flutter --version` |
| JDK | Temurin 21 | Lint của Android Gradle Plugin cần Java 21 |
| Android SDK | compileSdk 37, minSdk 24 | Cài qua Android Studio |
| Thiết bị | Emulator API 36 hoặc điện thoại Android 7.0+ | Nên có Google Play để dùng đủ 5 engine |
| Chrome | bất kỳ bản mới | Chỉ cần cho bản web của chủ đề 2 |

Kiểm tra nhanh: nhấp đúp **`CHECK_ENVIRONMENT.bat`**. Script chỉ đọc thông tin, không cài hay sửa gì. Dòng `[THIẾU]` là thiếu công cụ bắt buộc.

## 2. Các script Windows (thư mục gốc repo)

| Script | Việc làm |
| --- | --- |
| `CHECK_ENVIRONMENT.bat` | Kiểm tra Flutter, Dart, Java, Android SDK, adb, emulator, danh sách AVD, thiết bị, mã nguồn, APK |
| `CHAY_APP_ANDROID.bat` | Chọn thiết bị (hoặc khởi động AVD **có sẵn**), `flutter pub get`, `flutter run` |
| `CAI_APK_NHANH.bat` | Cài `ScanStudio.apk` có sẵn bằng adb rồi mở app (không cần Flutter) |
| `CHAY_WEB_SIMPLE_SCANNER.bat` | Chạy bản web chủ đề 2 trên Chrome, cổng 8765 |
| `BUILD_RELEASE.bat` | `pub get` → `analyze` → `test` → `build apk --release`. Bước nào lỗi thì dừng. Kết quả chép ra `ScanStudio.apk` kèm SHA-256 |

Điểm chung của các script (logic dùng chung nằm trong `tools/_env.bat`, `tools/_pick_device.bat`):
- **Tự dò thư mục repo** theo vị trí file `.bat`. Copy repo sang ổ hay thư mục khác vẫn chạy.
- **Đường dẫn có dấu tiếng Việt / khoảng trắng.** Gradle và CMake lỗi với đường dẫn như `D:\Hutech\Thiết bị di động\...`, nên script tạo ổ ảo (`subst`) bằng chữ cái **còn trống** (S, R, Q, P, W, X, Y, Z). Ổ ảo do chính script tạo sẽ được gỡ khi script kết thúc. Nếu đã có ổ ảo trỏ đúng repo thì dùng lại.
- **Không tạo, sửa hay xoá AVD.** Chỉ liệt kê AVD có sẵn để chọn. Chưa có AVD thì hướng dẫn tạo trong Android Studio.
- Mọi thông báo lỗi bằng tiếng Việt. Script đặt `chcp 65001` để hiển thị đúng dấu.
- `CAI_APK_NHANH.bat` **không** cấp sẵn quyền (`-g`). App tự hỏi quyền khi cần, đúng như trải nghiệm thật.

## 3. Chạy bằng dòng lệnh

```bash
cd scan_studio
flutter pub get
flutter run                                   # debug
flutter test                                  # unit + widget test (chạy trên máy tính)
flutter test integration_test/app_test.dart -d emulator-5554   # chạy trên thiết bị
flutter build apk --release
```

Bản release lược bỏ icon không dùng (tree-shaking), APK khoảng 75 MB do kèm model ML Kit on-device.

Nếu đường dẫn có dấu, tạo ổ ảo thủ công:

```bat
subst S: "D:\Hutech\Thiết bị di động\DAGK"
cd /d S:\scan_studio
```

## 4. Emulator

- Emulator image **Google APIs** (không có Play Store) **không tải được module tuỳ chọn** của Google Play Services:
  - `simple_barcode_scanner` mở được camera nhưng không nhận diện. App phát hiện điều này và hiện trạng thái engine.
  - `google_mlkit_document_scanner` không mở được. App tự chọn engine tích hợp.
- Muốn chạy đủ cả 5 engine của Google: dùng điện thoại thật có Play Store, hoặc AVD image **Google Play** đã đăng nhập.
- Camera của emulator: AVD `HUTECH_Pixel_API36` đặt camera sau là webcam laptop (`hw.camera.back = webcam0`). Mở emulator bình thường (Android Studio → Device Manager) là quét QR bằng webcam được.
  - Nếu camera chỉ hiện cảnh 3D giả lập, emulator đang chạy với `-camera-back emulated`: tắt emulator rồi mở lại không kèm cờ này, hoặc chạy `emulator -avd HUTECH_Pixel_API36 -camera-back webcam0`.
  - Kiểm tra webcam có được nhận: `emulator -webcam-list`. Đóng các app khác đang dùng webcam (Zoom, Teams, Camera...) trước khi mở emulator.
- Ảnh mẫu để quét nằm trong app: **Cài đặt → Bộ mã mẫu offline**, và chip "Ảnh mẫu" ở màn hình ML Kit.

## 5. Bản web (chủ đề 2)

```bash
cd simple_scanner_web
flutter run -d chrome --web-port 8765
flutter build web --release      # CI cũng build bước này
```

## 6. CI (GitHub Actions)

Workflow `.github/workflows/ci.yml`:
- Chạy khi push `main`, khi có pull request vào `main`, khi push tag `v*`, hoặc chạy tay (`workflow_dispatch`).
- 3 job:
  - `analyze + test` cho app.
  - `analyze + build web` cho bản web.
  - Build APK release (Java 21), APK nằm trong *Artifacts*.
- Tag `v*` gắn APK vào Release cùng tên.

## 7. Xử lý sự cố thường gặp

| Hiện tượng | Nguyên nhân / cách xử lý |
| --- | --- |
| Gradle báo lỗi đường dẫn, `Could not resolve ... Thi?t b?` | Đường dẫn có dấu → dùng script `.bat` hoặc `subst` |
| Lint crash `NoSuchMethodError: List.removeLast` | Đang dùng JDK 17 → chuyển JDK 21 |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Trên máy có bản cài từ nơi khác (khác chữ ký) → gỡ bản cũ |
| Simple Barcode Scanner không nhận mã trên emulator | Thiếu Play Store (xem mục 4). Dùng bản web hoặc máy thật |
| `flutter build web` báo `Failed to open output file 'D:\...\Thi?t b?...'` | Bước rút gọn font icon tự quy đổi ổ ảo về đường dẫn thật có dấu. Chép `simple_scanner_web` sang thư mục không dấu rồi build, hoặc thêm `--no-tree-shake-icons`. `flutter run -d chrome` không bị ảnh hưởng |
| App báo "Không mở được dữ liệu ứng dụng" | Bộ nhớ đầy hoặc file DB hỏng. Giải phóng bộ nhớ rồi mở lại; màn hình hiện chi tiết lỗi |
