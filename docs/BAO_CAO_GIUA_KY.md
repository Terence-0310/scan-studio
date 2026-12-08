<div align="center">

**TRƯỜNG ĐẠI HỌC CÔNG NGHỆ TP.HCM – HUTECH**

**MÔN: LẬP TRÌNH THIẾT BỊ DI ĐỘNG**

---

# BÁO CÁO GIỮA KỲ

## CHỦ ĐỀ 10: QUÉT MÃ / CAMERA

### Ứng dụng **Scan Studio 2.0**

| | |
| --- | --- |
| Sinh viên thực hiện | **Nguyễn Đức Anh Tài** |
| MSSV | **2280602799** |
| Giảng viên hướng dẫn | ……………………………… |
| Lớp | ……………………………… |
| Phiên bản ứng dụng | 2.0.0 (build 2) |
| Mã nguồn | https://github.com/Terence-0310/scan-studio |

TP. Hồ Chí Minh, tháng 12 năm 2026

</div>

---

## Mục lục

1. Giới thiệu đề tài
2. Phân tích yêu cầu
3. Thiết kế hệ thống (kiến trúc, use case, hoạt động, tuần tự, lớp, ER)
4. Năm chủ đề: package, nguyên lý, code, ưu/nhược điểm
5. So sánh các package quét mã
6. Bảo mật và quyền riêng tư
7. Kiểm thử
8. Kết quả đạt được, giới hạn và hướng phát triển
9. Tài liệu tham khảo

---

## 1. Giới thiệu đề tài

**Chủ đề 10 – Quét mã / Camera** gồm 5 đề tài nhỏ, mỗi đề tài là một package Flutter:

| # | Đề tài | Package |
| --- | --- | --- |
| 1 | Camera | `camera` |
| 2 | Simple Barcode Scanner | `simple_barcode_scanner` |
| 3 | Mobile Scanner | `mobile_scanner` |
| 4 | Google's ML Kit Barcode | `google_mlkit_barcode_scanning` |
| 5 | Document Scanner | `google_mlkit_document_scanner` |

Thay vì 5 app rời rạc, **Scan Studio** gộp cả 5 đề tài vào **một ứng dụng hoàn chỉnh**. Các phần dùng chung:
- Lịch sử quét lưu trong SQLite.
- Kho tài liệu PDF.
- Màn hình kết quả hiểu nội dung mã (liên kết, Wi-Fi, danh bạ, SMS…).
- Chế độ báo cáo để trình bày ngay trên điện thoại.

App chạy **hoàn toàn offline**: không cần đăng nhập, không gửi dữ liệu lên máy chủ.

**Mục tiêu học tập**
- Hiểu cách Flutter giao tiếp với phần cứng (camera) và thư viện native (Google ML Kit) qua platform channel.
- So sánh 3 cách tiếp cận quét mã: màn hình dựng sẵn, widget realtime, phân tích ảnh tĩnh.
- Xử lý quyền, vòng đời camera, tác vụ nặng (Isolate) và lưu trữ cục bộ có cấu trúc (SQLite).

## 2. Phân tích yêu cầu

### 2.1. Yêu cầu chức năng

| Mã | Yêu cầu |
| --- | --- |
| F1 | Chụp ảnh, quay video (có/không tiếng), đổi camera, flash, zoom, chạm lấy nét, hẹn giờ; xem, lưu, chia sẻ, xoá |
| F2 | Quét mã bằng `simple_barcode_scanner` (1 lần và liên tục); không lưu kết quả huỷ/rỗng; báo rõ khi engine không có |
| F3 | Quét realtime bằng `mobile_scanner`: vùng quét, đèn, zoom, đổi camera, quét ảnh thư viện, quét liên tục chống trùng |
| F4 | Nhận diện nhiều mã trong 1 ảnh bằng ML Kit, vẽ khung đánh số, đo thời gian xử lý, xử lý EXIF |
| F5 | Quét tài liệu bằng 2 engine (Google ML Kit / tích hợp), chỉnh 4 góc, nắn phối cảnh, bộ lọc, nhiều trang, xuất PDF A4 |
| F6 | Lịch sử: tìm kiếm, lọc theo ngày/công cụ/yêu thích, xoá 1/nhiều/tất cả, xuất CSV/JSON |
| F7 | Kho tài liệu: đổi tên, sắp xếp/xoá trang, xem trước, chia sẻ PDF |
| F8 | Kết quả: nhận diện loại nội dung, hành động phù hợp, xác nhận trước khi mở ra ngoài |
| F9 | Giao diện Sáng/Tối/Hệ thống, onboarding lần đầu, chế độ báo cáo, kiểm tra khả năng demo |

### 2.2. Yêu cầu phi chức năng

