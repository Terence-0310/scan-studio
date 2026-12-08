import 'package:flutter/material.dart';

/// Loại nội dung của mã sau khi phân tích.
enum ContentType { url, wifi, phone, email, sms, geo, contact, product, text }

extension ContentTypeX on ContentType {
  String get label => switch (this) {
    ContentType.url => 'Liên kết',
    ContentType.wifi => 'Wi-Fi',
    ContentType.phone => 'Số điện thoại',
    ContentType.email => 'Email',
    ContentType.sms => 'SMS',
    ContentType.geo => 'Vị trí',
    ContentType.contact => 'Danh bạ',
    ContentType.product => 'Sản phẩm',
    ContentType.text => 'Văn bản',
  };

  IconData get icon => switch (this) {
    ContentType.url => Icons.link_rounded,
    ContentType.wifi => Icons.wifi_rounded,
    ContentType.phone => Icons.phone_rounded,
    ContentType.email => Icons.email_rounded,
    ContentType.sms => Icons.sms_rounded,
    ContentType.geo => Icons.place_rounded,
    ContentType.contact => Icons.contact_page_rounded,
    ContentType.product => Icons.shopping_bag_rounded,
    ContentType.text => Icons.notes_rounded,
  };

  static ContentType detect(String value) {
    final v = value.trim();
    final lower = v.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('www.')) {
      return ContentType.url;
    }
    if (lower.startsWith('wifi:')) return ContentType.wifi;
    if (lower.startsWith('tel:')) return ContentType.phone;
    if (lower.startsWith('mailto:') ||
        RegExp(r'^[\w.+-]+@[\w-]+\.[\w.]+$').hasMatch(v)) {
      return ContentType.email;
    }
    if (lower.startsWith('smsto:') || lower.startsWith('sms:')) {
      return ContentType.sms;
    }
    if (lower.startsWith('geo:')) return ContentType.geo;
    if (lower.startsWith('begin:vcard') || lower.startsWith('mecard:')) {
      return ContentType.contact;
    }
    if (RegExp(r'^\d{8,14}$').hasMatch(v)) return ContentType.product;
    return ContentType.text;
  }
}

/// Một bản ghi trong lịch sử quét.
class ScanRecord {
  ScanRecord({
    required this.value,
    required this.format,
    required this.source,
    DateTime? time,
    ContentType? type,
  }) : time = time ?? DateTime.now(),
       type = type ?? ContentTypeX.detect(value);

  final String value;

  /// Định dạng mã: QR_CODE, EAN_13, ... hoặc "Document"/"Photo".
  final String format;

  /// Đề tài/package đã tạo ra kết quả (Mobile Scanner, ML Kit...).
  final String source;
  final DateTime time;
  final ContentType type;

  bool get isDocument => format == 'DOCUMENT';

  /// Icon/nhãn hiển thị (tài liệu quét có icon riêng).
  IconData get icon => isDocument ? Icons.description_rounded : type.icon;
  String get label => isDocument ? 'Tài liệu' : type.label;

  Map<String, dynamic> toJson() => {
    'value': value,
    'format': format,
    'source': source,
    'time': time.toIso8601String(),
    'type': type.name,
  };

  factory ScanRecord.fromJson(Map<String, dynamic> json) => ScanRecord(
    value: json['value'] as String,
    format: json['format'] as String,
    source: json['source'] as String,
    time: DateTime.parse(json['time'] as String),
    type: ContentType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => ContentType.text,
    ),
  );
}
