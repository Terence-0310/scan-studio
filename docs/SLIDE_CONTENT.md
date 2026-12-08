# Nội dung slide thuyết trình – Scan Studio 2.0

Bộ slide gồm 15 trang, mỗi trang có lời nói gợi ý. Bản trình chiếu: `ScanStudio_ThuyetTrinh.pptx` (có ghi chú người nói) và `ScanStudio_ThuyetTrinh.pdf` ở thư mục gốc.
Số liệu trong slide lấy từ [TEST_REPORT.md](TEST_REPORT.md); code mẫu trích từ mã nguồn (giống Chế độ báo cáo trong app).

> Trang bìa để trống **Lớp** và **Giảng viên hướng dẫn**: điền trước khi báo cáo.

## Slide 1 – Scan Studio 2.0

- Chủ đề 10: Quét mã / Camera · 5 đề tài trong một ứng dụng Flutter, chạy offline
- Sinh viên: Nguyễn Đức Anh Tài – MSSV 2280602799
- Lớp: [Mã lớp]
- Giảng viên hướng dẫn: [Tên giảng viên]

Ảnh: Màn hình splash của Scan Studio với logo quét mã; Trang chủ Scan Studio giao diện tối: banner Quét nhanh, thống kê và 5 thẻ công cụ.

**Lời nói:** Chào thầy cô và các bạn. Em là Nguyễn Đức Anh Tài, MSSV 2280602799. Đề tài của em là Chủ đề 10: Quét mã và Camera. Em gộp cả 5 đề tài vào một ứng dụng Flutter tên Scan Studio. Đây là phiên bản 2.0: dữ liệu chuyển sang SQLite, thêm kho tài liệu PDF, chế độ báo cáo ngay trong app và bộ test lớn hơn. App chạy hoàn toàn offline, không cần đăng nhập hay máy chủ.

## Slide 2 – Nội dung trình bày

- 01 – Giới thiệu – Tổng quan 5 đề tài, điểm mới của bản 2.0, kiến trúc – Slide 3–4
- 02 – 5 đề tài – Camera, Simple Barcode Scanner, Mobile Scanner, ML Kit Barcode, Document Scanner – Slide 5–9
- 03 – Ứng dụng hoàn chỉnh – So sánh, dữ liệu SQLite, bảo mật và chế độ báo cáo, kiểm thử và giới hạn – Slide 10–13
- 04 – Demo và kết luận – Kịch bản demo 7 phút, tổng kết và hỏi đáp – Slide 14–15

**Lời nói:** Phần trình bày gồm 4 phần. Khi thầy cô hỏi về phần nào, em bấm vào tên mục để chuyển tới slide đó.

## Slide 3 – 5 đề tài, 1 ứng dụng

- 1 – Camera – camera – Chụp ảnh, quay video (micro tuỳ chọn), flash, zoom, chạm lấy nét, hẹn giờ
- 2 – Simple Barcode Scanner – simple_barcode_scanner – Quét 1 lần hoặc liên tục bằng màn hình có sẵn; kiểm tra Play Services
- 3 – Mobile Scanner – mobile_scanner – Quét realtime, vùng quét, chống trùng, chọn mã khi ảnh có nhiều mã
- 4 – ML Kit Barcode – google_mlkit_barcode_scanning – Nhiều mã trong 1 ảnh, khung đánh số, đo thời gian, 9 ảnh mẫu offline
- 5 – Document Scanner – google_mlkit_document_scanner – Engine Google + engine tích hợp: 4 góc, nắn thẳng, bộ lọc, PDF A4 lưu lâu dài
- Mới ở 2.0: SQLite thay SharedPreferences · tab Tài liệu · Chế độ báo cáo · Kiểm tra khả năng demo · 147 test.

**Lời nói:** Chủ đề 10 có 5 đề tài, mỗi đề tài là một package Flutter; trang chủ có 5 thẻ tương ứng. Bản 2.0 không làm lại từ đầu mà nâng cấp bản 1.0: lịch sử chuyển từ SharedPreferences sang SQLite và được tự chuyển dữ liệu cũ một lần, thêm tab Tài liệu lưu PDF lâu dài, thêm Chế độ báo cáo trong phần Cài đặt và màn hình Kiểm tra khả năng demo.

## Slide 4 – Kiến trúc và công nghệ

