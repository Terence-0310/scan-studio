# Báo cáo rà soát cuối – Scan Studio 2.0

Ngày rà soát: 08/12/2026 · Nhánh: `feature/scan-studio-v2-midterm`.

Môi trường:
- Flutter 3.50.1 / Dart 3.14, JDK 21, Windows 11.
- Emulator `HUTECH_Pixel_API36` (Android 16, Google APIs, **không có Play Store**), camera giả lập.

Mọi số liệu dưới đây đều đo thật trong lần rà soát này. Mục nào không đo được thì ghi **BLOCKED** hoặc **NOT VERIFIED**.

---

## A. Số liệu trước / sau

| Chỉ số | Trước rà soát (commit 8591a40) | Sau rà soát |
| --- | --- | --- |
| File Dart trong `lib/` | 44 | 44 |
| Số dòng `lib/` | 12 262 | 12 141 |
| Số dòng `lib/` + `test/` + `integration_test/` | 13 692 | 13 584 |
| Dependency (không tính Flutter SDK) | 20 | 19 (bỏ `cupertino_icons`) |
| Số dòng `pubspec.yaml` | 137 | 70 (bỏ comment mẫu) |
| `flutter analyze` | No issues | No issues |
| Test tự động trên máy tính | 146 đạt | **147 đạt** (thêm test chống CSV injection) |
| Integration test trên emulator | 4 đạt | 4 đạt |
| Độ phủ dòng (`flutter test --coverage`) | không đo | 47,2 % (2 132 / 4 515 dòng) |
| APK release | 79 319 300 byte | 79 301 762 byte (75,6 MB) |
| Thời gian build release | — | 184 s sau `flutter clean`; 81 s build lại |
| Thời gian build debug sau `flutter clean` | — | 146 s |
| Khởi động nguội (release, `am start -W`) | — | 2 876 ms |
| ML Kit nhận diện ảnh mẫu (release) | — | 159–205 ms/ảnh |
| `dart format` | 4 file chưa chuẩn | 0 file cần sửa |

Số dòng `lib/` giảm 121 dòng. Phần sửa lỗi (khoá chống bấm đúp, xử lý lỗi, xoá file tạm) thêm code, nhưng phần dọn code chết và bỏ chú thích giao diện (mục B5) bớt nhiều hơn.

SHA-256 của `ScanStudio.apk` cuối: `dc6bb4c504e385ce15607636079e04e1b9dabff44c072c6392c3b791323e2a25`.

---

## B. Danh sách thay đổi

### B1. Lỗi đã sửa (phát hiện khi rà code và demo)

| # | Màn hình | Lỗi | Cách sửa |
| --- | --- | --- | --- |
| 1 | Camera | Bấm đúp nút chụp có thể chụp 2 ảnh; ở chế độ video có thể vừa bắt đầu vừa dừng quay | Khoá `_shooting` trong `try/finally` cho cả ảnh và video |
| 2 | Chi tiết tài liệu | Xoá thất bại vẫn báo "Đã xoá tài liệu" và đóng màn hình | `_run` trả về `bool`; chỉ đóng và báo khi xoá thành công |
| 3 | Chi tiết tài liệu | Lưu thứ tự trang lỗi thì giao diện lệch với DB | Lỗi → tải lại thứ tự từ DB |
| 4 | Cắt tài liệu | Xoay/lọc/lưu ném lỗi thì vòng quay chạy mãi | Helper `_run`: bật busy, bắt lỗi, báo "Xử lý ảnh thất bại", tắt busy |
| 5 | Quét tài liệu | File tạm `page_*`, `rot_*` còn lại sau khi xoá trang, xoay, huỷ phiên | `_deleteTempFiles`; xoay ảnh trên bộ nhớ (`rotatePrepared`) |
| 6 | ML Kit | Ảnh chuẩn hoá `mlkit_*` còn lại sau khi rời màn hình | Xoá trong `dispose()` (đã kiểm trên bản debug bằng `run-as`) |
| 7 | Mobile Scanner | Bảng chọn mã (ảnh nhiều mã) hiện nguyên chuỗi Wi-Fi gồm mật khẩu | Dùng `ContentParser.preview` (mật khẩu ẩn) |
| 8 | ML Kit | Bấm ảnh mẫu liên tục chạy nhiều lần xử lý chồng nhau | Chặn khi đang bận; bắt lỗi khi tải ảnh mẫu |
| 9 | Simple / Mobile Scanner / ML Kit | Thông báo lỗi hiện `toString()` kỹ thuật | Dùng chung `describeError` |

