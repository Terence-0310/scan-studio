import 'package:flutter_test/flutter_test.dart';
import 'package:scan_studio/models/scan_record.dart';

void main() {
  test('Nhận diện loại nội dung mã quét', () {
    expect(ContentTypeX.detect('https://hutech.edu.vn'), ContentType.url);
    expect(
      ContentTypeX.detect('WIFI:T:WPA;S:HUTECH;P:123;;'),
      ContentType.wifi,
    );
    expect(ContentTypeX.detect('tel:+84901234567'), ContentType.phone);
    expect(ContentTypeX.detect('a@b.com'), ContentType.email);
    expect(ContentTypeX.detect('8935000000014'), ContentType.product);
    expect(ContentTypeX.detect('BEGIN:VCARD\nFN:A'), ContentType.contact);
    expect(ContentTypeX.detect('Xin chao'), ContentType.text);
  });

  test('ScanRecord JSON round-trip', () {
    final r = ScanRecord(
      value: 'https://a.b',
      format: 'QR_CODE',
      source: 'Test',
    );
    final back = ScanRecord.fromJson(r.toJson());
    expect(back.value, r.value);
    expect(back.type, ContentType.url);
    expect(back.time, r.time);
  });
}