- **Offline**, không backend, không thu thập dữ liệu.
- Không giật giao diện: xử lý ảnh/PDF chạy trong Isolate.
- An toàn: không tự mở liên kết, chặn scheme lạ, che mật khẩu Wi-Fi, không ghi nội dung quét vào log.
- Bền vững dữ liệu: migration có phiên bản, transaction, khoá ngoại.
- Kiểm thử tự động ≥ 60 test có ý nghĩa.

## 3. Thiết kế hệ thống

### 3.1. Kiến trúc phân lớp

```mermaid
flowchart LR
  UI[screens / widgets] --> CT[controllers<br/>ValueNotifier]
  UI --> SV[services<br/>DocProcessing, Export, Platform]
  CT --> RP[repositories]
  RP --> DB[(SQLite)]
  RP --> FS[(Thư mục tài liệu)]
  SV -->|Isolate.run| IMG[image + pdf]
  SV -->|MethodChannel| NATIVE[MainActivity.kt<br/>GoogleApiAvailability]
```

Chi tiết: [ARCHITECTURE.md](ARCHITECTURE.md).

### 3.2. Biểu đồ use case

```mermaid
flowchart LR
  U((Người dùng))
  subgraph App["Scan Studio"]
    UC1([Chụp ảnh / quay video])
    UC2([Quét mã 1 lần / liên tục])
    UC3([Quét mã từ ảnh thư viện])
    UC4([Nhận diện nhiều mã trong ảnh])
    UC5([Quét tài liệu → PDF])
    UC6([Xem kết quả & thực hiện hành động])
    UC7([Quản lý lịch sử])
    UC8([Quản lý tài liệu])
    UC9([Xuất CSV / JSON])
    UC10([Đổi giao diện])
    UC11([Chế độ báo cáo & kiểm tra demo])
  end
  U --- UC1 & UC2 & UC3 & UC4 & UC5 & UC7 & UC8 & UC10 & UC11
  UC2 -. include .-> UC6
  UC3 -. include .-> UC6
  UC4 -. include .-> UC6
  UC7 -. extend .-> UC9
```

### 3.3. Biểu đồ hoạt động – quét mã đến lưu lịch sử

```mermaid
flowchart TD
  A([Bắt đầu]) --> B{Có quyền camera?}
  B -- chưa --> C[Xin quyền]
  C -- từ chối --> E[Hiện hướng dẫn mở Cài đặt] --> Z([Kết thúc])
  C -- cho phép --> D
  B -- có --> D[Mở camera / chọn ảnh]
  D --> F{Phát hiện mã?}
  F -- không --> D
  F -- có --> G{Chế độ liên tục?}
  G -- có --> H{Trùng trong 3 giây?}
  H -- có --> D
  H -- không --> I[Thêm vào danh sách phiên]
  I --> J
  G -- không --> K[Tạm dừng camera]
  K --> J{Nội dung rỗng / huỷ?}
  J -- có --> D
  J -- không --> L[HistoryController.add]
  L --> M{Cùng mã + công cụ<br/>trong 60 giây?}
  M -- có --> N[Cập nhật thời gian]
  M -- không --> O[INSERT scan_records]
  N & O --> P[Màn hình kết quả<br/>không tự mở gì]
  P --> Z
```

### 3.4. Biểu đồ tuần tự – lưu tài liệu

```mermaid
sequenceDiagram
  actor U as Người dùng
  participant S as DocumentScannerScreen
  participant DP as DocProcessing (Isolate)
  participant DC as DocumentsController
  participant DR as DocumentRepository
  participant DB as SQLite
  U->>S: Chọn ảnh / chụp trang
  S->>DP: prepare(path) – xoay EXIF, dò 4 góc
  DP-->>S: PreparedImage(bytes, corners)
  U->>S: Kéo góc, chọn bộ lọc
  S->>DP: warp(bytes, corners, filter)
  DP-->>S: ảnh đã nắn
  U->>S: Lưu, đặt tên
  S->>DC: create(title, engine, drafts)
  DC->>DR: create(...)
  DR->>DR: chép ảnh vào doc_<id>/
  DR->>DP: buildPdf(pages) – A4
  DR->>DB: transaction: INSERT documents + document_pages
  alt lỗi bất kỳ
    DR->>DR: xoá thư mục vừa tạo
    DR-->>S: AppException (thông báo tiếng Việt)
  else thành công
    DR-->>DC: ScanDocument
    DC-->>S: cập nhật tab Tài liệu
  end
```

### 3.5. Biểu đồ lớp (rút gọn)

