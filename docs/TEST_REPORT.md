# Báo cáo kiểm thử – Scan Studio 2.0.0 (build 2)

Ngày kiểm thử: 08/12/2026.

**Môi trường**
- Windows 11, Flutter 3.50.1 / Dart 3.14, JDK 21.
- Emulator `HUTECH_Pixel_API36`:
  - Android 16 (API 36), image *Google APIs* x86_64.
  - **Không có Play Store**: gói `com.android.vending` chỉ là bản rút gọn LicenseChecker.
  - Camera giả lập (`-camera-back emulated`).

## 1. Tổng hợp

| Loại | Số test | Kết quả | Lệnh |
| --- | --- | --- | --- |
| Unit / repository / migration / xử lý ảnh / parser / nội dung báo cáo | 78 | 78 đạt | `flutter test` |
| Widget: smoke 16 màn hình × Sáng/Tối × 2 cỡ màn hình (64) + 5 kịch bản hành vi | 69 | 69 đạt | `flutter test` |
| **Tổng test tự động trên máy tính** | **147** | **147 đạt** | |
| Integration trên emulator (SQLite thật, ML Kit thật, PDF thật, 4 tab) | 4 | 4 đạt | `flutter test integration_test/app_test.dart -d emulator-5554` |
| Phân tích tĩnh | — | No issues found | `flutter analyze` |
| Build release APK | — | Thành công, 75.6 MB | `flutter build apk --release` |
| Build web (chủ đề 2) | — | Thành công (xem lưu ý mục 5) | `flutter build web --release` |

## 2. Test tự động theo file

| File | Số test | Nội dung chính |
| --- | --- | --- |
| `test/content_parser_test.dart` | 17 | Nhận diện URL / Wi-Fi / SMS / vCard / MECARD / GTIN; scheme lạ bị coi là văn bản; Wi-Fi có ký tự escape; Uri an toàn; **preview không lộ mật khẩu Wi-Fi** |
| `test/scan_repository_test.dart` | 8 | CRUD; chống trùng 60 giây; 5 lần ghi đồng thời → 1 dòng; tìm kiếm có `%`/`_`; lọc công cụ/ngày/yêu thích; xoá 1/nhiều/tất cả |
| `test/database_migration_test.dart` | 6 | Schema v1 + khoá ngoại; chuyển dữ liệu 1.0; **idempotent** khi chạy 3 lần; bỏ dòng hỏng; cờ hoàn tất; `ON DELETE CASCADE` |
| `test/document_repository_test.dart` | 9 | Tạo tài liệu (chép ảnh, PDF, DB); đường dẫn tương đối; đổi tên; sắp xếp trang; xoá trang / trang cuối; xoá thư mục; dựng lại PDF bị mất; lỗi không để lại rác |
| `test/doc_processing_test.dart` | 8 | Dò 4 góc tờ giấy sai số < 4%; khung mặc định; nắn phối cảnh đúng kích thước; bộ lọc Đen trắng; xoay; EXIF + thu nhỏ; PDF đúng số trang; ảnh hỏng báo lỗi |
| `test/history_controller_test.dart` | 6 | Bỏ kết quả rỗng; notifier; yêu thích; xoá; lọc; `AppServices.init` tự migration |
| `test/logic_test.dart` | 18 | JSON/Map round-trip; `ResultAction` chỉ đề xuất hành động an toàn; `DuplicateFilter`; tên định dạng; CSV RFC 4180 + chống CSV injection; JSON; định dạng ngày/dung lượng; nhãn bộ lọc |
| `test/report_content_test.dart` | 6 | 5 chủ đề đủ mục; **mọi đoạn code trích dẫn có thật trong file nguồn**; ≥ 30 câu vấn đáp; bảng so sánh đủ cột; ảnh mẫu tồn tại |
| `test/ui_smoke_test.dart` | 69 | 16 màn hình × 2 theme × 2 cỡ màn hình không lỗi layout (font thật); chuyển 4 tab + đổi theme + danh sách không lộ mật khẩu; Back về Trang chủ; mật khẩu Wi-Fi che/hiện; tab Tài liệu rỗng |
| `integration_test/app_test.dart` | 4 | SQLite thật còn dữ liệu sau khi đóng/mở; ML Kit thật: ảnh nhiều mã ≥ 2 kết quả, QR Wi-Fi có `BarcodeType.wifi`, ảnh không mã = 0; lưu tài liệu PDF thật; giao diện 4 tab |

