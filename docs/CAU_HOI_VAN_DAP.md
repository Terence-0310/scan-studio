# Câu hỏi vấn đáp – Scan Studio 2.0

> Sinh tự động từ `scan_studio/lib/core/constants/report_content.dart` (cùng nội dung với màn hình **Cài đặt → Chế độ báo cáo → Câu hỏi vấn đáp** trong app).

## Chủ đề 1: Camera (`camera`)

**1. Tại sao phải dispose CameraController?**

Controller giữ camera phần cứng. Không dispose thì camera vẫn bị chiếm, tốn pin và app khác không mở được camera.

**2. Khi nào app xin quyền micro?**

Chỉ khi chuyển sang chế độ VIDEO và bật ghi âm, vì enableAudio được truyền vào constructor của CameraController.

**3. Xử lý thế nào khi app xuống nền lúc đang quay?**

Trong didChangeAppLifecycleState(inactive): dừng quay để lưu clip, huỷ đếm ngược rồi dispose controller; khi resumed thì khởi tạo lại.

**4. Làm sao chống bấm chụp liên tục?**

Dùng cờ _shooting và kiểm tra value.isTakingPicture; khi đang chụp hoặc đếm ngược thì bỏ qua lần bấm tiếp theo.

**5. Đổi camera liên tục có lỗi không?**

Các lần khởi tạo được xếp hàng qua một Future (_cameraLock) nên không bao giờ có 2 controller mở camera cùng lúc.

**6. Tại sao phải kiểm tra mounted sau await?**

Trong lúc chờ, người dùng có thể đã thoát màn hình; gọi setState trên State đã bị huỷ sẽ gây lỗi.

## Chủ đề 2: Simple Barcode Scanner (`simple_barcode_scanner`)

**7. scanBarcode trả về gì khi người dùng huỷ?**

Chuỗi "-1" (hoặc null). App coi đó là huỷ và không lưu vào lịch sử.

**8. Tại sao lịch sử ghi định dạng "KHÔNG RÕ"?**

Package chỉ trả về chuỗi, không cho biết QR hay EAN-13; đoán theo ScanType là không chính xác nên app ghi trung thực.

**9. Làm sao biết người dùng đã đóng màn hình quét liên tục?**

Nếu bấm "Xong" thì stream gọi onDone. Nếu bấm Back hệ thống, stream không đóng nên app dùng RouteObserver: didPopNext được gọi khi route phía trên bị pop.

**10. Vì sao trên emulator không quét được?**

Module nhận diện tải qua Google Play Services; image "Google APIs" không có Play Store nên không tải được. App kiểm tra bằng MethodChannel và cảnh báo rõ.

**11. Có được thay bằng Mobile Scanner để demo không?**

Có thể mở Mobile Scanner nhưng nút ghi rõ "engine khác"; app không âm thầm thay engine rồi báo là Simple Scanner.

**12. Chống mở 2 phiên quét cùng lúc thế nào?**

Cờ _sessionOpen: đang có phiên thì nút quét bị vô hiệu hoá.

## Chủ đề 3: Mobile Scanner (`mobile_scanner`)

**13. Vì sao onDetect bị gọi nhiều lần?**

Camera xử lý nhiều khung hình mỗi giây; khung nào thấy mã đều gọi callback. App dùng cờ _handling và DuplicateFilter để lọc.

**14. scanWindow dùng để làm gì?**

Chỉ nhận mã nằm trong khung vuông giữa màn hình, tránh bắt nhầm mã khác ở rìa.

**15. Tại sao dừng camera khi mở trang kết quả?**

Để không quét lặp lại và tiết kiệm pin. useAppLifecycleState = false khi đang xem kết quả để camera không tự bật khi app resume.

**16. Quét ảnh có nhiều mã thì sao?**

analyzeImage trả về danh sách; nếu hơn 1 mã app hiện bảng cho người dùng chọn.

**17. Mobile Scanner có cần Play Services không?**

Không — bản mặc định gói kèm model ML Kit nên chạy được cả trên emulator không có Play Store.

**18. Format QR_CODE lấy từ đâu?**