### B2. Bảo mật
- **CSV injection**: nội dung mã QR do người khác tạo có thể bắt đầu bằng `=`, `+`, `-` hoặc `@`. Khi mở bằng Excel, những ô này chạy như công thức. Ô như vậy giờ được thêm dấu `'` phía trước, kèm 1 test mới.
- Bỏ `android.permission.INTERNET` khỏi manifest của app. Lưu ý: APK cuối vẫn có quyền này do thư viện tự gộp vào (xem mục D).
- Quét bí mật trong các file được git theo dõi (`.env`, keystore, `google-services`, API key, token, private key): **không tìm thấy**.

### B3. Dọn dẹp, không đổi hành vi
- Bỏ dependency `cupertino_icons` (không dùng) và comment mẫu trong `pubspec.yaml`.
- Bỏ code chết:
  - `AppServices.documentsRepo` và `AppServices.isReady`;
  - `DocumentRepository.pdfExists`;
  - nhánh thử lại khi lỗi audio trong camera (không bao giờ chạy tới).
- Engine Google của Document Scanner chỉ yêu cầu `DocumentFormat.jpeg`. App vẫn tự dựng PDF A4 từ ảnh trang như trước; file PDF do ML Kit trả về chưa từng được dùng.
- `DocProcessing`:
  - Gom 3 đoạn thu nhỏ ảnh trùng nhau vào `_fit`.
  - Thêm `_decode` báo lỗi rõ ràng khi ảnh hỏng.
  - Hằng `DocFilterX.mlKit` thay cho chuỗi `'mlkit'` viết tay.
- Màn hình quét tài liệu khi chưa có trang chỉ hiện 1 nút chính "Quét tài liệu"; nút "Thêm trang" chỉ hiện khi đã có trang.

### B4. Đồng bộ tài liệu
- Số test 146 → 147 (78 unit/repository + 69 widget). Đã cập nhật trong:
  - README, TEST_REPORT, DEMO_SCRIPT, FEATURE_COMPARISON, BAO_CAO_GIUA_KY;
  - slide web, SLIDE_CONTENT, PPTX/PDF.
- Đoạn code Document Scanner trong báo cáo, slide và `report_content.dart` khớp code mới (`report_content_test` kiểm tra).
- CHANGELOG có mục "Rà soát cuối". KNOWN_LIMITATIONS có thêm mục "Quyền và file tạm".

### B5. Giao diện gọn như app thật + camera laptop
- Bỏ các chú thích không cần thiết:
  - chữ dưới nút icon ở màn quét mã (chuyển vào tooltip + nhãn trình đọc màn hình);
  - nhãn "ĐỀ TÀI N", tiêu đề "Đề tài N", chip tên package trên banner;
  - emoji ở lời chào, dòng "Chủ đề 10" ở splash;
  - ghi chú kỹ thuật ("ngưỡng Otsu", "on-device", "gọi 1 hàm", "nút flash nằm trên màn hình quét của package").
- Thông tin đề tài và package **vẫn còn** ở nút ⓘ, Chế độ báo cáo và Cài đặt để phục vụ chấm điểm.
- Mô tả 5 công cụ viết lại theo lời người dùng. Tuỳ chọn giao diện "Hệ thống" đổi thành "Tự động".
- 2 test dùng tiêu đề mục cũ làm dấu hiệu nhận ra Trang chủ được đổi sang tiêu đề mới "Công cụ"; hành vi được kiểm không đổi.
- Camera laptop: AVD đã đặt `hw.camera.back = webcam0`, nhưng lúc rà soát emulator được mở với `-camera-back emulated` nên chỉ thấy cảnh giả lập. Mở lại với webcam:
  - camera mở được, preview chạy trực tiếp (2 lần chụp cách 2 giây khác nhau, chỉ đo số liệu, không xem hay lưu hình);
  - Mobile Scanner mở được; nút đèn tự vô hiệu vì webcam không có đèn.
  - Quét QR thật bằng webcam: **NOT VERIFIED** (cần người cầm mã QR trước webcam).
