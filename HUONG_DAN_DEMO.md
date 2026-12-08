# Scan Studio — Chủ đề 10: Quét mã / Camera

Đồ án giữa kỳ môn Lập trình thiết bị di động (HUTECH). Một app Flutter gộp cả 5 đề tài; mỗi đề tài là một màn hình riêng.

| # | Đề tài | Package | Màn hình |
|---|--------|---------|----------|
| 1 | Camera | `camera` | Chụp ảnh, quay video, flash, zoom (pinch/slider), đổi camera, thư viện, lưu máy, chia sẻ |
| 2 | Simple Barcode Scanner | `simple_barcode_scanner` | Quét 1 lần / quét liên tục (stream), chọn loại mã, camera trước/sau |
| 3 | Mobile Scanner | `mobile_scanner` | Quét realtime, khung quét có tia laser, đèn, zoom, đổi camera, quét từ ảnh thư viện |
| 4 | Google's ML Kit Barcode | `google_mlkit_barcode_scanning` | Tìm **nhiều mã** trong 1 ảnh, vẽ khung bao, tách dữ liệu (Wi‑Fi, URL, vCard…), đo thời gian xử lý |
| 5 | Document Scanner | `google_mlkit_document_scanner` | Engine Google ML Kit **hoặc** engine tích hợp: tự dò viền giấy, kéo 4 góc, nắn phối cảnh, bộ lọc, xuất PDF |

Các tính năng chung:
- **3 tab** ở thanh điều hướng dưới: *Trang chủ* (quét nhanh, thống kê, 5 đề tài, gần đây), *Lịch sử* (nhóm theo ngày, lọc theo nguồn, vuốt trái để xoá), *Cài đặt* (giao diện Sáng/Tối/Tự động, thông tin đồ án, nguồn UI, xem lại giới thiệu, xoá lịch sử).
- **Giao diện Sáng / Tối**: đổi nhanh bằng nút mặt trăng/mặt trời ở góc trang chủ; lựa chọn được lưu lại. Các màn hình camera và trình cắt tài liệu luôn dùng nền tối để hình ảnh nổi bật.
- Màn hình kết quả (mở link, gọi điện, sao chép, chia sẻ; Wi‑Fi được tách SSID/mật khẩu).
- Nút **ⓘ** ở mỗi đề tài mở bảng giới thiệu package gồm đặc điểm và code mẫu, có thể chiếu thẳng khi thuyết trình.

## Giao diện và animation tham khảo

Hệ thống thiết kế riêng của app nằm trong [lib/theme/app_theme.dart](scan_studio/lib/theme/app_theme.dart) (bảng màu Sáng/Tối, bo góc, theme cho từng loại widget) và [lib/widgets/common.dart](scan_studio/lib/widgets/common.dart) (AppCard, PrimaryButton, SecondaryButton, FeatureScaffold, InfoNote, EmptyState...). Font chữ là **Be Vietnam Pro** (Google Fonts, giấy phép SIL OFL), được thiết kế riêng cho tiếng Việt nên dấu hiển thị đẹp.