```mermaid
classDiagram
  class ScanRecord {
    +int? id
    +String value
    +String format
    +String source
    +DateTime time
    +ContentType type
    +bool isFavorite
    +toMap() / fromMap()
    +copyWith()
  }
  class ScanDocument {
    +int? id
    +String title
    +String filePath
    +int pageCount
    +DocEngine engine
    +List~DocumentPage~ pages
  }
  class DocumentPage {
    +int? id
    +String imagePath
    +int pageOrder
    +String filterType
  }
  class AppDatabase {
    +Database db
    +open()
    -_migrations
  }
  class ScanRepository {
    +insert() search() setFavorite()
    +delete() deleteMany() clear()
  }
  class DocumentRepository {
    +create() getAll() rename()
    +reorderPages() deletePage() rebuildPdf()
  }
  class HistoryController {
    +ValueNotifier records
    +add() toggleFavorite() remove() clear()
  }
  class DocumentsController {
    +ValueNotifier documents
  }
  class ContentParser {
    +detect() parseWifi() parseContact()
    +safeWebUri()
  }
  ScanDocument "1" *-- "many" DocumentPage
  ScanRepository --> AppDatabase
  DocumentRepository --> AppDatabase
  HistoryController --> ScanRepository
  DocumentsController --> DocumentRepository
  ScanRecord ..> ContentParser
```

### 3.6. Sơ đồ ER

```mermaid
erDiagram
  scan_records {
    INTEGER id PK
    TEXT raw_value
    TEXT format
    TEXT content_type
    TEXT source
    INTEGER created_at
    INTEGER is_favorite
  }
  documents {
    INTEGER id PK
    TEXT title
    TEXT file_path
    INTEGER page_count
    INTEGER file_size
    INTEGER created_at
    INTEGER updated_at
    TEXT engine
  }
  document_pages {
    INTEGER id PK
    INTEGER document_id FK
    TEXT image_path
    INTEGER page_order
    TEXT filter_type
  }
  documents ||--o{ document_pages : "có"
```

Chỉ mục, migration và quy tắc chuyển dữ liệu từ bản 1.0: [DATABASE.md](DATABASE.md).

## 4. Năm chủ đề

> Phần này sinh tự động từ nội dung **Chế độ báo cáo** trong app (`report_content.dart`). Đoạn code được trích nguyên văn và có test kiểm tra vẫn khớp với mã nguồn.

### 4.1. Camera

**1. Giới thiệu.** Package camera là plugin chính thức của nhóm Flutter, cho phép hiển thị khung hình camera trực tiếp trong giao diện Flutter, chụp ảnh và quay video.

**2. Mục đích sử dụng.** Tự xây dựng màn hình camera theo ý mình: vị trí nút, chế độ ảnh/video, flash, zoom, hẹn giờ, chạm lấy nét.

**3. Package sử dụng.** `camera` – https://pub.dev/packages/camera

**4. Cách cài đặt.**

```yaml
flutter pub add camera   # đang dùng ^0.12.2
```

**5. Quyền Android.**

- android.permission.CAMERA — bắt buộc để mở camera.
- android.permission.RECORD_AUDIO — chỉ khi quay video có tiếng. App tạo CameraController với enableAudio = false khi chụp ảnh nên không hỏi quyền micro.

**6. Class & method quan trọng.**

- availableCameras() — liệt kê camera trước/sau của thiết bị.
- CameraController — điều khiển 1 camera: initialize(), takePicture(), startVideoRecording(), stopVideoRecording(), setFlashMode(), setZoomLevel(), setFocusPoint(), dispose().
- CameraPreview — widget hiển thị khung hình trực tiếp.
- CameraException — lỗi có mã (CameraAccessDenied, AudioAccessDenied...).
- WidgetsBindingObserver.didChangeAppLifecycleState — nhả camera khi app xuống nền, mở lại khi quay về.

**7. Nguyên lý hoạt động.** Plugin gọi API camera của hệ điều hành (CameraX trên Android) qua platform channel. Khung hình được đưa vào một Texture của Flutter nên CameraPreview hiển thị mượt như một widget bình thường. Mỗi thao tác (chụp, quay) là một Future trả về XFile.

**8. Luồng xử lý.**

```mermaid
flowchart LR
  S0["Mở màn hình → availableCameras()"]
  S1["Tạo CameraController (enableAudio chỉ bật ở chế độ VIDEO)"]
  S2["await initialize() → hiển thị CameraPreview"]
  S3["Người dùng chụp: (hẹn giờ) → takePicture() → XFile"]
  S4["Hoặc quay: startVideoRecording() … stopVideoRecording()"]
  S5["App xuống nền: dừng quay, dispose(); quay lại: khởi tạo lại"]
  S6["Thư viện: xem / phát video / lưu máy (gal) / chia sẻ / xoá"]
  S0 --> S1
  S1 --> S2
  S2 --> S3
  S3 --> S4
  S4 --> S5
  S5 --> S6
```

**9. Code mẫu (trích nguyên văn từ mã nguồn).**

`lib/screens/camera/camera_screen.dart` – Tạo và khởi tạo controller

