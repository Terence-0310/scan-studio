# Kiến trúc Scan Studio 2.0

## 1. Tổng quan

App Flutter chạy **hoàn toàn offline**: không backend, không đăng nhập, không Firebase/cloud. Dữ liệu nằm trong SQLite và thư mục riêng của app trên máy.

Kiến trúc chia lớp đơn giản, không dùng thư viện quản lý state bên ngoài:

```mermaid
flowchart TB
  subgraph UI["screens/ + widgets/ (giao diện)"]
    S1[home, history, documents, settings]
    S2[camera, simple_scanner, mobile_scanner, mlkit, document_scanner]
    S3[result, presentation, intro]
  end
  subgraph C["controllers/ (trạng thái dùng chung)"]
    HC[HistoryController<br/>ValueNotifier&lt;List&lt;ScanRecord&gt;&gt;]
    DC[DocumentsController<br/>ValueNotifier&lt;List&lt;ScanDocument&gt;&gt;]
  end
  subgraph R["repositories/ (truy cập dữ liệu)"]
    SR[ScanRepository]
    DR[DocumentRepository]
    LM[LegacyHistoryMigrator]
    DB[(AppDatabase<br/>SQLite)]
  end
  subgraph SV["services/"]
    AS[AppServices<br/>service locator]
    DP[DocProcessing<br/>Isolate]
    EX[ExportService]
    PS[PlatformService<br/>MethodChannel]
    DG[DiagnosticsService]
  end
  UI -->|ListenableBuilder| C
  UI --> SV
  C --> R
  SR --> DB
  DR --> DB
  LM --> DB
  DR --> DP
  AS --> C
  AS --> R
```

| Thư mục | Vai trò | Ví dụ |
| --- | --- | --- |
| `lib/core/` | Hằng số, theme, tiện ích thuần Dart, lỗi | `app_info.dart`, `content_parser.dart`, `app_theme.dart`, `app_exception.dart` |
| `lib/models/` | Dữ liệu bất biến (immutable) + chuyển đổi Map/JSON | `ScanRecord`, `ScanDocument`, `DocumentPage`, `Feature` |
| `lib/repositories/` | Đọc/ghi SQLite và file, không biết gì về giao diện | `AppDatabase`, `ScanRepository`, `DocumentRepository` |
| `lib/controllers/` | Giữ danh sách cho UI trong `ValueNotifier`, gọi repository | `HistoryController`, `DocumentsController` |
| `lib/services/` | Tác vụ không phải dữ liệu: xử lý ảnh, xuất file, nền tảng | `DocProcessing`, `ExportService`, `PlatformService` |
| `lib/screens/<tính năng>/` | Mỗi tính năng một thư mục | `camera/`, `mlkit/`, `documents/`… |
| `lib/widgets/` | Component dùng chung | `AppCard`, `EmptyState`, `ErrorState`, `HistoryTile`, `ScanFrame` |

## 2. Vì sao chọn `ValueNotifier` thay vì Provider/Bloc/Riverpod?

- Đề bài yêu cầu "không overengineering". App có 2 danh sách dùng chung (lịch sử, tài liệu) – `ValueNotifier` + `ListenableBuilder` có sẵn trong Flutter là đủ.
- Model **bất biến**: mỗi lần thay đổi tạo list mới → `ValueNotifier` so sánh khác tham chiếu và báo UI vẽ lại.
- `AppServices` là một "service locator" tối giản: `main()` gọi `AppServices.init()` một lần; test truyền DB trong bộ nhớ và thư mục tạm.

## 3. Khởi động app

```mermaid
sequenceDiagram
  participant M as main()
  participant AS as AppServices.init
  participant DB as AppDatabase
  participant LM as LegacyHistoryMigrator
  participant UI as ScanStudioApp
  M->>AS: init()
  AS->>DB: open() + PRAGMA foreign_keys=ON + migrations
  AS->>LM: migrate(SharedPreferences)
  LM-->>AS: số bản ghi đã chuyển (0 nếu đã chuyển trước đó)
  AS->>AS: history.load(), documents.load()
  M->>UI: runApp (lỗi DB → màn hình báo lỗi thân thiện)
  UI->>UI: Splash → Onboarding (chỉ lần đầu) → HomeShell 4 tab
```

