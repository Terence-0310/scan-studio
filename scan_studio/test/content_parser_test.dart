import 'package:flutter_test/flutter_test.dart';

import 'package:scan_studio/core/utils/content_parser.dart';

void main() {
  group('ContentParser.detect — nhận diện loại nội dung', () {
    test('liên kết http/https/www', () {
      expect(ContentParser.detect('https://hutech.edu.vn'), ContentType.url);
      expect(ContentParser.detect('HTTP://A.COM'), ContentType.url);
      expect(ContentParser.detect('www.hutech.edu.vn'), ContentType.url);
    });

    test('scheme lạ (javascript:, file:) KHÔNG được coi là liên kết', () {
      expect(ContentParser.detect('javascript:alert(1)'), ContentType.text);
      expect(ContentParser.detect('file:///etc/passwd'), ContentType.text);
    });

    test('Wi-Fi, điện thoại, SMS, vị trí, danh bạ', () {
      expect(
        ContentParser.detect('WIFI:T:WPA;S:HUTECH;P:123;;'),
        ContentType.wifi,
      );
      expect(ContentParser.detect('tel:+84901234567'), ContentType.phone);
      expect(ContentParser.detect('0901234567'), ContentType.phone);
      expect(ContentParser.detect('SMSTO:0901:hi'), ContentType.sms);
      expect(ContentParser.detect('geo:10.8,106.7'), ContentType.geo);
      expect(ContentParser.detect('BEGIN:VCARD\nFN:A'), ContentType.contact);
      expect(ContentParser.detect('MECARD:N:A;;'), ContentType.contact);
    });

    test('email dạng mailto: và dạng thường', () {
      expect(ContentParser.detect('mailto:a@b.com'), ContentType.email);
      expect(
        ContentParser.detect('sv.2280602799@hutech.edu.vn'),
        ContentType.email,
      );
    });

    test('mã sản phẩm chỉ khi số kiểm tra GTIN hợp lệ', () {
      expect(ContentParser.detect('8935000000014'), ContentType.product);
      expect(ContentParser.detect('8935000000015'), ContentType.text);
    });

    test('chuỗi rỗng hoặc dữ liệu nhị phân → không xác định', () {
      expect(ContentParser.detect('   '), ContentType.unknown);
      expect(ContentParser.detect('ab\u0001cd'), ContentType.unknown);
      expect(ContentParser.detect('Xin chào HUTECH'), ContentType.text);
    });
  });

  group('isValidGtin — số kiểm tra mã vạch', () {
    test('EAN-13, EAN-8, UPC-A hợp lệ', () {
      expect(ContentParser.isValidGtin('4006381333931'), isTrue); // EAN-13
      expect(ContentParser.isValidGtin('96385074'), isTrue); // EAN-8
      expect(ContentParser.isValidGtin('036000291452'), isTrue); // UPC-A
    });

    test('sai số kiểm tra, sai độ dài, có chữ → không hợp lệ', () {
      expect(ContentParser.isValidGtin('4006381333932'), isFalse);
      expect(ContentParser.isValidGtin('12345'), isFalse);
      expect(ContentParser.isValidGtin('40063813339A1'), isFalse);
    });
  });

  group('Phân tích chi tiết', () {
    test('Wi-Fi: tách SSID, mật khẩu, bảo mật, mạng ẩn', () {
      final w = ContentParser.parseWifi(
        'WIFI:T:WPA;S:HUTECH_Guest;P:hutech2026;H:true;;',
      )!;
      expect(w.ssid, 'HUTECH_Guest');
      expect(w.password, 'hutech2026');
      expect(w.security, 'WPA');
      expect(w.hidden, isTrue);
    });

    test('Wi-Fi: ký tự đã escape (\\;) nằm trong mật khẩu', () {
      final w = ContentParser.parseWifi(r'WIFI:S:My\;Net;P:pa\;ss\:1;;')!;
      expect(w.ssid, 'My;Net');
      expect(w.password, 'pa;ss:1');
    });

    test('preview cho danh sách KHÔNG lộ mật khẩu Wi-Fi', () {
      const v = 'WIFI:T:WPA;S:HUTECH_Guest;P:hutech2026;;';
      expect(ContentParser.preview(v), isNot(contains('hutech2026')));
      expect(ContentParser.preview(v), contains('HUTECH_Guest'));
      expect(
        ContentParser.preview('WIFI:S:Cafe;;'),
        contains('không mật khẩu'),
      );
      expect(ContentParser.preview('dòng 1\ndòng 2'), 'dòng 1 dòng 2');
      expect(
        ContentParser.preview('BEGIN:VCARD\nFN:Nguyen Van A\nEND:VCARD'),
        'Danh bạ: Nguyen Van A',
      );
    });

    test('Wi-Fi không mật khẩu → nopass', () {
      final w = ContentParser.parseWifi('WIFI:S:Cafe;;')!;
      expect(w.hasPassword, isFalse);
      expect(w.security, 'nopass');
      expect(ContentParser.parseWifi('Xin chao'), isNull);
    });

    test('SMS: SMSTO và sms:?body=', () {
      final a = ContentParser.parseSms('SMSTO:0901234567:Xin chao')!;
      expect(a.number, '0901234567');
      expect(a.message, 'Xin chao');
      final b = ContentParser.parseSms('sms:0901?body=Hi')!;
      expect(b.number, '0901');
      expect(b.message, 'Hi');
    });

    test('vCard: họ tên, tổ chức, nhiều số điện thoại', () {
      final c = ContentParser.parseContact(
        'BEGIN:VCARD\nVERSION:3.0\nFN:Nguyen Van A\nORG:HUTECH\n'
        'TEL;TYPE=CELL:0901\nTEL:0902\nEMAIL:a@hutech.edu.vn\nEND:VCARD',
      )!;
      expect(c.name, 'Nguyen Van A');
      expect(c.organization, 'HUTECH');
      expect(c.phones, ['0901', '0902']);
      expect(c.emails, ['a@hutech.edu.vn']);
    });

    test('MECARD', () {
      final c = ContentParser.parseContact(
        'MECARD:N:Tran,B;TEL:0903;EMAIL:b@x.vn;;',
      )!;
      expect(c.name, 'Tran B');
      expect(c.phones, ['0903']);
    });
  });

  group('Tạo Uri an toàn cho hành động', () {
    test('safeWebUri chỉ nhận http/https có tên miền', () {
      expect(ContentParser.safeWebUri('www.hutech.edu.vn')!.scheme, 'https');
      expect(ContentParser.safeWebUri('https://a.vn/x')!.host, 'a.vn');
      expect(ContentParser.safeWebUri('javascript:alert(1)'), isNull);
      expect(ContentParser.safeWebUri('intent://scan#Intent;end'), isNull);
      expect(ContentParser.safeWebUri('file:///sdcard/a.txt'), isNull);
      expect(ContentParser.safeWebUri('https://'), isNull);
    });

    test('phoneUri bỏ ký tự thừa, emailUri, smsUri', () {
      expect(
        ContentParser.phoneUri('tel:+84 90-123.4567').toString(),
        'tel:+84901234567',
      );
      expect(ContentParser.phoneUri('abc'), isNull);
      expect(ContentParser.emailUri('a@b.vn').toString(), 'mailto:a@b.vn');
      expect(
        ContentParser.emailUri('MATMSG:TO:c@d.vn;SUB:x;;').toString(),
        'mailto:c@d.vn',
      );
      final sms = ContentParser.smsUri('SMSTO:0901:Hi')!;
      expect(sms.scheme, 'sms');
      expect(sms.queryParameters['body'], 'Hi');
    });
  });
}