```dart
final controller = CameraController(
  _cameras[_cameraIndex],
  ResolutionPreset.high,
  // Chỉ bật micro ở chế độ VIDEO có ghi âm → chụp ảnh không cần quyền Micro.
  enableAudio: _videoMode && _withAudio,
  imageFormatGroup: ImageFormatGroup.jpeg,
);
try {
  await controller.initialize();
```

`lib/screens/camera/camera_screen.dart` – Chụp ảnh

```dart
final file = await c.takePicture();
```

**10. Ưu điểm.**

- Tuỳ biến giao diện hoàn toàn.
- Chụp ảnh và quay video trong cùng một package chính thức.
- Điều khiển chi tiết: flash, zoom, lấy nét, phơi sáng.

**11. Nhược điểm.**

- Phải tự quản lý vòng đời (initialize/dispose, app xuống nền).
- Không có sẵn nhận diện mã — cần kết hợp ML Kit nếu muốn quét.
- Mỗi thiết bị hỗ trợ khác nhau (flash, focus point) → phải kiểm tra.

**12. Ứng dụng thực tế.**

- Chụp ảnh hồ sơ, chứng từ trong app ngân hàng, giao hàng.
- Quay video ngắn, điểm danh bằng ảnh.

**13. Chạy demo.** Trong app: Trang chủ → thẻ "Camera" (hoặc Cài đặt → Chế độ thuyết trình → Chủ đề 1 → "Mở Camera"). Kịch bản chi tiết: [DEMO_SCRIPT.md](DEMO_SCRIPT.md).

**14. Câu hỏi vấn đáp.** 6 câu – xem [CAU_HOI_VAN_DAP.md](CAU_HOI_VAN_DAP.md).

### 4.2. Simple Barcode Scanner

**1. Giới thiệu.** simple_barcode_scanner cung cấp màn hình quét hoàn chỉnh chỉ bằng một lời gọi hàm, trả về chuỗi nội dung của mã.

**2. Mục đích sử dụng.** Thêm chức năng quét mã nhanh nhất có thể, không cần tự thiết kế giao diện camera.

**3. Package sử dụng.** `simple_barcode_scanner` – https://pub.dev/packages/simple_barcode_scanner

**4. Cách cài đặt.**

```yaml
flutter pub add simple_barcode_scanner   # đang dùng ^0.6.1
```

**5. Quyền Android.**

- android.permission.CAMERA — package tự xin khi mở màn hình quét.
- Trên Android cần Google Play Services + Play Store để tải module nhận diện (Google Mobile Vision).

**6. Class & method quan trọng.**

- SimpleBarcodeScanner.scanBarcode() — mở màn hình quét, trả về Future<String?>; "-1" nghĩa là người dùng huỷ.
- SimpleBarcodeScanner.streamBarcode() — quét liên tục, trả về Stream<String>.
- ScanType (defaultMode / qr / barcode), CameraFace (back / front).
- BarcodeAppBar — tuỳ chỉnh thanh tiêu đề màn hình quét.
- RouteAware.didPopNext — app biết khi màn hình quét đóng để kết thúc phiên.

**7. Nguyên lý hoạt động.** Package đẩy (push) một route chứa camera và bộ nhận diện native. Khi đọc được mã, route trả chuỗi về qua Navigator.pop (quét 1 lần) hoặc thêm vào StreamController (quét liên tục). Package KHÔNG trả về loại mã nên app ghi định dạng là "KHÔNG RÕ".

**8. Luồng xử lý.**

```mermaid
flowchart LR
  S0["Chọn loại mã + camera trước/sau"]
  S1["Kiểm tra không có phiên quét nào đang mở"]
  S2["scanBarcode() → màn hình quét của package"]
  S3["Nhận String: '-1'/rỗng → huỷ, không lưu"]
  S4["Chuỗi hợp lệ → lưu SQLite → trang Kết quả"]
  S5["Liên tục: listen(onData, onError, onDone) cho tới khi đóng"]
  S0 --> S1
  S1 --> S2
  S2 --> S3
  S3 --> S4
  S4 --> S5
```

**9. Code mẫu (trích nguyên văn từ mã nguồn).**

`lib/screens/simple_scanner/simple_scanner_screen.dart` – Quét 1 lần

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

`lib/screens/simple_scanner/simple_scanner_screen.dart` – Kết thúc stream quét liên tục

```dart
onDone: _endSession,
  cancelOnError: false,
);
```

**10. Ưu điểm.**

- Cực kỳ dễ dùng: 1 hàm là có màn hình quét.
- Hỗ trợ Android, iOS, Web, Windows.
- Có sẵn quét liên tục bằng Stream.

**11. Nhược điểm.**

- Không trả về loại mã, vị trí mã.
- Ít tuỳ biến giao diện.
- Android phụ thuộc Google Play Services (emulator không có Play Store sẽ không nhận diện được).

**12. Ứng dụng thực tế.**

