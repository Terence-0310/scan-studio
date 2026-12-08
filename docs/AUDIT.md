# Audit mã nguồn Scan Studio 1.0 (trước khi nâng cấp lên 2.0)

Phạm vi: toàn bộ repo tại commit `c5a7d5b` (nhánh `main`): app `scan_studio/`, bản web `simple_scanner_web/`, các file `.bat`, workflow CI.
Ngày audit: 08/12/2026. Công cụ: đọc mã nguồn, `flutter analyze`, `flutter test`, `flutter pub outdated`, chạy app trên emulator `HUTECH_Pixel_API36` (image Google APIs, Android 16, không có Play Store).

## 1. Hiện trạng ban đầu

| Hạng mục | Kết quả |
| --- | --- |
| `flutter analyze` | Không có lỗi |
| `flutter test` | 41 test đều đạt (unit nhận diện nội dung + smoke test giao diện) |
| `flutter pub outdated` | Các package chính đã ở bản mới nhất tương thích, không cần nâng |
| Cấu trúc `lib/` | Phẳng: `screens/*.dart` (13 file), `services/history_service.dart`, `theme/`, `models/`, `widgets/` |
| Lưu trữ | Lịch sử quét lưu dạng chuỗi JSON trong SharedPreferences (khoá `scan_history_v1`); tài liệu quét KHÔNG được lưu lâu dài |
| CI | GitHub Actions xanh sau khi chuyển sang Java 21 (lint của AGP gọi `List.removeLast`) |

## 2. Vấn đề phát hiện theo từng chủ đề

Mức độ: **Cao** = sai chức năng / rủi ro dữ liệu – bảo mật; **TB** = thiếu tính năng đề bài yêu cầu; **Thấp** = trải nghiệm.

### Chủ đề 1 – Camera (`camera`)

| # | Vấn đề | Mức | Hướng xử lý trong 2.0 |
| --- | --- | --- | --- |
| C1 | `CameraController` luôn tạo với `enableAudio: true` → hỏi quyền micro ngay cả khi chỉ chụp ảnh | Cao | Chỉ bật audio khi ở chế độ Video và người dùng bật micro; bị từ chối quyền micro thì quay video không tiếng |
| C2 | Đổi camera / app xuống nền nhanh liên tiếp có thể khởi tạo 2 controller cùng lúc (race) | Cao | Chuỗi khoá `_cameraLock`, cờ `_disposed`; khi `inactive` thì dừng quay rồi mới nhả camera |
| C3 | Không có hẹn giờ chụp, chạm lấy nét, đồng hồ quay | TB | Hẹn giờ 0/3/10 giây (huỷ được), `setFocusPoint`/`setExposurePoint`, đồng hồ quay |
| C4 | Thư viện chỉ xem ảnh; video không phát được; không xoá được | TB | `CaptureGallery`: xem ảnh, phát video bằng `video_player`, lưu, chia sẻ, xoá file |
| C5 | Nút flash hiện cả khi camera không hỗ trợ | Thấp | Dò khả năng flash, ẩn/khóa nút khi không hỗ trợ |

### Chủ đề 2 – Simple Barcode Scanner (`simple_barcode_scanner`)

| # | Vấn đề | Mức | Hướng xử lý |
| --- | --- | --- | --- |
| S1 | Ghi định dạng mã bằng cách **đoán** (`QR_CODE`/`BARCODE`) trong khi package không trả về loại mã | Cao | Ghi `KHÔNG RÕ` và giải thích trên màn hình kết quả |
| S2 | Bấm nhanh 2 lần mở 2 phiên quét chồng nhau | Cao | Cờ `_sessionOpen`, mỗi lúc chỉ 1 phiên |
| S3 | Stream không xử lý `onError`/`onDone`; bấm Back hệ thống thì stream không đóng | Cao | `listen(onError:, onDone:)` + `RouteAware.didPopNext` để biết màn hình quét đã đóng |
| S4 | Kết quả huỷ (`-1`) hoặc rỗng vẫn bị lưu vào lịch sử | Cao | Bỏ qua `-1` và chuỗi rỗng |
| S5 | Trên máy không có Play Store, package mở camera nhưng không nhận diện, app không giải thích | TB | Kiểm tra Google Play Services qua MethodChannel, hiển thị trạng thái + nút "Dùng thử Mobile Scanner (engine khác)" ghi rõ là engine khác |

### Chủ đề 3 – Mobile Scanner (`mobile_scanner`)

