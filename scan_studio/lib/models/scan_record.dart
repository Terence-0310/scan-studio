import 'package:flutter/material.dart';

import 'package:scan_studio/core/utils/content_parser.dart';

export 'package:scan_studio/core/utils/content_parser.dart';

/// Một bản ghi trong lịch sử quét — tương ứng 1 dòng bảng `scan_records`.
///
/// Đối tượng bất biến (immutable): muốn đổi giá trị thì tạo bản sao bằng
/// [copyWith]. Nhờ vậy ValueNotifier phát hiện thay đổi dễ dàng.
@immutable
class ScanRecord {
  ScanRecord({
    this.id,
    required this.value,
    required this.format,
    required this.source,
    DateTime? time,
    ContentType? type,
    this.isFavorite = false,
  }) : time = time ?? DateTime.now(),
       type = type ?? ContentParser.detect(value);

  /// Khoá chính trong SQLite (null khi chưa lưu).
  final int? id;

  /// Nội dung thô của mã (cột `raw_value`).
  final String value;

  /// Định dạng mã do engine trả về: QR_CODE, EAN_13...
  /// Nếu package không cung cấp thì ghi [unknownFormat].
  final String format;

  /// Công cụ đã tạo ra kết quả (xem `ScanSource`).
  final String source;

  /// Thời điểm quét (cột `created_at`, lưu dạng mili-giây).
  final DateTime time;

  /// Loại nội dung đã phân tích (URL, Wi-Fi...).
  final ContentType type;

  final bool isFavorite;

  /// Dùng khi package không trả về loại mã (vd. simple_barcode_scanner).
  static const unknownFormat = 'KHÔNG RÕ';

  /// Bản ghi đại diện cho một tài liệu đã quét.
  static const documentFormat = 'DOCUMENT';

  bool get isDocument => format == documentFormat;

  /// Nội dung rút gọn, an toàn để hiện trong danh sách (che mật khẩu Wi-Fi).
  String get preview => isDocument ? value : ContentParser.preview(value);

  IconData get icon => isDocument ? Icons.description_rounded : type.icon;
  String get label => isDocument ? 'Tài liệu' : type.label;

  ScanRecord copyWith({int? id, bool? isFavorite}) => ScanRecord(
    id: id ?? this.id,
    value: value,
    format: format,
    source: source,
    time: time,
    type: type,
    isFavorite: isFavorite ?? this.isFavorite,
  );

  // ----------------------------------------------------------- SQLite
  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'raw_value': value,
    'format': format,
    'content_type': type.name,
    'source': source,
    'created_at': time.millisecondsSinceEpoch,
    'is_favorite': isFavorite ? 1 : 0,
  };

  factory ScanRecord.fromMap(Map<String, Object?> m) => ScanRecord(
    id: m['id'] as int?,
    value: m['raw_value'] as String,
    format: m['format'] as String,
    source: m['source'] as String,
    time: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    type: ContentTypeX.fromName(m['content_type'] as String?),
    isFavorite: (m['is_favorite'] as int? ?? 0) == 1,
  );

  // ------------------------------------------- JSON (bản 1.0 + xuất file)
  Map<String, dynamic> toJson() => {
    'value': value,
    'format': format,
    'source': source,
    'time': time.toIso8601String(),
    'type': type.name,
    'favorite': isFavorite,
  };

  factory ScanRecord.fromJson(Map<String, dynamic> json) => ScanRecord(
    value: json['value'] as String,
    format: json['format'] as String,
    source: json['source'] as String,
    time: DateTime.parse(json['time'] as String),
    type: ContentTypeX.fromName(json['type'] as String?),
    isFavorite: json['favorite'] == true,
  );

  @override
  bool operator ==(Object other) =>
      other is ScanRecord &&
      other.id == id &&
      other.value == value &&
      other.source == source &&
      other.time == time &&
      other.isFavorite == isFavorite;

  @override
  int get hashCode => Object.hash(id, value, source, time, isFavorite);
}