Các test dùng `sqflite_common_ffi` (SQLite trong bộ nhớ) và thư mục tạm nên không đụng dữ liệu thật. **Không có test nào giả lập kết quả nhận diện.** Phần native (camera, ML Kit, quét tài liệu) được kiểm bằng integration test và test thủ công dưới đây.

## 3. Test thủ công trên emulator (bản release 2.0.0)

Cột **Kết quả** chỉ ghi "Đạt" cho bước đã thật sự thực hiện.

| ID | Kịch bản | Kỳ vọng | Kết quả |
| --- | --- | --- | --- |
| M01 | Cài mới, mở app | Splash → Onboarding (lần đầu) → Trang chủ 4 tab; lần mở sau không hiện Onboarding | Đạt |
| M02 | Mở Mobile Scanner lần đầu | Hỏi quyền Camera đúng lúc mở camera; nút Đèn bị vô hiệu khi không có flash | Đạt |
| M03 | Mobile Scanner → Thư viện → ảnh 4 mã | Bottom sheet "Ảnh có 4 mã — chọn mã muốn xem" với đủ QR_CODE, EAN_13, CODE_128 | Đạt |
| M04 | Kết quả URL → Mở website | Hộp thoại xác nhận hiện tên miền `www.hutech.edu.vn`; bấm Huỷ không mở gì | Đạt |
| M05 | ML Kit → ảnh mẫu "Nhiều mã" | 4 mã, khung đánh số 1–4, thời gian thật (196 ms) | Đạt |
| M06 | ML Kit → "Không có mã" | "Không tìm thấy mã nào", không tạo bản ghi | Đạt |
| M07 | ML Kit → "Ảnh mờ" | Trả về kết quả thật của ML Kit (lần thử: nhận được 1 mã) | Đạt |
| M08 | ML Kit → "Wi-Fi" → Xem chi tiết | Thẻ ML Kit và Lịch sử chỉ hiện SSID, mật khẩu `••••`; màn hình Kết quả che mặc định, bấm mắt mới hiện | Đạt |
| M09 | Simple Barcode Scanner trên máy không Play Store | Thẻ cảnh báo "KHÔNG có Play Store", nút "Dùng thử Mobile Scanner (engine khác)" | Đạt |
| M10 | Simple → Quét 1 lần → Huỷ | Thông báo "Đã huỷ quét", số lượt quét không đổi | Đạt |
| M11 | Simple → Liên tục → Back hệ thống (3 lần liên tiếp) | Mỗi lần 1 lần Back là về màn hình đề tài, mở lại được ngay | Đạt (sau khi sửa lỗi B2) |
| M12 | Simple → Liên tục → nút "Xong" | Về màn hình đề tài, không bị thoát thêm trang | Đạt |
| M13 | Document Scanner trên máy không Play Store | Mặc định chọn engine Tích hợp | Đạt |
| M14 | Tài liệu mẫu → tự dò góc → Làm rõ → thêm trang 2 (Đen trắng) → Xoay → Lưu, đặt tên | Mở chi tiết: 2 trang, 306 KB, đúng bộ lọc; trang 2 đã xoay | Đạt |
| M15 | Chi tiết tài liệu → Xem PDF | PDF khổ A4, đủ 2 trang | Đạt |
| M16 | Đổi tên tài liệu | Tên mới hiện ngay ở chi tiết và tab Tài liệu | Đạt |
| M17 | Tắt hẳn app (force-stop) rồi mở lại; cài đè APK mới | Lịch sử và tài liệu vẫn còn | Đạt |
| M18 | Camera → VIDEO → từ chối quyền Micro | Hỏi đúng **1 lần**, chuyển "Ghi âm: tắt", vẫn quay được video không tiếng | Đạt (sau khi sửa lỗi B3) |
| M19 | Quay video ~5 giây → thư viện phiên | Đồng hồ quay chạy; phát lại được; Xoá có xác nhận | Đạt |
| M20 | Lịch sử: tìm "hutech" | 4 kết quả, không phân biệt hoa thường | Đạt |
| M21 | Lịch sử: nhấn giữ 1 mục | Chế độ chọn nhiều "Đã chọn 1" + nút xoá | Đạt |
| M22 | Lịch sử → Xuất CSV | Bảng chia sẻ hệ thống với file `scan_studio_history_*.csv` | Đạt |
| M23 | Cài đặt → Xoá toàn bộ lịch sử | Hộp thoại xác nhận ghi rõ số bản ghi; tài liệu không bị xoá | Đạt |
| M24 | Cài đặt → Kiểm tra khả năng demo | 7 Đạt · 2 Lưu ý (chưa cấp micro, không Play Store) · 0 Lỗi · 2 Chưa KT | Đạt |
| M25 | Đổi giao diện Sáng ⇄ Tối | Toàn bộ màn hình đổi màu, lựa chọn được lưu | Đạt |
| M26 | Chế độ báo cáo → chủ đề 4, bảng so sánh, câu hỏi | 14 mục, code mẫu, 36 câu hỏi | Đạt |

