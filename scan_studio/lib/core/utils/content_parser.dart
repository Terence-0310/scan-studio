import 'package:flutter/material.dart';

/// Loại nội dung của một mã sau khi phân tích chuỗi.
enum ContentType {
  url,
  wifi,
  phone,
  email,
  sms,
  geo,
  contact,
  product,
  text,
  unknown,
}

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
    ContentType.unknown => 'Không xác định',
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
    ContentType.unknown => Icons.help_outline_rounded,
  };

  /// Đọc lại từ chuỗi lưu trong database (không phân biệt hoa thường).
  static ContentType fromName(String? name) => ContentType.values.firstWhere(
    (e) => e.name == name,
    orElse: () => ContentType.text,
  );
}

/// Thông tin mạng Wi-Fi tách từ chuỗi `WIFI:T:WPA;S:ten;P:matkhau;H:false;;`.
class WifiInfo {
  const WifiInfo({
    required this.ssid,
    required this.password,
    required this.security,
    this.hidden = false,
  });

  final String ssid;
  final String password;

  /// WPA, WEP, nopass...
  final String security;
  final bool hidden;

  bool get hasPassword => password.isNotEmpty;
}

/// Thông tin liên hệ tách từ vCard / MECARD.
class ContactInfo {
  const ContactInfo({
    this.name = '',
    this.organization = '',
    this.phones = const [],
    this.emails = const [],
  });

  final String name;
  final String organization;
  final List<String> phones;
  final List<String> emails;
}

/// Tin nhắn SMS tách từ `SMSTO:so:noidung`.
class SmsInfo {
  const SmsInfo(this.number, this.message);
  final String number;
  final String message;
}

/// Bộ phân tích nội dung mã QR/Barcode.
///
/// Đây là logic thuần Dart (không phụ thuộc giao diện) nên viết unit test
/// dễ dàng — xem `test/content_parser_test.dart`.
class ContentParser {
  ContentParser._();

  static final _email = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  static final _plainPhone = RegExp(r'^(\+|0)\d[\d .-]{6,16}\d$');
  static final _digits = RegExp(r'^\d+$');

