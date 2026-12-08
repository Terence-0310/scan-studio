import 'package:flutter/foundation.dart';

/// Engine đã tạo ra tài liệu.
enum DocEngine { googleMlKit, builtIn }

extension DocEngineX on DocEngine {
  String get label => switch (this) {
    DocEngine.googleMlKit => 'Google ML Kit',
    DocEngine.builtIn => 'Engine tích hợp',
  };

  static DocEngine fromName(String? name) => DocEngine.values.firstWhere(
    (e) => e.name == name,
    orElse: () => DocEngine.builtIn,
  );
}

/// Một trang của tài liệu — bảng `document_pages`.
@immutable
class DocumentPage {
  const DocumentPage({
    this.id,
    this.documentId,
    required this.imagePath,
    required this.pageOrder,
    this.filterType = 'original',
  });

  final int? id;
  final int? documentId;

  /// Đường dẫn ảnh JPEG của trang trong thư mục ứng dụng.
  final String imagePath;

  /// Thứ tự trang (bắt đầu từ 0).
  final int pageOrder;

  /// Bộ lọc đã áp dụng (original, enhance, gray, blackWhite).
  final String filterType;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'document_id': documentId,
    'image_path': imagePath,
    'page_order': pageOrder,
    'filter_type': filterType,
  };

  factory DocumentPage.fromMap(Map<String, Object?> m) => DocumentPage(
    id: m['id'] as int?,
    documentId: m['document_id'] as int?,
    imagePath: m['image_path'] as String,
    pageOrder: m['page_order'] as int,
    filterType: m['filter_type'] as String? ?? 'original',
  );
}

/// Một tài liệu đã lưu — bảng `documents`.
///
/// Ảnh và PDF nằm trên bộ nhớ ứng dụng; database chỉ lưu ĐƯỜNG DẪN
/// (không lưu BLOB) để database nhỏ gọn và truy vấn nhanh.
@immutable
class ScanDocument {
  const ScanDocument({
    this.id,
    required this.title,
    required this.filePath,
    required this.pageCount,
    required this.fileSize,
    required this.createdAt,
    required this.updatedAt,
    required this.engine,
    this.pages = const [],
    this.coverPath,
  });

  final int? id;
  final String title;

  /// Đường dẫn file PDF.
  final String filePath;
  final int pageCount;

  /// Dung lượng PDF (byte).
  final int fileSize;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DocEngine engine;

  /// Danh sách trang (chỉ nạp khi xem chi tiết).
  final List<DocumentPage> pages;

  /// Ảnh trang đầu để làm ảnh bìa trong danh sách (không phải cột DB).
  final String? coverPath;

  ScanDocument copyWith({
    int? id,
    String? title,
    String? filePath,
    int? pageCount,
    int? fileSize,
    DateTime? updatedAt,
    List<DocumentPage>? pages,
    String? coverPath,
  }) => ScanDocument(
    id: id ?? this.id,
    title: title ?? this.title,
    filePath: filePath ?? this.filePath,
    pageCount: pageCount ?? this.pageCount,
    fileSize: fileSize ?? this.fileSize,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    engine: engine,
    pages: pages ?? this.pages,
    coverPath: coverPath ?? this.coverPath,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'file_path': filePath,
    'page_count': pageCount,
    'file_size': fileSize,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'engine': engine.name,
  };

  factory ScanDocument.fromMap(
    Map<String, Object?> m, {
    List<DocumentPage> pages = const [],
  }) => ScanDocument(
    id: m['id'] as int?,
    title: m['title'] as String,
    filePath: m['file_path'] as String,
    pageCount: m['page_count'] as int,
    fileSize: m['file_size'] as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
    engine: DocEngineX.fromName(m['engine'] as String?),
    pages: pages,
  );
}