**Chưa thực hiện thủ công** (và lý do):
- Quét mã thật bằng camera ở Mobile Scanner (chế độ liên tục), đổi camera, chạm lấy nét, zoom, flash. Lý do: camera giả lập không có mã QR và không có đèn. Logic chống trùng đã có unit test; cần thử lại trên điện thoại thật.
- Chụp ảnh có hẹn giờ 3 giây: có bấm thử nhưng chưa xác nhận ảnh trong thư viện phiên, nên **không** ghi Đạt.
- Engine Google của Simple Barcode Scanner và ML Kit Document Scanner: emulator không có Play Store.
- Kéo thả đổi thứ tự trang trên thiết bị (đã có unit test `reorderPages`), xuất JSON, đánh dấu yêu thích trên thiết bị (đã có unit test).
- Bản web bằng webcam: chỉ kiểm tra `flutter analyze` + `flutter build web`, chưa mở trình duyệt.

## 4. Lỗi phát hiện khi kiểm thử và đã sửa

| ID | Lỗi | Nguyên nhân | Cách sửa |
| --- | --- | --- | --- |
| B1 | Kiểm tra demo báo "có Play Store" trên emulator Google APIs | Image có gói `com.android.vending` nhưng chỉ là LicenseChecker | `MainActivity.kt`: chỉ coi là có Play Store khi gói có màn hình mở được (`getLaunchIntentForPackage`) |
| B2 | Quét liên tục → Back hệ thống phải bấm 2 lần | Package chỉ đóng trang chờ khi nhận "-1" từ nút Xong | Khi app `resumed` mà phiên vẫn mở → tự đóng trang chờ của package rồi kết thúc phiên |
| B3 | Từ chối quyền Micro → hộp thoại hỏi lặp liên tục | Hộp thoại quyền làm app `inactive → resumed`, màn hình nhả rồi khởi tạo lại camera (hỏi lại quyền) | Tự xin quyền micro bằng `permission_handler` trước khi tạo controller; bỏ qua sự kiện vòng đời trong lúc khởi tạo |
| B4 | Mật khẩu Wi-Fi lộ trong thẻ ML Kit và danh sách lịch sử | Danh sách hiện nguyên chuỗi `WIFI:...;P:...` | `ContentParser.preview` cho mọi danh sách: chỉ hiện SSID; vCard hiện tên |
| B5 | Chi tiết tài liệu hiện "Bộ lọc: enhance" | In thẳng tên enum | Hiện nhãn tiếng Việt (`DocFilterX.labelOf`) |

Mỗi lỗi đều có test hồi quy (B4: `content_parser_test`, `ui_smoke_test`; B5: `logic_test`), trừ B1–B3 vì cần thiết bị thật. B1–B3 được kiểm lại thủ công ở M09, M11, M18.

## 5. Ghi chú môi trường

- `flutter build web` **thất bại khi chạy trong thư mục có dấu tiếng Việt**. Bước rút gọn font icon tự quy đổi ổ ảo `S:` về đường dẫn thật `D:\Hutech\Thiết bị di động\...`. Build từ một bản sao ở đường dẫn không dấu thì thành công; CI (Ubuntu) cũng build thành công. Đây là giới hạn của công cụ, không phải lỗi mã nguồn.
- APK release (75.6 MB) chứa thư viện Flutter và model ML Kit on-device cho 3 kiến trúc: arm64-v8a, armeabi-v7a, x86_64.