- Quét mã nhanh trong form nhập liệu (mã đơn hàng, mã sinh viên).
- Ứng dụng nội bộ cần làm nhanh, ít tuỳ biến.

**13. Chạy demo.** Trong app: Trang chủ → thẻ "Simple Barcode Scanner" (hoặc Cài đặt → Chế độ thuyết trình → Chủ đề 2 → "Mở Simple Barcode Scanner"). Kịch bản chi tiết: [DEMO_SCRIPT.md](DEMO_SCRIPT.md).

**14. Câu hỏi vấn đáp.** 6 câu – xem [CAU_HOI_VAN_DAP.md](CAU_HOI_VAN_DAP.md).

### 4.3. Mobile Scanner

**1. Giới thiệu.** mobile_scanner là package quét mã phổ biến nhất trên pub.dev; cung cấp widget MobileScanner nhúng thẳng vào giao diện và nhận diện realtime.

**2. Mục đích sử dụng.** Quét realtime với giao diện tự thiết kế: khung quét, đèn, zoom, đổi camera, quét ảnh thư viện. Là công cụ của nút "Quét nhanh".

**3. Package sử dụng.** `mobile_scanner` – https://pub.dev/packages/mobile_scanner

**4. Cách cài đặt.**

```yaml
flutter pub add mobile_scanner   # đang dùng ^7.5.0
```

**5. Quyền Android.**

- android.permission.CAMERA.
- Quét ảnh thư viện dùng Photo Picker của hệ thống — không cần quyền đọc bộ nhớ.

**6. Class & method quan trọng.**

- MobileScannerController — start(), stop(), toggleTorch(), switchCamera(), setZoomScale(), analyzeImage().
- MobileScanner — widget hiển thị camera; onDetect nhận BarcodeCapture.
- Barcode — rawValue, format, corners.
- scanWindow — chỉ nhận mã nằm trong khung.
- DuplicateFilter (của app) — bỏ mã trùng trong 3 giây ở chế độ liên tục.

**7. Nguyên lý hoạt động.** Trên Android, package dùng CameraX để lấy khung hình và ML Kit Barcode (gói kèm trong app) để nhận diện ngay trên thiết bị. Mỗi khung hình có mã sẽ gọi onDetect — có thể nhiều lần mỗi giây, nên app phải tự lọc.

**8. Luồng xử lý.**

```mermaid
flowchart LR
  S0["MobileScanner bật camera (controller.start)"]
  S1["onDetect(BarcodeCapture) — nhiều lần mỗi giây"]
  S2["Một lần: cờ _handling chặn callback trùng → stop() → trang Kết quả"]
  S3["Quay lại → start() quét tiếp"]
  S4["Liên tục: DuplicateFilter → lưu → rung nhẹ → tiếp tục"]
  S5["Ảnh thư viện: analyzeImage() → nhiều mã thì cho chọn"]
  S0 --> S1
  S1 --> S2
  S2 --> S3
  S3 --> S4
  S4 --> S5
```

**9. Code mẫu (trích nguyên văn từ mã nguồn).**

`lib/screens/mobile_scanner/mobile_scanner_screen.dart` – Controller

```dart
final MobileScannerController _controller = MobileScannerController(
  detectionSpeed: DetectionSpeed.normal,
  formats: const [BarcodeFormat.all],
);
```

`lib/screens/mobile_scanner/mobile_scanner_screen.dart` – Widget quét

```dart
MobileScanner(
  controller: _controller,
  scanWindow: scanRect,
  tapToFocus: true,
  // Khi đang xem kết quả thì không tự bật camera lúc app resume.
  useAppLifecycleState: !_paused,
  onDetect: _onDetect,
```

**10. Ưu điểm.**

- Nhận diện nhanh, chạy offline (model gói kèm).
- Trả về định dạng mã, toạ độ góc.
- Tuỳ biến giao diện tự do; quét được ảnh thư viện.

**11. Nhược điểm.**

- onDetect gọi rất nhiều lần → phải tự chống trùng.
- Tăng dung lượng APK (kèm model ML Kit).
- Phải tự xử lý trạng thái dừng/chạy khi chuyển màn hình.

**12. Ứng dụng thực tế.**

- Thanh toán QR, check-in sự kiện, kiểm kho bằng mã vạch.

**13. Chạy demo.** Trong app: Trang chủ → thẻ "Mobile Scanner" (hoặc Cài đặt → Chế độ thuyết trình → Chủ đề 3 → "Mở Mobile Scanner"). Kịch bản chi tiết: [DEMO_SCRIPT.md](DEMO_SCRIPT.md).

**14. Câu hỏi vấn đáp.** 6 câu – xem [CAU_HOI_VAN_DAP.md](CAU_HOI_VAN_DAP.md).

### 4.4. Google's ML Kit Barcode

**1. Giới thiệu.** google_mlkit_barcode_scanning gọi trực tiếp API Barcode Scanning của Google ML Kit để nhận diện TẤT CẢ mã trong một ảnh.