- Giao diện – screens/ (mỗi tính năng một thư mục) · widgets/ dùng chung
- Controller – HistoryController · DocumentsController (ValueNotifier)
- Repository + SQLite – AppDatabase (migration) · ScanRepository · DocumentRepository
- Service + Plugin – DocProcessing (Isolate) · Export · Platform (MethodChannel) · 5 plugin
- Engine tài liệu tự viết – services/doc_processing.dart: dò viền, nắn phối cảnh, 4 bộ lọc, ghép PDF A4. Chạy bằng Isolate.run nên giao diện không bị giật.
- Cấu hình Android – minSdk 24 · compileSdk 37 · version 2.0.0+2 · emulator Pixel API 36
- Công nghệ: Flutter 3.50 · Dart 3.14 · Material 3 · sqflite · permission_handler · image + pdf · printing · share_plus · gal

**Lời nói:** Bản 2.0 tách app thành các lớp rõ ràng. Màn hình chỉ gọi controller; controller dùng ValueNotifier để báo giao diện vẽ lại; repository là nơi duy nhất làm việc với SQLite, có migration theo phiên bản. Phần xử lý ảnh tài liệu chạy trong Isolate để không chặn giao diện. Kênh MethodChannel dùng để hỏi Android xem máy có Play Store thật hay không.

## Slide 5 – Camera

- Ảnh và video; flash, zoom, chạm lấy nét, hẹn giờ 3/10 giây
- Chỉ xin quyền micro khi quay video có tiếng; từ chối → quay không tiếng
- App xuống nền: dừng quay và giải phóng camera; quay lại thì mở lại
- Thư viện phiên: phát video, lưu máy (gal), chia sẻ, xoá
- camera ^0.12.2

```dart
var audio = _videoMode && _withAudio;
if (audio) {
  final status = await Permission.microphone.request();
  if (!status.isGranted) audio = false; // rút gọn
}
final controller = CameraController(
  _cameras[_cameraIndex], ResolutionPreset.high,
  enableAudio: audio,
  imageFormatGroup: ImageFormatGroup.jpeg);
await controller.initialize();
```

Ảnh: Màn hình Camera của app: thanh zoom, chế độ Ảnh/Video, hẹn giờ, nút chụp, thư viện và đổi camera.

**Lời nói:** Đề tài 1 dùng package camera chính thức. Code trên trích từ camera_screen.dart, chỉ rút gọn phần xử lý khi từ chối. Ở bản 2.0 em sửa một lỗi: trước đây từ chối quyền micro làm app hỏi lại liên tục. Bây giờ chế độ Ảnh không bao giờ hỏi micro; sang Video có tiếng thì hỏi đúng một lần, từ chối thì app tự chuyển sang quay video không tiếng và báo cho người dùng.

## Slide 6 – Simple Barcode Scanner

- Một hàm mở màn hình quét có sẵn, trả về chuỗi; “-1” khi huỷ
- Quét liên tục bằng Stream; mỗi lúc chỉ 1 phiên, huỷ thì không lưu
- Package không trả loại mã → app ghi “KHÔNG RÕ”, không đoán
- Tự phát hiện máy thiếu Play Services / Play Store và cảnh báo rõ
- simple_barcode_scanner ^0.6.1

```dart
final res = await SimpleBarcodeScanner.scanBarcode(
  context,
  barcodeAppBar: _appBar,
  lineColor: '#0D9488',
  cancelButtonText: 'Huỷ',
  isShowFlashIcon: true,
  scanType: _scanType,
  cameraFace: _cameraFace,
  delayMillis: 500,
);
```

Ảnh: Màn hình Simple Barcode Scanner trên Android: cảnh báo máy chưa có Play Services, nút Dùng máy quét khác, Quét 1 lần và Liên tục; Bản Web của Simple Barcode Scanner quét bằng webcam, kết quả https://www.hutech.edu.vn.

**Lời nói:** simple_barcode_scanner là cách nhanh nhất: gọi một hàm là có màn hình quét. Trên Android package cần module tải qua Google Play. Emulator Google APIs chỉ có gói LicenseChecker giả tên Play Store, nên bản 2.0 kiểm tra Play Store có mở được thật hay không qua MethodChannel và hiện cảnh báo khi máy thiếu Play Services. App không bao giờ tự đổi sang engine khác; nút Mobile Scanner chỉ để so sánh và ghi rõ là engine khác. Để demo đúng package này em dùng bản Web, như ảnh bên phải.

## Slide 7 – Mobile Scanner

