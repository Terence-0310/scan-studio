# Cơ sở dữ liệu – SQLite (`sqflite`)

File: `scan_studio.db` trong thư mục databases của app. Mã nguồn: `lib/repositories/app_database.dart`.

## 1. Sơ đồ ER

```mermaid
erDiagram
  scan_records {
    INTEGER id PK
    TEXT raw_value "nội dung mã"
    TEXT format "QR_CODE, EAN_13, KHÔNG RÕ, DOCUMENT"
    TEXT content_type "url, wifi, phone, ..."
    TEXT source "Camera / Simple Barcode Scanner / ..."
    INTEGER created_at "epoch ms"
    INTEGER is_favorite "0/1"
  }
  documents {
    INTEGER id PK
    TEXT title
    TEXT file_path "đường dẫn TƯƠNG ĐỐI tới PDF"
    INTEGER page_count
    INTEGER file_size "byte"
    INTEGER created_at
    INTEGER updated_at
    TEXT engine "googleMlKit / builtIn"
  }
  document_pages {
    INTEGER id PK
    INTEGER document_id FK
    TEXT image_path "đường dẫn TƯƠNG ĐỐI"
    INTEGER page_order "0..n-1"
    TEXT filter_type "original/enhance/gray/blackWhite"
  }
  documents ||--o{ document_pages : "ON DELETE CASCADE"
```

## 2. Chỉ mục

| Chỉ mục | Bảng(cột) | Mục đích |
| --- | --- | --- |
| `idx_scan_created` | `scan_records(created_at DESC)` | Danh sách lịch sử mới nhất trước |
| `idx_scan_source` | `scan_records(source)` | Lọc theo công cụ |
| `uq_scan_identity` (UNIQUE) | `scan_records(raw_value, source, created_at)` | Chống trùng tuyệt đối khi migration chạy lại |
| `idx_doc_updated` | `documents(updated_at DESC)` | Tab Tài liệu |
| `idx_page_doc` | `document_pages(document_id, page_order)` | Lấy trang theo thứ tự |

Khoá ngoại được bật mỗi lần mở DB (`PRAGMA foreign_keys = ON` trong `onConfigure`). Nhờ đó, xoá 1 tài liệu sẽ xoá luôn các trang của nó.

## 3. Phiên bản & migration

- `AppDatabase.version = _migrations.length`. Mỗi phần tử của `_migrations` là danh sách câu SQL để nâng từ phiên bản *i* lên *i + 1*.
- `onCreate`/`onUpgrade` chạy các bước còn thiếu **trong một transaction**. Lỗi ở giữa thì rollback, không để DB nửa vời.
- Thêm cột/bảng ở bản sau: thêm một phần tử mới vào cuối `_migrations`. Không sửa phần tử cũ.

## 4. Chuyển dữ liệu từ bản 1.0 (SharedPreferences → SQLite)

`LegacyHistoryMigrator` (`lib/repositories/scan_repository.dart`) chạy mỗi lần khởi động:

```mermaid
flowchart TD
  A[Khởi động] --> B{history_migrated_to_sqlite = true?}
  B -- có --> Z[Bỏ qua]
  B -- chưa --> C{Có khoá scan_history_v1?}
  C -- không --> Y[Đánh dấu đã chuyển] --> Z
  C -- có --> D[Đọc từng dòng JSON<br/>dòng hỏng → bỏ qua]
  D --> E[Chuẩn hoá tên nguồn cũ<br/>'ML Kit' → 'ML Kit Barcode']
  E --> F[Batch INSERT OR IGNORE<br/>trong 1 transaction]
  F --> G{Kiểm tra: MỌI bản ghi<br/>đã có trong DB?}
  G -- không --> X[Giữ nguyên dữ liệu cũ<br/>lần sau thử lại]
  G -- có --> H[Đặt cờ đã chuyển<br/>rồi mới xoá scan_history_v1]
```

Tính **idempotent**:
- Nhờ `UNIQUE(raw_value, source, created_at)` + `INSERT OR IGNORE`, chạy lại nhiều lần cũng không sinh bản trùng. Điều này đúng cả khi app bị tắt giữa chừng, trước khi kịp đặt cờ.
- Dữ liệu nguồn chỉ bị xoá **sau khi** đã xác minh mọi bản ghi đều nằm trong SQLite.

Đã được kiểm thử trong `test/database_migration_test.dart`.

## 5. Quy tắc ghi lịch sử

- Chuỗi rỗng / kết quả huỷ (`-1` của simple_barcode_scanner) không được lưu.
- Quét lại **cùng nội dung + cùng công cụ trong 60 giây** thì không tạo dòng mới, chỉ cập nhật `created_at`. Kiểm tra và ghi nằm trong cùng transaction nên 5 lần ghi đồng thời vẫn chỉ ra 1 dòng.
- Tìm kiếm dùng `LIKE ? ESCAPE '\'`: ký tự `%` và `_` người dùng gõ được hiểu là ký tự thường.

## 6. Lưu file tài liệu

```text
<ApplicationDocuments>/documents/
  doc_<micros>/
    page_000_<ts>.jpg
    page_001_<ts>.jpg
    document.pdf
```

- `create`: chép ảnh trang vào thư mục mới, dựng PDF (Isolate), rồi ghi DB trong transaction. Nếu lỗi ở bất kỳ bước nào thì xoá thư mục vừa tạo, không để lại rác.
- `delete`: xoá dòng DB trước, sau đó xoá thư mục.
- `rebuildPdf`: ghi ra file tạm rồi `rename`, nên không bao giờ có PDF hỏng nửa chừng. Dùng được khi file PDF bị mất.
- Xoá trang cuối cùng = xoá cả tài liệu.

## 7. Xuất dữ liệu

`ExportService` xuất danh sách **đang lọc**:
- CSV theo RFC 4180, có BOM UTF-8 để Excel hiển thị đúng tiếng Việt.
- JSON có `count` và `records`.

File được ghi vào thư mục tạm rồi mở bảng chia sẻ của hệ thống. Dữ liệu chỉ rời máy khi người dùng tự chọn nơi gửi.