**2. Mục đích sử dụng.** Phân tích ảnh tĩnh: tìm nhiều mã, biết vị trí từng mã (khung bao) và dữ liệu đã được phân loại (URL, Wi-Fi, danh bạ...).

**3. Package sử dụng.** `google_mlkit_barcode_scanning` – https://pub.dev/packages/google_mlkit_barcode_scanning

**4. Cách cài đặt.**

```yaml
flutter pub add google_mlkit_barcode_scanning   # ^1.0.3
```

**5. Quyền Android.**

- Chọn ảnh thư viện: không cần quyền (Photo Picker).
- Chụp ảnh qua image_picker: CAMERA (vì app đã khai báo quyền CAMERA).

**6. Class & method quan trọng.**

- BarcodeScanner(formats: [...]) — bộ nhận diện; nhớ gọi close().
- InputImage.fromFilePath() — đầu vào là file ảnh.
- processImage() — trả về List<Barcode>.
- Barcode.boundingBox / cornerPoints — vị trí; Barcode.type / value — dữ liệu đã tách (BarcodeWifi, BarcodeUrl...).
- Stopwatch — đo thời gian xử lý thật.
- DocProcessing.normalize() — xoay ảnh theo EXIF trước khi nhận diện.

**7. Nguyên lý hoạt động.** ML Kit chạy model học máy ngay trên thiết bị (on-device), không gửi ảnh lên mạng. Toạ độ khung bao tính theo pixel của ảnh đầu vào; app chuẩn hoá ảnh (xoay EXIF, thu nhỏ) rồi dùng CHÍNH ảnh đó để hiển thị nên khung vẽ khớp. Khi vẽ, nhân toạ độ với tỉ lệ widget/ảnh.

**8. Luồng xử lý.**

```mermaid
flowchart LR
  S0["Chọn ảnh (thư viện / camera / ảnh mẫu)"]
  S1["Chuẩn hoá ảnh trong Isolate (EXIF + ≤ 2000 px)"]
  S2["Stopwatch.start → processImage → stop"]
  S3["Lưu từng mã vào SQLite"]
  S4["Vẽ khung + số thứ tự bằng CustomPainter"]
  S5["Chạm thẻ để làm nổi khung, mở chi tiết"]
  S0 --> S1
  S1 --> S2
  S2 --> S3
  S3 --> S4
  S4 --> S5
```

**9. Code mẫu (trích nguyên văn từ mã nguồn).**

`lib/screens/mlkit/mlkit_scanner_screen.dart` – Tạo bộ nhận diện

```dart
final _scanner = BarcodeScanner(formats: [BarcodeFormat.all]);
```

`lib/screens/mlkit/mlkit_scanner_screen.dart` – Nhận diện + đo thời gian

```dart
final sw = Stopwatch()..start();
final result = await _scanner.processImage(InputImage.fromFilePath(path));
sw.stop();
```

**10. Ưu điểm.**

- Nhận diện nhiều mã trong 1 ảnh, có vị trí từng mã.
- Tự tách dữ liệu có cấu trúc (Wi-Fi, vCard, URL...).
- Chạy offline, nhanh (vài chục đến vài trăm ms).

**11. Nhược điểm.**

- Chỉ xử lý ảnh — muốn realtime phải tự nối với camera.
- Phải tự đổi toạ độ ảnh sang toạ độ màn hình.
- Ảnh mờ, tương phản thấp có thể không nhận diện được.

**12. Ứng dụng thực tế.**

- Đọc nhiều mã trên phiếu giao hàng, kiểm kê từ ảnh chụp.

**13. Chạy demo.** Trong app: Trang chủ → thẻ "Google's ML Kit Barcode" (hoặc Cài đặt → Chế độ thuyết trình → Chủ đề 4 → "Mở Google's ML Kit Barcode"). Kịch bản chi tiết: [DEMO_SCRIPT.md](DEMO_SCRIPT.md).

**14. Câu hỏi vấn đáp.** 6 câu – xem [CAU_HOI_VAN_DAP.md](CAU_HOI_VAN_DAP.md).

### 4.5. Document Scanner

**1. Giới thiệu.** google_mlkit_document_scanner mở giao diện quét tài liệu của Google; app có thêm engine tích hợp viết bằng package image để chạy offline.

**2. Mục đích sử dụng.** Biến ảnh chụp tài liệu thành trang phẳng, rõ nét và xuất PDF A4; quản lý nhiều trang và lưu lâu dài.

**3. Package sử dụng.** `google_mlkit_document_scanner` – https://pub.dev/packages/google_mlkit_document_scanner

**4. Cách cài đặt.**

```yaml
flutter pub add google_mlkit_document_scanner image pdf printing
```

**5. Quyền Android.**