## 4. Các nguyên tắc quan trọng

**Xử lý nặng không chặn giao diện.** Dò viền, nắn phối cảnh, lọc ảnh, xoay EXIF và dựng PDF đều chạy trong `Isolate.run` (`services/doc_processing.dart`).

**Vòng đời camera.**
- Camera: dùng `WidgetsBindingObserver`. Khi app `inactive`, dừng quay rồi nhả controller; khi `resumed`, khởi tạo lại. Mọi thao tác khởi tạo/huỷ đi qua một chuỗi khoá (`_cameraLock`) nên không thể có hai controller cùng lúc.
- Mobile Scanner: để package tự xử lý (`useAppLifecycleState`), và tắt khi đang ở trang kết quả.

**Một phiên quét tại một thời điểm.** Simple Barcode Scanner có cờ `_sessionOpen`. Stream được đóng ở `onDone`/`onError` hoặc khi màn hình quét bị đóng (`RouteAware.didPopNext`).

**Không giả lập kết quả.** Engine nào không có trên máy (vd. module Google chưa tải) thì app báo rõ lý do. App chỉ gợi ý engine khác qua một nút ghi rõ "engine khác", không bao giờ tự thay.

**Bảo mật nội dung mã.**
- Không tự mở gì sau khi quét.
- Liên kết chỉ nhận `http/https` có tên miền và phải xác nhận.
- Mật khẩu Wi-Fi bị che.
- Không ghi nội dung quét ra log.

**Đường dẫn tương đối.** DB chỉ lưu đường dẫn tương đối so với thư mục tài liệu của app. Nhờ vậy dữ liệu vẫn đúng khi đường dẫn tuyệt đối của sandbox thay đổi (vd. sau khi khôi phục bản sao lưu).

## 5. Kênh native

`MainActivity.kt` mở MethodChannel `scan_studio/platform`, method `playServicesStatus`. Method này dùng `GoogleApiAvailability` để kiểm tra Google Play Services và kiểm tra gói `com.android.vending` (Play Store). Kết quả quyết định:
- Simple Barcode Scanner có nhận diện được hay không.
- ML Kit Document Scanner có tải được module hay không. Nếu không, mặc định dùng engine tích hợp.

## 6. Cấu trúc thư mục đầy đủ

```text
scan_studio/lib/
  main.dart
  core/
    constants/  app_info.dart (thông tin đồ án, ScanSource, routeObserver)
                samples.dart (ảnh mẫu offline)
                report_content.dart (nội dung chế độ thuyết trình)
    errors/     app_exception.dart
    theme/      app_theme.dart (Material 3, bảng màu Sáng/Tối, ThemeController)
    utils/      content_parser.dart (nhận diện URL/Wi-Fi/vCard/SMS…, Uri an toàn)
                formatters.dart
  models/       scan_record.dart, scan_document.dart, feature.dart
  repositories/ app_database.dart, scan_repository.dart, document_repository.dart
  controllers/  history_controller.dart, documents_controller.dart
  services/     app_services.dart, doc_processing.dart, export_service.dart,
                platform_service.dart, diagnostics_service.dart
  screens/
    intro/            splash_screen.dart, onboarding_screen.dart
    home/             home_shell.dart (4 tab), home_screen.dart
    camera/           camera_screen.dart, capture_gallery.dart
    simple_scanner/   simple_scanner_screen.dart
    mobile_scanner/   mobile_scanner_screen.dart
    mlkit/            mlkit_scanner_screen.dart
    document_scanner/ document_scanner_screen.dart, doc_crop_screen.dart
    documents/        documents_screen.dart, document_detail_screen.dart
    history/          history_screen.dart
    result/           result_screen.dart
    settings/         settings_screen.dart
    presentation/     presentation_screen.dart, demo_check_screen.dart, samples_screen.dart
  widgets/      common.dart, history_tile.dart, scan_frame.dart, fade_animation.dart
```
