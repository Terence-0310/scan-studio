# Hướng dẫn demo nhanh – Scan Studio 2.0

Bản đầy đủ: [docs/DEMO_SCRIPT.md](docs/DEMO_SCRIPT.md). Trang này là bản tóm tắt để in ra mang theo.

## Trước giờ báo cáo

1. Nhấp đúp `CHECK_ENVIRONMENT.bat`: mọi dòng bắt buộc phải `[OK]`.
2. Mở emulator (hoặc cắm điện thoại) rồi nhấp đúp `CAI_APK_NHANH.bat`.
3. Trong app: **Cài đặt → Kiểm tra khả năng demo**. Mục **Lưu ý** / **Chưa KT** là phần cần giải thích hoặc demo bằng tay.
4. Mở sẵn bản web chủ đề 2: `CHAY_WEB_SIMPLE_SCANNER.bat`.

## Thứ tự demo (ưu tiên từ trên xuống)

| # | Màn hình | Điểm cần cho thấy |
| --- | --- | --- |
| 1 | ML Kit Barcode → ảnh mẫu "Nhiều mã", "Wi-Fi", "Không có mã" | Khung đánh số, thời gian xử lý; mật khẩu Wi-Fi bị che; ảnh không mã thì báo thật |
| 2 | Quét nhanh (Mobile Scanner) → Thư viện → ảnh nhiều mã | Chọn mã; mở liên kết phải xác nhận |
| 3 | Document Scanner (engine Tích hợp) | Dò 4 góc, bộ lọc, 2 trang, đặt tên, xem PDF, tab Tài liệu |
| 4 | Camera | Hẹn giờ, chạm lấy nét, VIDEO (micro tuỳ chọn), phát lại |
| 5 | Simple Barcode Scanner | Cảnh báo khi máy thiếu Play Services; demo bản web nếu máy không có Play Store |
| 6 | Lịch sử | Tìm kiếm, lọc, chọn nhiều, xuất CSV |
| 7 | Cài đặt → Chế độ báo cáo | 14 mục mỗi chủ đề, bảng so sánh, câu hỏi vấn đáp |
| 8 | App BlueScan Pro (`bluescan_pro/`, phần của thành viên) | Mở trình quét simple_barcode_scanner; nhập tay mã vạch → tra tên sản phẩm (cần mạng), liên kết, QR thanh toán; lịch sử lọc/tìm, thống kê |

## Lưu ý kỹ thuật nên nói

- Emulator image **Google APIs** không có Play Store thật (gói `com.android.vending` chỉ là LicenseChecker). Vì vậy:
  - Simple Barcode Scanner (Android) mở camera nhưng không nhận diện được.
  - ML Kit Document Scanner không mở được.
  - App phát hiện và báo rõ; không âm thầm thay engine.
- `mobile_scanner` và `google_mlkit_barcode_scanning` có model đóng gói trong app nên chạy được offline trên mọi máy.
- Dữ liệu nằm trong SQLite (`scan_studio.db`). Bản 1.0 lưu lịch sử bằng SharedPreferences; khi mở bản 2.0 lần đầu, lịch sử được tự chuyển sang SQLite một lần (chạy lại không nhân đôi).
- Đường dẫn có dấu tiếng Việt làm Gradle lỗi → các script `.bat` tự tạo ổ ảo.