- Engine Google: không cần quyền (giao diện của Google tự xử lý camera) nhưng cần Play Services + Play Store.
- Engine tích hợp: CAMERA khi chụp qua image_picker.

**6. Class & method quan trọng.**

- DocumentScanner + DocumentScannerOptions — mode, pageLimit, isGalleryImport; scanDocument() trả ảnh + PDF.
- DocProcessing.prepare() — xoay EXIF, thu nhỏ, tự dò 4 góc (Otsu).
- DocProcessing.warp() — nắn phối cảnh (copyRectify) + bộ lọc.
- DocProcessing.buildPdf() — dựng PDF A4 trong Isolate.
- DocumentRepository — lưu file + ghi SQLite (documents, document_pages).

**7. Nguyên lý hoạt động.** Engine tích hợp: ảnh → xám → ngưỡng Otsu tách vùng giấy sáng → lấy 4 điểm cực trị (x+y nhỏ/lớn nhất, x−y nhỏ/lớn nhất) làm 4 góc → người dùng chỉnh → nắn phối cảnh về hình chữ nhật → lọc màu → PDF. Mọi bước nặng chạy bằng Isolate.run để giao diện không giật.

**8. Luồng xử lý.**

```mermaid
flowchart LR
  S0["Chọn engine (Google ML Kit / Tích hợp)"]
  S1["Thêm trang: Google UI hoặc ảnh → dò viền → kéo 4 góc → bộ lọc"]
  S2["Phiên quét: sắp xếp, xoay, xoá trang"]
  S3["Đặt tên → chép ảnh vào thư mục app → dựng PDF A4"]
  S4["Ghi documents + document_pages trong 1 transaction"]
  S5["Tab Tài liệu: xem PDF, chia sẻ, sửa trang, xoá"]
  S0 --> S1
  S1 --> S2
  S2 --> S3
  S3 --> S4
  S4 --> S5
```

**9. Code mẫu (trích nguyên văn từ mã nguồn).**

`lib/screens/document_scanner/document_scanner_screen.dart` – Engine Google

```dart
final scanner = DocumentScanner(
  options: DocumentScannerOptions(
    // Chỉ lấy ảnh JPEG: app tự dựng PDF A4 từ ảnh các trang khi lưu.
    documentFormats: {DocumentFormat.jpeg},
    mode: _mode,
    pageLimit: _pageLimit.round(),
    isGalleryImport: _galleryImport,
  ),
);
try {
  final result = await scanner.scanDocument();
```

`lib/screens/document_scanner/doc_crop_screen.dart` – Engine tích hợp: nắn phối cảnh + lọc

```dart
_results[f] = await DocProcessing.warp(_prepared!.bytes, _corners, f);
```

**10. Ưu điểm.**

- Engine Google: giao diện chuyên nghiệp, tự cắt viền, xoá bóng tay.
- Engine tích hợp: chạy offline, không cần Play Services, giải thích được thuật toán.
- Tài liệu lưu lâu dài, sửa trang và dựng lại PDF.

**11. Nhược điểm.**

- Engine Google phụ thuộc Play Services, không tuỳ biến giao diện.
- Engine tích hợp dò viền đơn giản — nền sáng giống giấy dễ dò sai, cần kéo góc tay.
- Ảnh lớn tốn bộ nhớ → phải thu nhỏ trước khi xử lý.

**12. Ứng dụng thực tế.**

- Số hoá hợp đồng, hoá đơn, bài tập, giấy tờ tuỳ thân.

**13. Chạy demo.** Trong app: Trang chủ → thẻ "Document Scanner" (hoặc Cài đặt → Chế độ thuyết trình → Chủ đề 5 → "Mở Document Scanner"). Kịch bản chi tiết: [DEMO_SCRIPT.md](DEMO_SCRIPT.md).

**14. Câu hỏi vấn đáp.** 6 câu – xem [CAU_HOI_VAN_DAP.md](CAU_HOI_VAN_DAP.md).


## 5. So sánh các package quét mã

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

Phân tích thêm và so sánh bản 1.0 → 2.0: [FEATURE_COMPARISON.md](FEATURE_COMPARISON.md).

## 6. Bảo mật và quyền riêng tư

| Rủi ro | Biện pháp trong app |
| --- | --- |
| Mã QR chứa liên kết độc hại | Không tự mở; chỉ nhận `http/https` có tên miền; hộp thoại xác nhận hiện tên miền |
| Scheme nguy hiểm (`javascript:`, `intent:`, `file:`) | `ContentParser.safeWebUri` trả `null` → không có nút mở |
| Lộ mật khẩu Wi-Fi khi trình chiếu | Che mặc định, bấm biểu tượng mắt mới hiện |
| Gửi nội dung ra ngoài ngoài ý muốn | Văn bản thường không có hành động ra ngoài; tra cứu mã sản phẩm phải xác nhận |
| Quyền thừa | Chỉ xin micro khi quay video có tiếng; quyền camera xin khi mở camera |
| Rò rỉ qua log | Không ghi nội dung quét vào log |
| Dữ liệu rời máy | Chỉ khi người dùng tự bấm Chia sẻ / Xuất |

