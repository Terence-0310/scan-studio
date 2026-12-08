# Kịch bản demo – Scan Studio 2.0 (khoảng 7 phút)

## 0. Chuẩn bị (trước giờ báo cáo 10 phút)

1. Chạy `CHECK_ENVIRONMENT.bat`. Mọi dòng bắt buộc phải là `[OK]`.
2. Mở emulator (hoặc cắm điện thoại), chạy `CAI_APK_NHANH.bat` để cài `ScanStudio.apk`.
3. Trong app: **Cài đặt → Kiểm tra khả năng demo**. Đọc kết quả:
   - **Đạt** = đã chạy thật trên máy.
   - **Lưu ý** = chạy được nhưng có điều kiện (vd. thiếu Play Store).
   - **Chưa KT** = phải demo bằng tay.
4. Chuẩn bị một mã QR thật (in giấy hoặc mở trên màn hình khác) nếu camera emulator dùng webcam.
5. Mở sẵn bản web chủ đề 2: `CHAY_WEB_SIMPLE_SCANNER.bat` (Chrome, cổng 8765).
6. Tắt thông báo, đặt độ sáng màn hình chiếu cao, chọn giao diện **Sáng** cho dễ nhìn.

> Nếu mất mạng: mọi phần của app đều chạy offline. Chỉ bước cài thư viện / build lần đầu cần mạng.

## 1. Mở đầu – 30 giây

| Thao tác | Lời nói gợi ý |
| --- | --- |
| Mở app → Splash → Onboarding (chỉ hiện lần đầu; xem lại ở Cài đặt → Khác) | "Scan Studio gộp 5 đề tài của Chủ đề 10 vào một app, chạy hoàn toàn offline." |
| Trang chủ: banner **Quét nhanh**, thống kê, 5 thẻ đề tài | "Có 4 tab: Trang chủ, Lịch sử, Tài liệu, Cài đặt." |

## 2. Đề tài 4 – ML Kit Barcode – 1 phút (ưu tiên)

1. Mở thẻ **Google's ML Kit Barcode** → chip ảnh mẫu **Nhiều mã**.
   - App vẽ khung đánh số cho từng mã và hiện thời gian xử lý (Stopwatch).
2. Chip **Wi-Fi** → mở kết quả. **Mật khẩu bị che**; bấm biểu tượng mắt để hiện.
3. Chip **Không có mã** → app báo không tìm thấy, không bịa kết quả.
4. Chip **Ảnh mờ** → kết quả thật của ML Kit với ảnh chất lượng kém.

> "ML Kit nhận ảnh tĩnh, trả về danh sách mã kèm toạ độ. Em xoay ảnh theo EXIF trước khi nhận diện, nên khung không bị lệch với ảnh chụp dọc."

## 3. Đề tài 3 – Mobile Scanner – 1 phút (ưu tiên)

1. Bấm **Quét nhanh** ở Trang chủ (dùng Mobile Scanner).
2. Đưa mã QR vào khung → màn hình kết quả. Camera **tạm dừng** khi đang ở trang kết quả.
3. Với liên kết: bấm **Mở website**. App **hỏi xác nhận** và hiện tên miền.
4. Quay lại, chọn chế độ **Liên tục**. Đưa 2–3 mã khác nhau vào; cùng một mã trong 3 giây chỉ được tính 1 lần.
5. Nút **Thư viện** → chọn ảnh nhiều mã → bottom sheet cho chọn mã.

## 4. Đề tài 5 – Document Scanner – 1 phút 30 (ưu tiên)

1. Thẻ **Document Scanner** → engine **Tích hợp**. Trên máy không có Play Store, app đã tự chọn engine này.
2. Thêm trang từ ảnh mẫu tài liệu → app tự dò 4 góc → kéo chỉnh → chọn bộ lọc **Làm rõ** / **Đen trắng**.
3. Thêm trang thứ 2, kéo để **đổi thứ tự**, thử **xoay**.
4. **Lưu** → đặt tên → app mở chi tiết tài liệu.
5. **Xem trước PDF** (khổ A4) → **Chia sẻ**.
6. Mở tab **Tài liệu** → tài liệu vẫn còn sau khi tắt và mở lại app (SQLite).

## 5. Đề tài 1 – Camera – 1 phút

1. Thẻ **Camera** → **chạm vào màn hình để lấy nét** → bật hẹn giờ **3 giây** → chụp.
2. Chuyển **VIDEO**. Chế độ ẢNH không bao giờ hỏi quyền micro; sang VIDEO (ghi âm bật) app mới hỏi đúng 1 lần. Từ chối thì app tự chuyển sang quay không tiếng. Quay vài giây và xem đồng hồ quay.
3. Mở thư viện phiên → phát video → **Lưu vào thư viện** / **Chia sẻ** / **Xoá**.

## 6. Đề tài 2 – Simple Barcode Scanner – 45 giây

1. Thẻ **Simple Barcode Scanner** (app chỉ hiện cảnh báo khi máy thiếu Play Services):
   - Có Play Store → bấm **Quét 1 lần**, quét mã thật.
   - Không có Play Store → giải thích vì sao không nhận diện. Mở bản web (Chrome) và quét bằng webcam. Nút "Dùng máy quét khác" chuyển sang Mobile Scanner (engine khác) để so sánh.
2. Nói về **quét liên tục (stream)**: mỗi lúc chỉ 1 phiên; kết quả huỷ không được lưu; định dạng ghi `KHÔNG RÕ` vì package không trả về loại mã.

## 7. Lịch sử – 45 giây

1. Tab **Lịch sử**: gõ từ khoá vào ô tìm kiếm; chip **7 ngày**, **Yêu thích**, lọc theo công cụ.
2. Nhấn giữ để **chọn nhiều** → xoá. Vuốt 1 mục → xoá → **Hoàn tác**.
3. Menu ⋮ → **Xuất danh sách đang lọc (CSV)** → mở bằng Excel (đúng tiếng Việt).

## 8. Cài đặt & Chế độ báo cáo – 30 giây

1. **Cài đặt → Chế độ báo cáo**:
   - Mỗi đề tài có 14 mục (giới thiệu → câu hỏi vấn đáp).
   - Code mẫu trích nguyên văn từ mã nguồn.
2. **So sánh 3 package quét mã**, **Câu hỏi vấn đáp**.
3. Đổi giao diện **Sáng / Tối / Tự động**.

## 9. Kết thúc

"App có 147 test tự động, 4 integration test chạy trên emulator, CI GitHub Actions. Giới hạn đã biết được ghi trong KNOWN_LIMITATIONS. Em xin cảm ơn."

## Phương án dự phòng

| Sự cố | Xử lý |
| --- | --- |
| Camera emulator không có hình | Dùng chip ảnh mẫu (ML Kit) và nút **Thư viện** (Mobile Scanner) |
| Máy chiếu không hiện emulator | Mở video demo trong mục Releases |
| Hết giờ | Làm theo thứ tự ưu tiên: mục 2 → 3 → 4 |
| App báo lỗi dữ liệu | Màn hình lỗi có chi tiết; gỡ và cài lại APK (mất dữ liệu demo) |
