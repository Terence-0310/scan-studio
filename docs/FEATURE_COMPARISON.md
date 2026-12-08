# So sánh tính năng – Scan Studio 2.0

## 1. Ba package quét mã vạch / QR

> Bảng dưới đây giống bảng trong app (**Cài đặt → Chế độ báo cáo → Bảng so sánh**). Nguồn: `lib/core/constants/report_content.dart`.

| Tiêu chí | Simple Barcode Scanner | Mobile Scanner | ML Kit Barcode |
| --- | --- | --- | --- |
| Cách dùng | 1 hàm, màn hình có sẵn | Widget nhúng vào UI | API xử lý ảnh |
| Realtime camera | Có (UI của package) | Có | Không (ảnh tĩnh) |
| Nhiều mã / ảnh | Không | Có | Có |
| Trả về loại mã | Không | Có | Có |
| Vị trí mã | Không | Có (corners) | Có (boundingBox) |
| Dữ liệu có cấu trúc | Không | Có | Có (Wi-Fi, vCard...) |
| Tuỳ biến giao diện | Thấp | Cao | Tự làm toàn bộ |
| Cần Play Services (Android) | Có | Không | Không |
| Nền tảng | Android, iOS, Web, Windows | Android, iOS, Web, macOS | Android, iOS |
| Phù hợp | Làm nhanh, ít tuỳ biến | Quét realtime chuyên nghiệp | Phân tích ảnh, nhiều mã |

**Khi nào chọn package nào?**
- Cần **màn hình quét có sẵn**, viết ít code, chạy được cả web → `simple_barcode_scanner`. Đổi lại phải chấp nhận ít tuỳ biến, không biết loại mã, và trên Android cần Google Play Services.
- Cần **quét realtime** trong giao diện của mình (khung quét, đèn, zoom, quét liên tục) → `mobile_scanner`.
- Cần **phân tích ảnh tĩnh**: nhiều mã trong một ảnh, toạ độ khung bao, dữ liệu có cấu trúc (Wi-Fi, vCard…) → `google_mlkit_barcode_scanning`.

## 2. Camera và quét tài liệu

| Tiêu chí | `camera` | ML Kit Document Scanner | Engine tích hợp (tự viết) |
| --- | --- | --- | --- |
| Mục đích | Chụp ảnh / quay video tự do | Quét tài liệu bằng giao diện có sẵn của Google | Quét tài liệu không cần Google Play |
| Giao diện | Tự xây (CameraPreview) | Có sẵn, không đổi được | Tự xây (kéo 4 góc) |
| Dò viền giấy | Không | Có (AI) | Có (ngưỡng Otsu + điểm cực trị) |
| Nắn phối cảnh | Không | Có | Có (`copyRectify`) |
| Bộ lọc | Không | Có | Gốc / Làm rõ / Xám / Đen trắng |
| Cần Play Services | Không | **Có** (tải module) | Không |
| Xuất PDF | Không | Có | Có (package `pdf`, khổ A4) |
| Chạy trên luồng | Native | Activity của Google | `Isolate.run` (không giật UI) |

## 3. Tính năng app: bản 1.0 → bản 2.0

| Nhóm | 1.0 | 2.0 |
| --- | --- | --- |
| Điều hướng | 3 tab | **4 tab**: Trang chủ, Lịch sử, **Tài liệu**, Cài đặt |
| Lưu trữ | SharedPreferences (JSON) | **SQLite** 3 bảng, chỉ mục, khoá ngoại, migration tự động |
| Lịch sử | Lọc theo nguồn | + Tìm kiếm, lọc ngày, yêu thích, chọn nhiều để xoá, hoàn tác, xuất CSV/JSON |
| Camera | Chụp, quay, flash, zoom | + Hẹn giờ 3/10 giây, chạm lấy nét, đồng hồ quay, micro tuỳ chọn, phát video, xoá |
| Simple Scanner | Quét 1 lần / stream | + Chặn mở 2 phiên, xử lý `onError`/`onDone`, kiểm tra Play Services, không đoán loại mã |
| Mobile Scanner | Quét 1 lần | + Quét liên tục chống trùng, chọn mã khi ảnh có nhiều mã, tạm dừng ở trang kết quả |
| ML Kit | Nhiều mã, khung bao | + Xoay EXIF, ảnh mẫu thất bại (không mã, mờ), lưu lịch sử |
| Tài liệu | Phiên tạm, PDF chia sẻ | + Lưu lâu dài, nhiều trang (sắp xếp, xoay, xoá), đặt tên, xem trước PDF, dựng lại PDF |
| Kết quả | Mở link ngay | Xác nhận link, chặn scheme lạ, che mật khẩu Wi-Fi, SMS/vCard tách trường |
| Thuyết trình | Bảng ⓘ | **Chế độ báo cáo**: 5 chủ đề × 14 mục, bảng so sánh, 36 câu vấn đáp, ảnh mẫu, kiểm tra khả năng demo |
| Kiểm thử | 41 test | 146 test tự động + 4 integration test trên thiết bị |
| Script | 3 `.bat` cố định ổ S: | 5 `.bat` tự dò đường dẫn / thiết bị |