## 7. Kiểm thử

| Loại | Số lượng | Công cụ |
| --- | --- | --- |
| Unit / repository / migration / xử lý ảnh / parser | 77 | `flutter_test`, `sqflite_common_ffi` (SQLite trong bộ nhớ) |
| Widget (smoke 16 màn hình × Sáng/Tối × 2 cỡ màn hình + 5 kịch bản hành vi) | 69 | `flutter_test`, font thật |
| Integration trên emulator | 4 | `integration_test` (SQLite thật, ML Kit thật, PDF thật, 4 tab) |

Chi tiết và test thủ công: [TEST_REPORT.md](TEST_REPORT.md).

## 8. Kết quả, giới hạn và hướng phát triển

**Đạt được**
- Đủ 5 chủ đề trong một app thống nhất, chạy offline.
- Dữ liệu bền vững bằng SQLite, có migration an toàn từ bản cũ.
- Chế độ báo cáo và kiểm tra khả năng demo ngay trong app.
- 147 test tự động + 4 integration test, CI GitHub Actions.

**Giới hạn** (chi tiết: [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md))
- `simple_barcode_scanner` (Android) và ML Kit Document Scanner cần Google Play Services. Trên emulator không có Play Store, app báo rõ và gợi ý engine khác.
- Engine tài liệu tích hợp dò viền tốt nhất với giấy sáng trên nền tối.
- Chưa kiểm thử iOS.

**Hướng phát triển**
- Tạo mã QR (Wi-Fi, danh bạ) từ trong app.
- OCR (nhận dạng chữ) cho tài liệu bằng ML Kit Text Recognition (vẫn on-device).
- Đa ngôn ngữ Việt / Anh; hỗ trợ iOS.

## 9. Tài liệu tham khảo

1. Flutter documentation – https://docs.flutter.dev
2. camera – https://pub.dev/packages/camera
3. simple_barcode_scanner – https://pub.dev/packages/simple_barcode_scanner
4. mobile_scanner – https://pub.dev/packages/mobile_scanner
5. google_mlkit_barcode_scanning – https://pub.dev/packages/google_mlkit_barcode_scanning
6. google_mlkit_document_scanner – https://pub.dev/packages/google_mlkit_document_scanner
7. Google ML Kit – https://developers.google.com/ml-kit
8. sqflite – https://pub.dev/packages/sqflite
9. N. Otsu, "A Threshold Selection Method from Gray-Level Histograms", IEEE Trans. SMC, 1979.
10. afgprogrammer – Flutter-Splash-Screen-Animation, Flutter-App-Intro-With-Indicator (Apache-2.0).
11. Be Vietnam Pro – Google Fonts (SIL Open Font License).

---

## Phụ lục – Giải thích cho người mới học (giảng dạy song song)

**Platform channel là gì?** Flutter viết bằng Dart, còn camera và ML Kit là thư viện native (Kotlin/Java trên Android). Plugin gửi lời gọi từ Dart sang native qua *MethodChannel* và nhận kết quả trả về. App này cũng tự viết một channel nhỏ (`scan_studio/platform`) để hỏi Android xem máy có Google Play Services hay không.

**Isolate là gì?** Dart chạy giao diện trên một luồng. Nếu xử lý ảnh 12 MP trên luồng đó, giao diện sẽ đứng hình. `Isolate.run` chạy công việc trên một "luồng" riêng có bộ nhớ riêng, xong thì trả kết quả về.

**Vì sao cần transaction?** Lưu một tài liệu gồm 1 dòng `documents` và nhiều dòng `document_pages`. Nếu lỗi giữa chừng mà không có transaction, DB sẽ còn tài liệu thiếu trang. Transaction đảm bảo "hoặc ghi tất cả, hoặc không ghi gì".

**Idempotent là gì?** Chạy một thao tác nhiều lần cho kết quả giống chạy một lần. Migration lịch sử cũ được thiết kế như vậy, nên app bị tắt giữa chừng rồi mở lại cũng không nhân đôi dữ liệu.

**Nắn phối cảnh (perspective transform).** Chụp tờ giấy nghiêng thì ảnh thành hình thang. Với 4 góc đã biết, ta tính phép biến đổi đưa 4 điểm đó về 4 góc của một hình chữ nhật, rồi lấy mẫu lại từng pixel. Kết quả là trang giấy "thẳng".

**Ngưỡng Otsu.** Chọn ngưỡng sáng/tối tự động sao cho hai nhóm pixel (giấy và nền) tách nhau rõ nhất, tức là phương sai giữa hai nhóm lớn nhất.