- Widget nhúng vào giao diện; model gói kèm nên chạy offline
- Vùng quét, đèn, zoom, đổi camera, chạm lấy nét
- Quét liên tục: cùng một mã trong 3 giây chỉ tính 1 lần
- Ảnh thư viện có nhiều mã → bảng cho chọn mã muốn xem
- mobile_scanner ^7.5.0

```dart
final _controller = MobileScannerController(
  detectionSpeed: DetectionSpeed.normal,
  formats: const [BarcodeFormat.all]);
MobileScanner(
  controller: _controller,
  scanWindow: scanRect,
  tapToFocus: true,
  useAppLifecycleState: !_paused,
  onDetect: _onDetect,
)
```

Ảnh: Màn hình Quét mã (Mobile Scanner): khung quét, chế độ Một lần / Liên tục, thanh zoom và 3 nút icon Thư viện, Đèn, Đổi camera; Ảnh có 4 mã: bảng cho chọn mã muốn xem.

**Lời nói:** mobile_scanner là widget nhúng thẳng vào giao diện, nên em tự vẽ khung quét và các nút. Khi đang xem kết quả, camera tạm dừng và không tự bật lại lúc app quay về từ nền. Chế độ liên tục có bộ lọc chống trùng 3 giây. Khi chọn ảnh từ thư viện có nhiều mã, app không tự lấy mã đầu tiên mà cho người dùng chọn. Liên kết chỉ mở sau khi xác nhận và chỉ nhận http hoặc https.

## Slide 8 – Google ML Kit Barcode

- Xử lý on-device, không cần mạng; xoay ảnh theo EXIF trước khi nhận
- Nhiều mã trong 1 ảnh, khung đánh số (ảnh mẫu: 4 mã, khoảng 200 ms)
- 9 ảnh mẫu offline, có cả ảnh mờ và ảnh không có mã: báo đúng kết quả thật
- Tách dữ liệu Wi‑Fi, vCard, URL...; mật khẩu Wi‑Fi bị che
- google_mlkit_barcode_scanning ^1.0.3

```dart
final _scanner = BarcodeScanner(
  formats: [BarcodeFormat.all]);

final sw = Stopwatch()..start();
final result = await _scanner.processImage(
  InputImage.fromFilePath(path));
sw.stop(); // thời gian xử lý
```

Ảnh: Màn hình ML Kit: ảnh Nhiều mã với 4 khung đánh số và dòng Tìm thấy 4 mã kèm thời gian xử lý.

**Lời nói:** ML Kit Barcode là API xử lý ảnh: đưa vào một ảnh, nhận về danh sách mã kèm toạ độ. Em đo thời gian bằng Stopwatch; với ảnh mẫu 4 mã trên emulator khoảng 200 mili giây. Ảnh mờ và ảnh không có mã cho thấy app báo đúng kết quả thật, không bịa dữ liệu. Ở bản 2.0, mật khẩu Wi‑Fi không còn hiện trong thẻ kết quả và lịch sử; phải bấm biểu tượng mắt mới xem được.

## Slide 9 – Document Scanner

- Engine Google: giao diện quét có sẵn, cần module Play Services
- Engine tích hợp: tự dò viền, kéo 4 góc, nắn phối cảnh
- 4 bộ lọc: Gốc, Làm rõ, Xám, Đen trắng; nhiều trang, sắp xếp, xoay
- Lưu vào SQLite + PDF A4; đổi tên, xem trước, chia sẻ ở tab Tài liệu
- google_mlkit_document_scanner ^0.7.2

```dart
final scanner = DocumentScanner(
  options: DocumentScannerOptions(
    documentFormats: {DocumentFormat.jpeg},
    mode: _mode,
    pageLimit: _pageLimit.round(),
    isGalleryImport: _galleryImport));
// Engine tích hợp:
_results[f] = await DocProcessing.warp(
  _prepared!.bytes, _corners, f);
```

Ảnh: Căn chỉnh 4 góc: tờ giấy bị nghiêng với 4 chấm ở góc và nút Cắt và nắn thẳng; Chi tiết tài liệu 2 trang với bộ lọc Làm rõ và Xám, nút Xem PDF và Chia sẻ.

**Lời nói:** Đề tài 5 có hai engine. Engine Google cần tải module qua Play Services nên trên máy không có Play Store app tự chọn engine tích hợp làm mặc định và ghi rõ lý do. Engine tích hợp do em viết: dò 4 góc, cho kéo chỉnh, nắn phối cảnh, chọn bộ lọc, rồi ghép các trang thành PDF khổ A4. Ở bản 2.0 tài liệu được lưu lâu dài trong SQLite; có thể đổi tên, sửa trang và dựng lại PDF.

