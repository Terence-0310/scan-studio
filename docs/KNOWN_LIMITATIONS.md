# Giới hạn đã biết – Scan Studio 2.0

Liệt kê trung thực những gì app **chưa làm được** hoặc **phụ thuộc môi trường**, để khi demo không hứa quá khả năng.

## 1. Phụ thuộc Google Play Services

| Thành phần | Cần gì | Khi thiếu thì app làm gì |
| --- | --- | --- |
| `simple_barcode_scanner` (Android) | Module quét mã tải qua Google Play Services | App kiểm tra bằng `GoogleApiAvailability` và gói Play Store. Kết quả hiện trên thẻ tình trạng engine. Nút **"Dùng thử Mobile Scanner (engine khác)"** ghi rõ là engine khác; app không bao giờ tự thay engine. |
| `google_mlkit_document_scanner` | Module Document Scanner tải qua Google Play | Mặc định chọn **engine tích hợp**. Nếu người dùng vẫn chọn engine Google và lỗi, app báo lỗi rõ ràng. |

Emulator image *Google APIs* (không Play Store), như AVD `HUTECH_Pixel_API36` dùng khi phát triển, rơi vào trường hợp trên. Trên điện thoại thật có Play Store, cả hai chạy bình thường.

## 2. Kiểm tra khả năng demo (Cài đặt → Kiểm tra khả năng demo)

- Hai mục **Simple Barcode Scanner** và **ML Kit Document Scanner** luôn được xếp vào cột **"Chưa KT"** (chưa kiểm tra, biểu tượng dấu hỏi). Lý do: muốn kiểm tra thật thì phải mở giao diện quét của Google và cần người thao tác. App không ghi "Đạt" cho thứ chưa thực sự chạy.
- Quyền camera và micro chỉ được **đọc trạng thái**, không tự xin trong lúc kiểm tra.

## 3. Engine quét tài liệu tích hợp

- Dò viền bằng ngưỡng Otsu nên phù hợp với **giấy sáng trên nền tối hơn**. Giấy trắng trên bàn trắng, hoặc nền nhiều hoa văn, có thể dò sai. Khi đó app dùng khung mặc định để người dùng kéo 4 góc bằng tay.
- Không có OCR (nhận dạng chữ), không xoá bóng tay / vết bẩn như engine Google.
- Ảnh lớn được thu nhỏ cạnh dài về 2000 px để xử lý nhanh và PDF không quá nặng.

## 4. Quét mã

- `simple_barcode_scanner` chỉ trả về chuỗi, **không trả về loại mã**. App ghi `KHÔNG RÕ` thay vì đoán.
- ML Kit Barcode xử lý **ảnh tĩnh**. Ảnh quá mờ (mẫu `qr_blurry.png`) có thể không nhận diện được. Đây là hành vi thật của ML Kit, được giữ làm ví dụ trường hợp thất bại.
- Quét liên tục (Mobile Scanner) bỏ qua cùng một mã trong 3 giây. Lịch sử gộp cùng mã + cùng công cụ trong 60 giây.

## 5. Camera

- Quay video có tiếng cần quyền micro. Nếu bị từ chối, app quay **không tiếng** và báo cho người dùng.
- Một số thiết bị/emulator không có đèn flash. Khi đó nút flash bị vô hiệu.
- Ảnh/video mới chụp nằm trong thư mục tạm của phiên. Muốn giữ lâu dài thì bấm **Lưu vào thư viện**.

## 6. Quyền và file tạm

- Manifest của app không khai báo `INTERNET`, nhưng APK cuối vẫn có quyền này (cùng `ACCESS_NETWORK_STATE`, `WAKE_LOCK`) do thư viện tự gộp vào khi build. App không gửi dữ liệu ra mạng; chỉ mở trình duyệt / Google Search khi người dùng xác nhận.
- Ảnh/video camera và ảnh mẫu ML Kit nằm trong thư mục cache. Android có thể tự dọn; app không xoá chúng khi thoát để người dùng còn lưu/chia sẻ trong phiên.

## 7. Nền tảng

- Ưu tiên Android; iOS chưa được build và kiểm thử.
- Bản web chỉ có chủ đề 2 (`simple_scanner_web/`). Các package camera/ML Kit của app chính không chạy trên web.
- Giao diện chỉ có tiếng Việt.

## 7. Phát hành

- APK release được ký bằng **khoá debug**. Dùng để demo và cài thử; không đưa lên Google Play.
- Không có sao lưu/đồng bộ cloud (đề bài yêu cầu offline). Gỡ app là mất dữ liệu; nên xuất CSV/JSON trước.

## 8. Kiểm thử

- Smoke test giao diện chạy trên máy tính, không có camera thật. Phần camera/scan native được kiểm bằng integration test trên emulator và test thủ công (xem [TEST_REPORT.md](TEST_REPORT.md)).
- Integration test không bao phủ màn hình quét của Google (Simple Barcode Scanner, ML Kit Document Scanner), vì chúng cần Play Store và người thao tác.