  /// Xác định loại nội dung. Thứ tự kiểm tra quan trọng: tiền tố rõ ràng
  /// (WIFI:, tel:, mailto:...) được ưu tiên trước các mẫu đoán (email,
  /// số điện thoại, mã sản phẩm).
  static ContentType detect(String value) {
    final v = value.trim();
    if (v.isEmpty || _hasControlChars(v)) return ContentType.unknown;
    final lower = v.toLowerCase();

    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('www.')) {
      return ContentType.url;
    }
    if (lower.startsWith('wifi:')) return ContentType.wifi;
    if (lower.startsWith('tel:')) return ContentType.phone;
    if (lower.startsWith('mailto:') || lower.startsWith('matmsg:')) {
      return ContentType.email;
    }
    if (lower.startsWith('smsto:') || lower.startsWith('sms:')) {
      return ContentType.sms;
    }
    if (lower.startsWith('geo:')) return ContentType.geo;
    if (lower.startsWith('begin:vcard') || lower.startsWith('mecard:')) {
      return ContentType.contact;
    }
    if (_email.hasMatch(v)) return ContentType.email;
    if (_digits.hasMatch(v) && isValidGtin(v)) return ContentType.product;
    if (_plainPhone.hasMatch(v)) return ContentType.phone;
    return ContentType.text;
  }

  /// Ký tự điều khiển (trừ xuống dòng/tab) → dữ liệu nhị phân, không phải chữ.
  static bool _hasControlChars(String v) =>
      v.codeUnits.any((c) => c < 0x20 && c != 0x0A && c != 0x0D && c != 0x09);

  /// Kiểm tra số kiểm tra (check digit) của mã sản phẩm GTIN:
  /// EAN-8, UPC-A (12), EAN-13, GTIN-14.
  ///
  /// Thuật toán: từ phải sang trái (bỏ chữ số cuối), nhân xen kẽ 3 và 1,
  /// cộng lại; chữ số kiểm tra = (10 - tổng % 10) % 10.
  static bool isValidGtin(String code) {
    if (!_digits.hasMatch(code) ||
        !const {8, 12, 13, 14}.contains(code.length)) {
      return false;
    }
    final digits = code.split('').map(int.parse).toList();
    final check = digits.removeLast();
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      final fromRight = digits.length - 1 - i;
      sum += digits[i] * (fromRight.isEven ? 3 : 1);
    }
    return (10 - sum % 10) % 10 == check;
  }

  /// Tách chuỗi theo dấu `;` nhưng bỏ qua `\;` (ký tự đã escape).
  static List<String> _splitEscaped(String body, String sep) {
    final parts = <String>[];
    final buf = StringBuffer();
    for (var i = 0; i < body.length; i++) {
      final ch = body[i];
      if (ch == r'\' && i + 1 < body.length) {
        buf.write(body[i + 1]);
        i++;
      } else if (ch == sep) {
        parts.add(buf.toString());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    if (buf.isNotEmpty) parts.add(buf.toString());
    return parts;
  }

  /// Phân tích chuỗi Wi-Fi. Trả về null nếu không phải định dạng WIFI:.
  /// Chuỗi xem trước an toàn để hiển thị trong DANH SÁCH (lịch sử, phiên
  /// quét...): mã Wi-Fi chỉ hiện tên mạng, KHÔNG hiện mật khẩu. Mật khẩu chỉ
  /// xem được ở màn hình Kết quả (bị che, phải bấm mới hiện).
  static String preview(String value) {
    final w = parseWifi(value);
    if (w != null) {
      final name = w.ssid.isEmpty ? '(không tên)' : w.ssid;
      return w.hasPassword
          ? 'Wi-Fi "$name" · mật khẩu ẩn'
          : 'Wi-Fi "$name" · không mật khẩu';
    }
    final c = parseContact(value);
    if (c != null && c.name.isNotEmpty) return 'Danh bạ: ${c.name}';
    return value.replaceAll('\n', ' ');
  }

  static WifiInfo? parseWifi(String value) {
    final v = value.trim();
    if (!v.toLowerCase().startsWith('wifi:')) return null;
    final map = <String, String>{};
    for (final part in _splitEscaped(v.substring(5), ';')) {
      final i = part.indexOf(':');
      if (i > 0) {
        map[part.substring(0, i).toUpperCase()] = part.substring(i + 1);
      }
    }
    return WifiInfo(
      ssid: map['S'] ?? '',
      password: map['P'] ?? '',
      security: (map['T'] ?? '').isEmpty ? 'nopass' : map['T']!,
      hidden: (map['H'] ?? '').toLowerCase() == 'true',
    );
  }

  /// Phân tích SMSTO:so:noidung hoặc sms:so?body=noidung.
  static SmsInfo? parseSms(String value) {
    final v = value.trim();
    final lower = v.toLowerCase();
    if (lower.startsWith('smsto:')) {
      final rest = v.substring(6);
      final i = rest.indexOf(':');
      return i < 0
          ? SmsInfo(rest, '')
          : SmsInfo(rest.substring(0, i), rest.substring(i + 1));
    }
    if (lower.startsWith('sms:')) {
      final uri = Uri.tryParse(v);
      if (uri == null) return null;
      return SmsInfo(uri.path, uri.queryParameters['body'] ?? '');
    }
    return null;
  }

  /// Phân tích danh bạ vCard (BEGIN:VCARD) hoặc MECARD.
  static ContactInfo? parseContact(String value) {
    final v = value.trim();
    final lower = v.toLowerCase();
    if (lower.startsWith('mecard:')) {
      String name = '', org = '';
      final phones = <String>[], emails = <String>[];
      for (final part in _splitEscaped(v.substring(7), ';')) {
        final i = part.indexOf(':');
        if (i <= 0) continue;
        final key = part.substring(0, i).toUpperCase();
        final val = part.substring(i + 1);
        switch (key) {
          case 'N':
            name = val.replaceAll(',', ' ').trim();
          case 'ORG':
            org = val;
          case 'TEL':
            phones.add(val);
          case 'EMAIL':
            emails.add(val);
        }
      }
      return ContactInfo(
        name: name,
        organization: org,
        phones: phones,
        emails: emails,
      );
    }
    if (lower.startsWith('begin:vcard')) {
      String fn = '', n = '', org = '';
      final phones = <String>[], emails = <String>[];
      for (final raw in v.split(RegExp(r'\r?\n'))) {
        final i = raw.indexOf(':');
        if (i <= 0) continue;
        // Bỏ tham số sau dấu ; (vd. TEL;TYPE=CELL:0901...)
        final key = raw.substring(0, i).split(';').first.toUpperCase();
        final val = raw.substring(i + 1).trim();
        switch (key) {
          case 'FN':
            fn = val;
          case 'N':
            n = val
                .split(';')
                .where((e) => e.isNotEmpty)
                .toList()
                .reversed
                .join(' ');
          case 'ORG':
            org = val.replaceAll(';', ' ').trim();
          case 'TEL':
            phones.add(val);
          case 'EMAIL':
            emails.add(val);
        }
      }
      return ContactInfo(
        name: fn.isNotEmpty ? fn : n,
        organization: org,
        phones: phones,
        emails: emails,
      );
    }
    return null;
  }

  /// Chỉ chấp nhận liên kết web http/https có tên miền.
  ///
  /// Chặn các scheme nguy hiểm như `javascript:`, `file:`, `intent:`,
  /// `content:` — mã QR độc hại có thể chứa các scheme này.
  static Uri? safeWebUri(String value) {
    var v = value.trim();
    if (v.toLowerCase().startsWith('www.')) v = 'https://$v';
    final uri = Uri.tryParse(v);
    if (uri == null) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.host.isEmpty || uri.host.contains(' ')) return null;
    return uri;
  }

  /// Số điện thoại → Uri `tel:` (chỉ giữ chữ số và dấu +).
  static Uri? phoneUri(String value) {
    var v = value.trim();
    if (v.toLowerCase().startsWith('tel:')) v = v.substring(4);
    final cleaned = v.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.replaceAll('+', '').length < 3) return null;
    return Uri(scheme: 'tel', path: cleaned);
  }

  /// Email → Uri `mailto:`.
  static Uri? emailUri(String value) {
    final v = value.trim();
    if (v.toLowerCase().startsWith('mailto:')) return Uri.tryParse(v);
    if (v.toLowerCase().startsWith('matmsg:')) {
      final m = RegExp(r'TO:([^;]+)', caseSensitive: false).firstMatch(v);
      return m == null ? null : Uri(scheme: 'mailto', path: m.group(1));
    }
    return _email.hasMatch(v) ? Uri(scheme: 'mailto', path: v) : null;
  }

  /// SMS → Uri `sms:` (mở ứng dụng nhắn tin, KHÔNG tự gửi).
  static Uri? smsUri(String value) {
    final s = parseSms(value);
    if (s == null || s.number.isEmpty) return null;
    return Uri(
      scheme: 'sms',
      path: s.number,
      queryParameters: s.message.isEmpty ? null : {'body': s.message},
    );
  }
}