## Slide 10 – Ba cách quét mã trong Flutter

| Tiêu chí | simple_barcode_scanner | mobile_scanner | ML Kit Barcode |
| --- | --- | --- | --- |
| Cách dùng | Gọi 1 hàm, màn hình có sẵn | Widget nhúng vào giao diện | API xử lý ảnh, tự dựng giao diện |
| Đầu vào | Camera | Camera realtime, ảnh thư viện | Ảnh (InputImage) |
| Kết quả trả về | Chuỗi, không có loại mã | Giá trị, định dạng, toạ độ góc | Giá trị, loại dữ liệu, khung bao |
| Nhiều mã cùng lúc | Không | Có | Có, kèm khung bao |
| Tuỳ biến giao diện | Ít | Nhiều | Toàn quyền |
| Máy không có Play Store | Không nhận mã (Android) | Chạy tốt | Chạy tốt |
| Phù hợp | Làm prototype nhanh | App quét mã thực tế | Phân tích ảnh, nhiều mã |

- Cần nhanh thì dùng simple_barcode_scanner; làm app thật thì dùng mobile_scanner; cần xử lý ảnh thì dùng ML Kit.

**Lời nói:** Đề tài 2, 3 và 4 đều quét mã nhưng ở ba mức khác nhau. simple_barcode_scanner nhanh nhất nhưng chỉ trả về chuỗi. mobile_scanner cân bằng, tự thiết kế được giao diện. ML Kit cho quyền kiểm soát cao nhất: nhiều mã, toạ độ khung và dữ liệu đã tách. Bảng đầy đủ có trong Chế độ báo cáo của app và trong FEATURE_COMPARISON.md.

## Slide 11 – SQLite, lịch sử và tài liệu

- SQLite có migration: bảng lịch sử, tài liệu, trang; chỉ mục cho tìm kiếm và lọc
- Chuyển dữ liệu bản 1.0: lịch sử cũ tự sang SQLite một lần, chạy lại không nhân đôi
- Lịch sử: tìm kiếm, lọc ngày / công cụ / yêu thích, chọn nhiều, vuốt xoá có hoàn tác, xuất CSV/JSON
- Tab Tài liệu: PDF còn sau khi tắt app; đổi tên, sửa trang, xem trước, chia sẻ

Ảnh: Tab Lịch sử với ô tìm kiếm, chip lọc; mã Wi-Fi chỉ hiện tên mạng; Tab Tài liệu với một tài liệu 2 trang.

**Lời nói:** Bản 1.0 lưu lịch sử bằng SharedPreferences dạng JSON. Bản 2.0 chuyển sang SQLite có số phiên bản và migration. Lần đầu mở bản 2.0, lịch sử cũ được chuyển sang một lần; chạy lại không bị nhân đôi, điều này có test riêng. Lịch sử có tìm kiếm, bộ lọc, chọn nhiều và xuất CSV mở đúng tiếng Việt trong Excel. Tài liệu quét được lưu lâu dài ở tab Tài liệu.

## Slide 12 – An toàn và báo cáo

- Kết quả quét an toàn – Không tự mở gì; liên kết phải xác nhận, chỉ nhận http/https; mật khẩu Wi‑Fi bị che ở mọi danh sách
- Chế độ báo cáo – 5 chủ đề × 14 mục, code trích nguyên văn (có test đối chiếu), bảng so sánh, 36 câu hỏi vấn đáp
- Kiểm tra khả năng demo – Đạt / Lưu ý / Lỗi / Chưa KT; không ghi “Đạt” cho mục chưa thực sự chạy
- Giao diện – Material 3 Sáng / Tối / Tự động, font Be Vietnam Pro; splash và onboarding dựa trên repo của afgprogrammer (Apache-2.0)

Ảnh: Kết quả mã Wi-Fi: tên mạng hiện rõ, mật khẩu bị che bằng dấu chấm; Chế độ báo cáo: danh sách 5 chủ đề, bảng so sánh, câu hỏi vấn đáp, bộ mã mẫu offline.