| # | Vấn đề | Mức | Hướng xử lý |
| --- | --- | --- | --- |
| M1 | Chỉ có chế độ quét 1 lần | TB | Thêm chế độ liên tục với bộ lọc trùng 3 giây (`DuplicateFilter`) |
| M2 | Ảnh thư viện có nhiều mã chỉ lấy mã đầu tiên | TB | Bottom sheet cho chọn mã |
| M3 | Camera vẫn chạy khi đang ở trang kết quả | Thấp | Tạm dừng (`useAppLifecycleState: !_paused`), quay lại thì chạy tiếp |

### Chủ đề 4 – ML Kit Barcode (`google_mlkit_barcode_scanning`)

| # | Vấn đề | Mức | Hướng xử lý |
| --- | --- | --- | --- |
| K1 | Ảnh chụp dọc có cờ EXIF → khung bao lệch so với ảnh hiển thị | Cao | `DocProcessing.normalize` xoay theo EXIF trước khi nhận diện |
| K2 | Thiếu ảnh mẫu "không có mã" và "ảnh mờ" để chứng minh trường hợp thất bại | TB | Thêm `no_code.png`, `qr_blurry.png`, `qr_phone.png`, `qr_sms.png` |
| K3 | Kết quả nhiều mã chưa lưu vào lịch sử | TB | Lưu từng mã (không trùng) |

### Chủ đề 5 – Document Scanner (`google_mlkit_document_scanner` + engine tích hợp)

| # | Vấn đề | Mức | Hướng xử lý |
| --- | --- | --- | --- |
| D1 | Tài liệu chỉ tồn tại trong phiên, thoát app là mất | Cao | Bảng `documents` + `document_pages` trong SQLite, file nằm trong thư mục app |
| D2 | Không đổi thứ tự / xoá / xoay trang, không đặt tên, không xem trước PDF | TB | Phiên nhiều trang có sắp xếp, xoay, xoá; đặt tên khi lưu; xem trước bằng `printing` |
| D3 | Không có tab quản lý tài liệu | TB | Tab **Tài liệu** + màn hình chi tiết (đổi tên, chia sẻ, dựng lại PDF nếu mất) |

### Lịch sử, kết quả và bảo mật

| # | Vấn đề | Mức | Hướng xử lý |
| --- | --- | --- | --- |
| H1 | Lịch sử là 1 chuỗi JSON trong SharedPreferences: không tìm kiếm, không lọc theo ngày, ghi đè toàn bộ mỗi lần lưu | TB | SQLite (`sqflite`) có chỉ mục, tìm kiếm, lọc ngày/công cụ/yêu thích, xoá nhiều, xuất CSV/JSON |
| H2 | Liên kết trong mã mở ngay khi bấm, không xác nhận, không kiểm tra scheme | Cao | Chỉ nhận `http/https` có tên miền; luôn hỏi xác nhận, hiện tên miền |
| H3 | Mật khẩu Wi-Fi hiện rõ trên màn hình | Cao | Che mặc định, bấm mới hiện |
| H4 | Văn bản thường bị gửi lên Google Search | Cao | Văn bản thường không có hành động ra ngoài; mã sản phẩm phải xác nhận trước khi tra cứu |

### Công cụ và hạ tầng

| # | Vấn đề | Mức | Hướng xử lý |
| --- | --- | --- | --- |
| B1 | File `.bat` cố định ổ `S:` và tên AVD, lỗi nếu máy khác | TB | Tự dò thư mục, tự chọn ổ ảo còn trống, liệt kê AVD/thiết bị để chọn, thông báo tiếng Việt |
| B2 | Không có script kiểm tra môi trường và build release | TB | Thêm `CHECK_ENVIRONMENT.bat`, `BUILD_RELEASE.bat` |
| B3 | `upload-artifact@v5` chạy Node 20 (cảnh báo) | Thấp | Nâng `@v6` |
| B4 | Kiến trúc phẳng, logic lưu trữ nằm trong màn hình | TB | Tách `core/ models/ repositories/ services/ controllers/ screens/<tính năng>/ widgets/` |

## 3. Những thứ giữ nguyên

- Cả 5 chủ đề và 5 package chính (không thay package để né lỗi).
- Font Be Vietnam Pro, animation splash/onboarding (ghi nhận afgprogrammer, Apache-2.0), giấy phép MIT.
- Engine quét tài liệu tích hợp (dò viền Otsu + nắn phối cảnh) – được giữ và bổ sung.
- Bản web `simple_scanner_web/` cho chủ đề 2.
