# Nội dung slide thuyết trình – Scan Studio 2.0

Bộ slide **giới thiệu sản phẩm** gồm 15 trang, viết cho người nghe không biết lập trình (khách hàng, người dùng phổ thông). Không có thuật ngữ kỹ thuật hay code trên slide; phần kỹ thuật (package, API, kiến trúc) dành cho vấn đáp và có sẵn trong app ở **Cài đặt → Chế độ báo cáo**.

- Bản trình chiếu: `ScanStudio_ThuyetTrinh.pptx` (có ghi chú người nói ở từng slide) và `ScanStudio_ThuyetTrinh.pdf` ở thư mục gốc.
- Thời lượng gợi ý: khoảng 15 phút nói + demo trực tiếp + hỏi đáp.
- Ảnh trên slide lấy từ [screenshots/](screenshots/) (giao diện bản 2.0). Số liệu: 147 test lấy từ [TEST_REPORT.md](TEST_REPORT.md); 0,26 giây (263 ms) là thời gian ML Kit đọc ảnh mẫu 4 mã trên máy ảo.

| # | Phần | Tiêu đề slide |
| --- | --- | --- |
| 1 | Mở đầu | Scan Studio (bìa) |
| 2 | Mở đầu | Việc nhỏ hằng ngày nhưng lại cần quá nhiều ứng dụng |
| 3 | Giải pháp | Scan Studio: một ứng dụng cho mọi việc quét và chụp |
| 4 | Giải pháp | Scan Studio qua 4 con số |
| 5 | Giải pháp | Phù hợp với nhiều nhóm người dùng |
| 6 | Tính năng | Đưa camera vào mã — kết quả hiện ngay |
| 7 | Tính năng | Một bức ảnh, nhận ra tất cả các mã |
| 8 | Tính năng | Không chỉ đọc mã — app hiểu mã muốn nói gì |
| 9 | Tính năng | Từ tờ giấy đến file PDF chỉ trong 3 bước |
| 10 | Tính năng | Camera đầy đủ cho nhu cầu hằng ngày |
| 11 | Tính năng | Mọi thứ đã quét đều được lưu và tìm lại nhanh |
| 12 | Tính năng | Thiết kế để ai cũng dùng được ngay |
| 13 | Tin cậy | Dữ liệu của bạn ở lại trên điện thoại của bạn |
| 14 | Lộ trình | Chặng tiếp theo của Scan Studio |
| 15 | Kết thúc | Mời xem demo trực tiếp |

## 1 – Bìa: Scan Studio

Quét mã, chụp ảnh và số hoá giấy tờ — gọn trong một ứng dụng trên điện thoại. Trình bày: Nguyễn Đức Anh Tài · Lập trình thiết bị di động · HUTECH · 12/2026.

> Xin chào quý vị. Hôm nay tôi xin giới thiệu Scan Studio – ứng dụng điện thoại giúp quét mã QR, mã vạch, chụp ảnh và biến giấy tờ thành file PDF, tất cả trong một ứng dụng duy nhất.

## 2 – Bối cảnh

Ba vấn đề: mỗi việc một ứng dụng; giấy tờ chụp vội, khó dùng lại; mã QR khó đoán (dễ gặp trang lừa đảo).

> Hiện nay mỗi việc lại cần một ứng dụng riêng. Ảnh giấy tờ chụp vội thì nghiêng, tối, lẫn trong thư viện. Mã QR thì người dùng thường mở ngay mà không biết nó dẫn đi đâu.

## 3 – Giải pháp

Năm nhóm chức năng trên một trang chủ: quét mã tức thì, đọc nhiều mã trong một ảnh, biến giấy tờ thành PDF, camera chụp ảnh/quay video, lưu trữ và tra cứu.

> Từ trang chủ, người dùng có ngay năm nhóm chức năng, không cần cài thêm ứng dụng nào khác.

## 4 – Bốn con số

**5** công cụ trong một app · **0,26 s** để nhận ra 4 mã trong một ảnh · **Offline** · **147** bài kiểm tra tự động đạt 100%.

> Năm công cụ trong một ứng dụng; khoảng một phần tư giây để nhận ra bốn mã; không cần Internet; 147 bài kiểm tra phải đạt hết mới phát hành.

## 5 – Ai sẽ dùng

Sinh viên (scan bài tập, giáo trình) · Nhân viên văn phòng (hợp đồng, hoá đơn) · Cửa hàng và kho (quét liên tục, xuất Excel) · Gia đình (Wi-Fi, danh bạ, web an toàn).

## 6 – Tính năng 1: Quét mã

Nhận diện tức thì · quét từ ảnh có sẵn · chế độ quét liên tục (bỏ qua mã trùng) · đèn và thu phóng.

> Chỉ cần đưa camera vào mã, không cần bấm chụp. Cửa hàng có thể quét hàng loạt sản phẩm liên tiếp.

## 7 – Tính năng 2: Nhiều mã trong một ảnh

4 mã trong 0,26 giây. Khoanh vùng và đánh số từng mã · tự phân loại nội dung · ảnh không có mã thì báo rõ, không đoán bừa.

## 8 – Tính năng 3: Hiểu nội dung mã

Wi-Fi (mật khẩu được che) · liên kết web (luôn hỏi trước khi mở) · danh bạ · sản phẩm. Không có gì tự mở hay tự gửi đi khi người dùng chưa xác nhận.

## 9 – Tính năng 4: Số hoá tài liệu

Ba bước: chụp và tự căn 4 góc → làm phẳng, chọn bộ lọc (Làm rõ, Xám, Đen trắng) → lưu PDF nhiều trang và chia sẻ.

## 10 – Tính năng 5: Camera

Chụp ảnh · quay video có tiếng · hẹn giờ 3/10 giây · chạm lấy nét · thu phóng · đổi camera trước/sau. Từ chối micro vẫn quay được video không tiếng.

## 11 – Lưu trữ và tra cứu

Tìm kiếm và bộ lọc · đánh dấu yêu thích, xoá có hoàn tác · xuất danh sách ra file mở bằng Excel · kho tài liệu riêng (đổi tên, sắp xếp trang, chia sẻ PDF).

## 12 – Trải nghiệm

Hoàn toàn tiếng Việt · sáng, tối hoặc tự động · một chạm để mở máy quét · Android 7.0 trở lên.

## 13 – Riêng tư và tin cậy

Không cần Internet · không gửi dữ liệu đi · chỉ xin quyền khi cần · 147 bài kiểm tra tự động trước mỗi lần phát hành.

> Câu hỏi khách hàng hay đặt ra: dữ liệu của tôi đi đâu? Câu trả lời: ở lại trên điện thoại.

## 14 – Lộ trình (định hướng, chưa phải cam kết thời gian)

- **Hiện tại – bản 2.0:** Android 7.0+, offline, tiếng Việt, sáng/tối.
- **Giai đoạn tiếp theo:** nhận dạng chữ trong tài liệu, sao lưu đám mây tuỳ chọn, thêm tiếng Anh.
- **Mở rộng:** phiên bản iPhone, phát hành Google Play, tuỳ biến cho doanh nghiệp.

Các mục trong lộ trình là những gì bản 2.0 chưa có (xem [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md)).

## 15 – Kết thúc

Mời xem demo trực tiếp. Dùng thử trong 3 bước: tải ScanStudio.apk → cài lên điện thoại Android → mở app và quét thử một mã QR. Liên hệ: github.com/Terence-0310/scan-studio.
