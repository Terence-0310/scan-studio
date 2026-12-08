# Nhật ký thay đổi

Định dạng theo [Keep a Changelog](https://keepachangelog.com/vi/1.1.0/), đánh số phiên bản theo [SemVer](https://semver.org/lang/vi/).

## [2.0.0] – 2026-12-09

Bản phát hành 2.0 gồm phần rà soát cuối (mục này) và phần nâng cấp build 2 (mục kế tiếp). Chi tiết và số liệu: [FINAL_AUDIT_REPORT.md](FINAL_AUDIT_REPORT.md).

### Sửa lỗi
- Camera: bấm đúp nút chụp/quay chỉ tạo 1 thao tác (khoá `_shooting` cho cả ảnh và video).
- Tài liệu: xoá tài liệu thất bại không còn báo "Đã xoá"; sắp xếp trang lỗi thì tải lại thứ tự từ DB.
- Quét tài liệu: xoay/lọc/lưu bị lỗi thì báo lỗi thay vì treo vòng quay; chặn bấm liên tục khi đang xử lý.
- Xoá file tạm: trang bị xoá/xoay, phiên bị huỷ, ảnh chuẩn hoá của ML Kit khi rời màn hình.
- Mobile Scanner: bảng chọn mã (ảnh nhiều mã) dùng bản xem trước nên không lộ mật khẩu Wi-Fi.
- Thông báo lỗi dùng `describeError` thống nhất ở Simple/Mobile Scanner/ML Kit.

### Bảo mật
- Xuất CSV: ô bắt đầu bằng `= + - @` được thêm dấu `'` để Excel không chạy như công thức (CSV injection). Thêm 1 test.
- Bỏ quyền `INTERNET` khai báo trong manifest của app (một số thư viện vẫn tự gộp quyền này, xem KNOWN_LIMITATIONS).

### Giao diện gọn như app thật
- Bỏ chữ dưới các nút icon trên màn quét mã (Thư viện / Đèn / Đổi camera); tên nút chuyển vào tooltip và nhãn trình đọc màn hình.
- Bỏ nhãn "ĐỀ TÀI N", tiêu đề "Đề tài N", chip tên package trên banner, emoji ở lời chào, dòng "Chủ đề 10" ở splash.
  - Thông tin đề tài/package vẫn có ở nút ⓘ, Chế độ báo cáo và Cài đặt.
- Camera không còn tiêu đề (như app camera chuẩn); màn quét mã có tiêu đề "Quét mã".
- Mô tả công cụ viết theo lời người dùng; bỏ các ghi chú kỹ thuật ("ngưỡng Otsu", "on-device", "gọi 1 hàm"...).
- Cảnh báo thiếu Play Store chỉ hiện khi có vấn đề, viết ngắn gọn.
- Tuỳ chọn giao diện "Hệ thống" đổi thành "Tự động" (không bị rớt dòng).
- Quét tài liệu: nút "Thêm trang" không còn bị cắt chữ; bỏ dòng hướng dẫn kéo-thả; nhãn "Engine tích hợp" → "Tích hợp".
- Chụp lại ảnh README/slide và quay lại video demo theo giao diện mới.

### Dọn dẹp
- Bỏ dependency `cupertino_icons` không dùng; bỏ comment mẫu trong `pubspec.yaml`.
- Bỏ code chết: `documentsRepo`, `isReady`, `pdfExists`, nhánh thử lại lỗi audio không bao giờ chạy.
- Engine Google chỉ yêu cầu JPEG (app tự dựng PDF A4), bỏ yêu cầu PDF thừa.
- `DocProcessing`: gom 3 đoạn resize trùng lặp vào `_fit`, xoay ảnh trực tiếp trên bộ nhớ (không ghi file tạm).

## Nâng cấp 2.0 – 2026-12-08 (build 2)

### Thêm mới
- **SQLite** (`sqflite`) với 3 bảng `scan_records`, `documents`, `document_pages`, có chỉ mục, khoá ngoại và migration theo phiên bản.
- Tự chuyển lịch sử bản 1.0 từ SharedPreferences sang SQLite:
  - Idempotent: chạy lại nhiều lần không sinh bản trùng.
  - Dữ liệu cũ chỉ bị xoá sau khi đã xác minh chuyển đủ.
- Tab **Tài liệu**:
  - Danh sách tài liệu đã lưu; xem chi tiết, đổi tên, xem trước PDF, chia sẻ, xoá.
  - Sắp xếp và xoá trang; dựng lại PDF khi file bị mất.
- Lịch sử:
  - Tìm kiếm, lọc theo khoảng ngày, theo công cụ và mục yêu thích.
  - Chọn nhiều để xoá; vuốt để xoá có hoàn tác.
  - Xuất danh sách đang lọc ra CSV/JSON.
- Camera:
  - Hẹn giờ chụp 3/10 giây, chạm để lấy nét / đo sáng, đồng hồ quay video.
  - Bật/tắt micro khi quay.
  - Phát lại video, xoá ảnh/video trong thư viện phiên.
- Mobile Scanner:
  - Chế độ quét liên tục có chống trùng 3 giây.
  - Cho chọn mã khi ảnh thư viện chứa nhiều mã; tạm dừng camera ở trang kết quả.
- Simple Barcode Scanner: kiểm tra Google Play Services qua MethodChannel và hiện trạng thái engine.
- ML Kit: ảnh mẫu `no_code`, `qr_blurry`, `qr_phone`, `qr_sms`; xoay ảnh theo EXIF trước khi nhận diện.
- Document Scanner:
  - Phiên nhiều trang (sắp xếp, xoay, xoá), đặt tên khi lưu.
  - Khi không có Play Store, tự chọn engine tích hợp.
- Màn hình kết quả: tách trường SMS, vCard/MECARD; nút yêu thích và xoá.
- **Chế độ báo cáo** (Cài đặt):
  - 5 chủ đề × 14 mục; code mẫu trích nguyên văn từ nguồn và được test kiểm tra.
  - Bảng so sánh, 36 câu hỏi vấn đáp, ảnh mẫu offline.
  - **Kiểm tra khả năng demo**.
- Script `CHECK_ENVIRONMENT.bat`, `BUILD_RELEASE.bat`; logic dùng chung trong `tools/`.
- Tài liệu `docs/`: AUDIT, ARCHITECTURE, DATABASE, SETUP, TEST_REPORT, DEMO_SCRIPT, FEATURE_COMPARISON, BAO_CAO_GIUA_KY, SLIDE_CONTENT, CAU_HOI_VAN_DAP, KNOWN_LIMITATIONS.
- Test:
  - 146 test chạy trên máy tính (repository, migration, tài liệu, xử lý ảnh, parser, chống trùng, nội dung báo cáo, giao diện Sáng/Tối × 2 cỡ màn hình).
  - Integration test chạy trên emulator.

### Thay đổi
- Tổ chức lại `lib/` theo lớp: `core/`, `models/`, `repositories/`, `controllers/`, `services/`, `screens/<tính năng>/`, `widgets/`.
- Bảng màu Material 3 mới: Primary `#2563EB`, Secondary `#0D9488`; nền tối `#0F172A`, bề mặt tối `#1E293B`.
- Điều hướng 3 tab → 4 tab. Cài đặt được tách thành màn hình riêng.
- 3 script `.bat` cũ được viết lại:
  - Tự dò thư mục và tự chọn ổ ảo còn trống.
  - Liệt kê thiết bị/AVD để chọn; thông báo tiếng Việt.
- CI: `actions/upload-artifact@v6`.

### Sửa lỗi
- Camera:
  - Không còn hỏi quyền micro khi chỉ chụp ảnh.
  - Đổi camera hoặc chuyển nền liên tục không còn tạo hai controller.
- Simple Barcode Scanner:
  - Không còn đoán loại mã.
  - Không lưu kết quả huỷ (`-1`) hoặc rỗng.
  - Không mở hai phiên quét cùng lúc.
  - Stream được đóng khi người dùng bấm Back.
- ML Kit: khung bao không còn lệch với ảnh chụp dọc có cờ EXIF.
- Bảo mật kết quả:
  - Liên kết phải xác nhận và chỉ nhận `http/https`.
  - Mật khẩu Wi-Fi được che.
  - Văn bản thường không còn bị gửi lên Google Search.

- Lỗi phát hiện khi kiểm thử thủ công trên emulator (chi tiết: TEST_REPORT.md mục 4):
  - Emulator Google APIs bị nhận nhầm là có Play Store.
  - Quét liên tục + Back hệ thống phải bấm 2 lần.
  - Từ chối quyền micro làm hộp thoại hỏi lặp.
  - Mật khẩu Wi-Fi lộ trong danh sách.
  - Tên bộ lọc hiện dạng enum.

### Xoá
- `lib/services/history_service.dart` (thay bằng `ScanRepository` + `HistoryController`).

## [1.0.0] – 2026-11

- Phát hành đầu tiên:
  - 5 chủ đề của Chủ đề 10 (Camera, Simple Barcode Scanner, Mobile Scanner, ML Kit Barcode, Document Scanner).
  - Lịch sử SharedPreferences; giao diện Sáng/Tối.
  - Bản web cho chủ đề 2; 41 test; GitHub Actions.