Lấy từ afgprogrammer (https://afgprogrammer.com, license Apache‑2.0):
- **Flutter-Splash-Screen-Animation**: màn hình chào với 3 lớp sóng, `FadeAnimation`, chuỗi animation nút bấm (scale → giãn → trượt → phóng to chuyển trang). Bản gốc viết cho Flutter 1.x (`simple_animations` 1.x) nên đã được viết lại cho Flutter 3 ([lib/widgets/fade_animation.dart](scan_studio/lib/widgets/fade_animation.dart), [lib/screens/splash_screen.dart](scan_studio/lib/screens/splash_screen.dart)).
- **Flutter-App-Intro-With-Indicator**: onboarding gồm PageView, `FadeInUp` (animate_do) và indicator co giãn ([lib/screens/onboarding_screen.dart](scan_studio/lib/screens/onboarding_screen.dart)).

## Cách chạy

### Chạy app Android (trên emulator của laptop)
Nhấp đúp **`CHAY_APP_ANDROID.bat`**. Script tự làm các việc sau:
1. Map thư mục sang ổ `S:`, vì Gradle lỗi khi đường dẫn có dấu tiếng Việt (`Thiết bị di động`).
2. Mở emulator `HUTECH_Pixel_API36`. Emulator đã được cấu hình dùng **webcam laptop làm camera sau**.
3. Chạy `flutter run`.

Nếu muốn nhanh hơn: mở emulator, rồi nhấp đúp **`CAI_APK_NHANH.bat`** để cài file `ScanStudio.apk` (bản release, khoảng 73 MB) đã build sẵn.

### Chạy bản Web của Đề tài 2
Nhấp đúp **`CHAY_WEB_SIMPLE_SCANNER.bat`**. Chrome sẽ mở ra; bấm "Quét bằng webcam" và cho phép dùng camera.

## Kịch bản demo gợi ý (khoảng 5 phút)

1. **Splash**: bấm nút mũi tên để xem chuỗi animation, rồi lướt qua 3 trang Onboarding.
2. **Trang chủ**: banner Quét nhanh, 3 ô thống kê, 5 thẻ đề tài xuất hiện so le. Bấm nút mặt trăng ở góc phải để chuyển sang giao diện Tối, bấm lại để về Sáng.
3. **ML Kit**: chọn chip "Nhiều mã". App tìm ra 4 mã, mỗi mã có khung màu riêng và thời gian xử lý. Chọn chip "Wi‑Fi" để thấy SSID và mật khẩu được tách sẵn.
4. **Mobile Scanner**: đưa mã QR (in ra giấy hoặc mở trên điện thoại của bạn) trước webcam. Có thể dùng nút "Thư viện" để chọn ảnh mẫu trong album *ScanStudioSamples*. Màn hình Kết quả có nút "Mở liên kết".
5. **Camera**: chụp ảnh, chuyển sang VIDEO để quay vài giây, rồi mở thư viện để lưu hoặc chia sẻ.
6. **Document Scanner**: chọn Engine "Tích hợp", bấm "Quét tài liệu", chọn "Dùng tài liệu mẫu". App tự dò 4 góc; bấm "Cắt & nắn thẳng", chọn bộ lọc, lưu trang. File PDF được tạo và có thể chia sẻ.
7. **Simple Barcode Scanner**: giải thích phần lưu ý trên màn hình, sau đó demo bằng **bản Web** với webcam.
8. **Tab Lịch sử**: kết quả được nhóm theo ngày; chọn chip "ML Kit" để lọc theo nguồn; vuốt sang trái để xoá một mục.
9. **Tab Cài đặt**: giới thiệu đồ án, 5 package, nguồn giao diện (afgprogrammer) và font.

Ảnh mẫu để quét nằm trong `scan_studio/assets/samples/`. Các ảnh này đã có sẵn trong app (chip "Ảnh mẫu") và trong album của emulator.

## Lưu ý kỹ thuật (nên nói khi thuyết trình)

- Emulator `HUTECH_Pixel_API36` dùng image **Google APIs (không có Play Store)**. Google Play Services trên image này **không tải được module tuỳ chọn**, nên:
  - `simple_barcode_scanner` trên Android dùng Google Mobile Vision (module tải về) → mở được camera nhưng **không nhận diện được mã**. Trên điện thoại thật có Play Store thì chạy bình thường. Vì vậy có thêm bản Web, dùng html5‑qrcode và không phụ thuộc Play Services.
  - `google_mlkit_document_scanner` cũng cần module tải về → trên emulator này sẽ báo lỗi hoặc huỷ. App gợi ý chuyển sang **engine tích hợp** (viết bằng package `image` và `pdf`, chạy trong Isolate).
  - `mobile_scanner` và `google_mlkit_barcode_scanning` có **model đóng gói sẵn trong app** nên chạy tốt.
- Nếu muốn tất cả chạy bằng engine của Google: cài app lên điện thoại Android thật (`ScanStudio.apk`), hoặc tạo emulator dùng image **Google Play** và đăng nhập tài khoản Google.
- Cấu hình Android: `minSdk 24`, `compileSdk 37` (do `permission_handler` yêu cầu), `kotlin.incremental=false` (tránh lỗi cache khi project và pub‑cache nằm ở hai ổ đĩa khác nhau).
- Webcam: file cấu hình emulator đã đổi `hw.camera.back=webcam0`; bản gốc được sao lưu thành `config.ini.bak` trong `D:\DevData\Android\avd\HUTECH_Pixel_API36.avd\`.

## Cấu trúc mã nguồn (`scan_studio/lib`)

```
main.dart                     Khởi tạo app, theme Sáng/Tối, load lịch sử
theme/app_theme.dart          Hệ thống thiết kế: màu, Palette Sáng/Tối, ThemeController
models/feature.dart           Thông tin 5 đề tài + code mẫu cho bảng ⓘ
models/scan_record.dart       Bản ghi quét + nhận diện loại nội dung
services/history_service.dart Lưu lịch sử (SharedPreferences)
services/doc_processing.dart  Dò viền, nắn phối cảnh, bộ lọc, xuất PDF (Isolate)
widgets/fade_animation.dart   FadeAnimation (port từ afgprogrammer)
widgets/scan_frame.dart       Khung quét + tia laser chuyển động
widgets/common.dart           AppCard, các nút, FeatureScaffold, InfoNote, bảng ⓘ
screens/splash_screen.dart    Đề mở đầu (afgprogrammer splash)
screens/onboarding_screen.dart Giới thiệu (afgprogrammer app intro)
screens/home_shell.dart       Khung 3 tab + tab Cài đặt
screens/home_screen.dart      Tab Trang chủ
screens/camera_screen.dart    Đề tài 1
screens/simple_scanner_screen.dart  Đề tài 2
screens/mobile_scanner_screen.dart  Đề tài 3
screens/mlkit_scanner_screen.dart   Đề tài 4
screens/document_scanner_screen.dart + doc_crop_screen.dart  Đề tài 5
screens/result_screen.dart, history_screen.dart (tab Lịch sử)
```

## Kiểm thử

Chạy `flutter test` trong thư mục `scan_studio` (41 test):
- Unit test: nhận diện loại nội dung, JSON lịch sử, chống ghi trùng lịch sử.
- Widget test: dựng 9 màn hình × 2 theme (Sáng/Tối) × 2 kích thước màn hình (411×891 và 360×640) với font thật, kiểm tra không bị tràn layout; chuyển tab, đổi theme, nút Back giữa các tab.