- Chụp lại toàn bộ ảnh README (20 ảnh) và 13 ảnh trong slide theo giao diện mới; quay lại video demo `ScanStudio_Demo.mp4`.
  - Lúc chụp và quay, emulator dùng **camera giả lập** (cảnh 3D) chứ không dùng webcam; đồng hồ đặt 14:30, thanh trạng thái ở chế độ demo.
  - Quyền camera/micro/ảnh được cấp bằng `pm grant` chỉ để quay video; luồng xin quyền đã được kiểm riêng bằng tay (mục C).
- Khi chụp ảnh phát hiện thêm: nút "Thêm trang" ở màn quét tài liệu bị cắt chữ ("Thêm t…"). Đã chia đều 2 nút và đổi nhãn nút lưu thành "Lưu tài liệu".
- Nhãn chế độ quét tài liệu "Engine tích hợp" đổi thành "Tích hợp" (khớp nút chọn); dòng "Engine" trong chi tiết tài liệu đổi thành "Chế độ quét".

---

## C. Chất lượng theo từng công nghệ (demo trên emulator, bản release)

| # | Công nghệ | Đã kiểm | Kết quả |
| --- | --- | --- | --- |
| 1 | `camera` | Chụp ảnh; bấm đúp → đúng 1 ảnh | **PASS** |
| | | Quay video: xin quyền micro 1 lần, đồng hồ 00:07, dừng → thư viện "Đã chụp (2)", phát lại được | **PASS** |
| | | Từ chối quyền camera → thông báo + "Thử lại", không lặp hộp thoại; cho phép → camera mở | **PASS** |
| | | Đưa app xuống nền rồi mở lại → preview hoạt động, logcat không có lỗi camera | **PASS** |
| | | Camera thật, đèn flash thật | **NOT VERIFIED** (emulator) |
| 2 | `simple_barcode_scanner` | Thẻ tình trạng báo đúng "không có Play Store"; mở màn hình quét của package; Huỷ → quay về, không tạo kết quả giả | **PASS** |
| | | Nhận diện mã | **BLOCKED** (cần Google Play Services) |
| 3 | `mobile_scanner` | Ảnh thư viện 4 mã → bảng chọn đủ 4 mã; chọn EAN-13 → kết quả; "Tra cứu sản phẩm" hỏi xác nhận trước khi gửi ra Google | **PASS** |
| | | Ảnh Wi-Fi → kết quả ẩn mật khẩu | **PASS** |
| | | Quét bằng camera, chế độ liên tục | **NOT VERIFIED** (camera giả lập không có mã QR) |
| 4 | `google_mlkit_barcode_scanning` | Nhiều mã: 4 mã / 202 ms · Không có mã: thông báo / 205 ms · Wi-Fi: 1 mã / 159–161 ms, mật khẩu ẩn · Ảnh mờ: 1 mã / 184 ms | **PASS** |
| | | Chế độ máy bay: SMS nhận diện được (model on-device) | **PASS** |
| | | File tạm bị xoá khi đổi ảnh và khi rời màn hình (bản debug, `run-as`) | **PASS** |
| 5 | `google_mlkit_document_scanner` + engine tích hợp | Ảnh mẫu → cắt 4 góc, xoay 4 lần về như cũ, đổi bộ lọc liên tục ổn định | **PASS** |
| | | Lưu 2 trang (308 KB), kéo đổi thứ tự, xem PDF đúng thứ tự, xoá trang còn 1 (198 KB) | **PASS** |
| | | Không còn file `page_*` / `rot_*` trong cache | **PASS** |
| | | Engine Google | **BLOCKED** (cần Play Store) |

Kiểm thử chung:

| Mục | Kết quả |
| --- | --- |
| Khởi động, 4 tab, chuyển Sáng/Tối | **PASS** |
| Lịch sử: tìm "8935" → 2 kết quả; lọc Yêu thích → 1; xoá có hộp xác nhận → còn 1 | **PASS** |
| Force-stop rồi mở lại: còn 8 bản ghi, mục yêu thích còn nguyên (SQLite) | **PASS** |
| Mật khẩu Wi-Fi ẩn trong danh sách lịch sử | **PASS** |
| Xoay màn hình | Không áp dụng (app khoá dọc `portraitUp`) |
| `flutter analyze` / 147 test / 4 integration test | **PASS** |
| Web `simple_scanner_web`: `flutter analyze` | **PASS** |
| Web build | **PASS** với `--no-tree-shake-icons`; build thường lỗi rút gọn font do đường dẫn có dấu (đã ghi trong TEST_REPORT mục 5) |
| Chạy web trên trình duyệt với webcam | **NOT VERIFIED** |
| File ảnh hỏng | Có xử lý trong code (`_decode` → `FormatException` → thông báo); **NOT VERIFIED trên thiết bị** |

---

## D. Vấn đề còn lại

1. **Quyền `INTERNET` vẫn có trong APK.** Thư viện tự gộp vào lúc build, cùng `ACCESS_NETWORK_STATE` và `WAKE_LOCK`. App không chủ động gửi dữ liệu; chỉ mở trình duyệt / Google Search khi người dùng xác nhận. Muốn bỏ hẳn phải thêm `tools:node="remove"` trong manifest và kiểm lại từng thư viện; chưa làm vì có thể ảnh hưởng ML Kit tải model.
2. **Ảnh/video camera nằm trong cache** cho tới khi người dùng bấm "Lưu máy". App không xoá khi thoát để còn chia sẻ trong phiên; Android có thể tự dọn cache.
3. **Độ phủ test 47,2 %.** Phần chưa phủ chủ yếu là màn hình camera/quét cần thiết bị thật (camera, Play Services).
4. **Bộ lọc Đen trắng** làm mất các nét xám nhạt; ảnh mẫu gần như trắng sau khi lọc. Đây là hành vi của ngưỡng hoá, chưa chỉnh.
5. **Chưa kiểm trên điện thoại thật có Play Store:** chủ đề 2, engine Google của chủ đề 5, quét QR bằng camera thật.
6. **Integration test cài lại app trên emulator nên xoá dữ liệu demo cũ.** Chạy integration test **trước** khi chuẩn bị dữ liệu để demo.
7. APK 75,6 MB vì chứa model ML Kit cho 3 kiến trúc. Có thể giảm bằng `flutter build apk --split-per-abi`, nhưng chưa đổi để giữ 1 file cài cho mọi máy.

---

## E. Hướng dẫn sử dụng cuối

**Cài đặt**
- Cài `ScanStudio.apk` ở thư mục gốc lên Android 7.0+ (cho phép cài từ nguồn không xác định).
- Hoặc dùng lệnh: `adb install -r ScanStudio.apk`.

**Build lại từ mã nguồn** (Windows, đường dẫn có dấu nên dùng ổ ảo):

```bat
subst S: "D:\Hutech\Thiết bị di động\DAGK"
cd /d S:\scan_studio
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

**Kiểm thử trên emulator/thiết bị**
- Chạy `flutter test integration_test/app_test.dart -d <device-id>`.
- Lệnh này xoá dữ liệu app; chạy trước khi chuẩn bị demo.

**Thứ tự demo gợi ý** (chi tiết trong `docs/DEMO_SCRIPT.md`)
1. Trang chủ.
2. Camera: chụp, quay video, xem thư viện.
3. ML Kit với ảnh mẫu "Nhiều mã" và "Wi-Fi".
4. Mobile Scanner: chọn ảnh nhiều mã từ thư viện.
5. Document Scanner: engine tích hợp → lưu PDF → tab Tài liệu.
6. Lịch sử: tìm kiếm, lọc, xuất CSV.
7. Cài đặt → Kiểm tra khả năng demo.

**Trên máy không có Play Store**
- Chủ đề 2 và engine Google của chủ đề 5 không chạy được; app báo rõ điều này.
- Có thể demo chủ đề 2 bằng bản web: build `simple_scanner_web` với `--no-tree-shake-icons`.

**Tài liệu liên quan**
- `docs/TEST_REPORT.md`
- `docs/KNOWN_LIMITATIONS.md`
- `docs/CHANGELOG.md`
- `docs/BAO_CAO_GIUA_KY.md`