Từ barcode.format (enum BarcodeFormat), đổi tên qrCode → QR_CODE.

## Chủ đề 4: Google's ML Kit Barcode (`google_mlkit_barcode_scanning`)

**19. Tại sao phải gọi _scanner.close()?**

BarcodeScanner giữ tài nguyên native (model); close() trong dispose để giải phóng.

**20. EXIF orientation ảnh hưởng gì?**

Ảnh chụp dọc thường lưu nằm ngang + cờ xoay. Nếu không xoay theo EXIF, khung bao sẽ lệch so với ảnh hiển thị.

**21. Thời gian xử lý đo thế nào?**

Stopwatch bao quanh đúng lời gọi processImage — số ms là thật, không ghi sẵn.

**22. Vẽ khung bao như thế nào?**

CustomPainter nhận boundingBox (pixel ảnh), nhân với tỉ lệ kích thước widget / kích thước ảnh rồi drawRRect.

**23. Ảnh không có mã thì app làm gì?**

processImage trả danh sách rỗng; app hiện "Không tìm thấy mã nào" và không lưu gì.

**24. Khác gì Mobile Scanner?**

Mobile Scanner tối ưu cho camera realtime; ML Kit Barcode trong app dùng cho ảnh tĩnh, trả đầy đủ vị trí và dữ liệu có cấu trúc.

## Chủ đề 5: Document Scanner (`google_mlkit_document_scanner`)

**25. Vì sao cần 2 engine?**

Engine Google cần Play Store để tải module; emulator Google APIs không có. Engine tích hợp chạy offline để luôn demo được.

**26. Thuật toán dò viền hoạt động thế nào?**

Ảnh xám → ngưỡng Otsu tách vùng sáng (giấy) → co vùng để bỏ nhiễu → 4 điểm cực trị theo x+y và x−y là 4 góc.

**27. Perspective transform là gì?**

Ánh xạ tứ giác 4 góc (giấy chụp nghiêng) thành hình chữ nhật, giống như nhìn thẳng từ trên xuống.

**28. Vì sao dùng Isolate?**

Xử lý ảnh vài triệu pixel mất hàng trăm ms; chạy trên luồng giao diện sẽ làm app đứng hình.

**29. PDF lưu ở đâu, có mất khi tắt app không?**

Trong thư mục documents của app; SQLite lưu đường dẫn tương đối. Tắt app mở lại vẫn còn.

**30. File PDF bị xoá mất thì sao?**

Màn hình chi tiết phát hiện thiếu file và cho "Dựng lại PDF" từ ảnh các trang.

## Câu hỏi chung

**31. Ứng dụng quản lý state bằng gì?**

ValueNotifier + ValueListenableBuilder (có sẵn trong Flutter). Controller giữ ValueNotifier, màn hình lắng nghe để tự vẽ lại.

**32. Vì sao chuyển lịch sử từ SharedPreferences sang SQLite?**

SQLite hỗ trợ tìm kiếm, lọc, sắp xếp, chỉ mục, transaction; SharedPreferences chỉ hợp lưu cài đặt nhỏ.

**33. Migration dữ liệu cũ có tạo bản trùng không?**

Không: INSERT OR IGNORE + chỉ mục UNIQUE(raw_value, source, created_at); chỉ xoá dữ liệu cũ sau khi kiểm tra mọi bản ghi đã có trong DB.

**34. Repository là gì?**

Lớp duy nhất viết SQL. Màn hình gọi hàm dễ hiểu (insert, search...), không biết bên dưới là SQLite → dễ test, dễ thay đổi.

**35. App có gửi dữ liệu ra ngoài không?**

Không. Chỉ khi người dùng bấm Chia sẻ, mở liên kết hoặc tra cứu sản phẩm (có hộp thoại xác nhận).

**36. Kiểm thử những gì?**

Unit test (parser, repository, migration, thuật toán ảnh), widget test (các màn hình Sáng/Tối, 2 cỡ màn hình), integration test chạy trên emulator. Camera thật và plugin native kiểm thử thủ công.

---
Tổng cộng: **36 câu hỏi**.