**Lời nói:** Mã QR có thể chứa liên kết độc hại, nên app không tự mở gì sau khi quét. Liên kết phải được xác nhận, hiện tên miền và chỉ chấp nhận http, https. Mật khẩu Wi‑Fi bị che trong thẻ kết quả, lịch sử và danh sách quét liên tục. Chế độ báo cáo nằm trong Cài đặt; đoạn code trong đó được test kiểm tra là vẫn còn trong mã nguồn, nên tài liệu không lệch với code. Giao diện splash và onboarding dựa trên hai repo của afgprogrammer theo giấy phép Apache 2.0.

## Slide 13 – Kiểm thử và giới hạn đã biết

- Migration SQLite và chuyển dữ liệu 1.0 không nhân đôi; 16 màn hình × 2 giao diện × 2 cỡ không tràn
- Lỗi đã sửa: nhận nhầm Play Store, Back ở chế độ stream, hỏi micro lặp, lộ mật khẩu Wi‑Fi, tên bộ lọc thô
- Chưa kiểm tra: quét QR bằng camera thật, engine Google trên máy có Play Store, bản Web trên trình duyệt
- Emulator Google APIs không có Play Store → đề tài 2 (Android) và engine Google của đề tài 5 không chạy; app báo rõ
- 147 – test tự động đều đạt: 78 unit/repository + 69 widget
- 4 – integration test chạy trên emulator: SQLite, ML Kit, PDF, 4 tab
- 26 – ca test thủ công; tìm và sửa 5 lỗi (B1–B5)

**Lời nói:** Em có 147 test tự động chạy trên máy tính, gồm test repository dùng SQLite thật qua sqflite_common_ffi, test migration và test giao diện. 4 integration test chạy trên emulator với SQLite và ML Kit thật. Kiểm thử thủ công 26 ca trên bản release giúp em tìm ra 5 lỗi và đã sửa hết. Những gì chưa kiểm tra được em ghi rõ trong TEST_REPORT và KNOWN_LIMITATIONS, không ghi là đạt.

## Slide 14 – Kịch bản demo khoảng 7 phút

- 01 – Mở đầu – Splash, Trang chủ, 4 tab
- 02 – ML Kit Barcode – Nhiều mã, Wi‑Fi (che mật khẩu), Không có mã, Ảnh mờ
- 03 – Mobile Scanner – Quét nhanh, xác nhận liên kết, Liên tục, ảnh nhiều mã
- 04 – Document Scanner – 4 góc, bộ lọc, 2 trang, lưu, PDF A4, tab Tài liệu
- 05 – Camera – Chạm lấy nét, hẹn giờ, Video, phát lại
- 06 – Simple Barcode Scanner – Cảnh báo khi thiếu Play Services, bản Web với webcam
- 07 – Lịch sử – Tìm kiếm, lọc, chọn nhiều, xuất CSV
- 08 – Chế độ báo cáo – 14 mục mỗi đề tài, so sánh, vấn đáp
- 09 – Kiểm tra khả năng demo – Đạt / Lưu ý / Lỗi / Chưa KT ngay trên máy

**Lời nói:** Trước giờ báo cáo: chạy CHECK_ENVIRONMENT.bat, mở emulator, cài app bằng CAI_APK_NHANH.bat, mở sẵn bản Web bằng CHAY_WEB_SIMPLE_SCANNER.bat, rồi vào Kiểm tra khả năng demo. Nếu thiếu thời gian, ưu tiên bước 2, 3 và 4. Nếu camera emulator không có hình, dùng ảnh mẫu của ML Kit và nút Thư viện của Mobile Scanner. Kịch bản chi tiết nằm trong docs/DEMO_SCRIPT.md.

## Slide 15 – Cảm ơn thầy cô và các bạn đã lắng nghe

- 5 đề tài, 1 ứng dụng offline – Camera, 3 cách quét mã và quét tài liệu; dữ liệu lưu SQLite trên máy
- Trung thực khi thiếu Play Store – App phát hiện và báo rõ, không tự đổi engine, không bịa kết quả
- Kiểm thử có số liệu – 147 test tự động, 4 integration test, 26 ca thủ công, 5 lỗi đã sửa
- Mời thầy cô và các bạn đặt câu hỏi

**Lời nói:** Tóm lại, bản 2.0 gộp 5 đề tài vào một app chạy offline, lưu dữ liệu bằng SQLite, an toàn với nội dung mã quét và có bộ test đầy đủ. Hướng phát triển: kiểm tra trên điện thoại thật có Google Play, thêm tạo mã QR và nhận dạng chữ cho tài liệu. Em xin cảm ơn và sẵn sàng trả lời câu hỏi.
