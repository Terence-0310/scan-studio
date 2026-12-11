import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bluescan_pro/main.dart';
import 'package:bluescan_pro/models/scan_item.dart';

void main() {
  testWidgets('BlueScan Pro smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const BlueScanApp());
    await tester.pumpAndSettle();

    expect(find.text('BlueScan Pro'), findsOneWidget);
    expect(find.text('Quét mã vạch & QR thông minh'), findsOneWidget);
  });

  group('ScanItem.detectCategory', () {
    test('nhận diện liên kết web', () {
      expect(ScanItem.detectCategory('https://hutech.edu.vn'),
          ScanCategory.webUrl);
      expect(ScanItem.detectCategory('www.example.com'), ScanCategory.webUrl);
    });

    test('nhận diện QR thanh toán VietQR/EMVCo', () {
      expect(ScanItem.detectCategory('00020101021238570010A000000727'),
          ScanCategory.paymentQr);
    });

    test('nhận diện mã vạch sản phẩm 8-14 chữ số', () {
      expect(ScanItem.detectCategory('8934563138165'),
          ScanCategory.productBarcode);
      expect(ScanItem.detectCategory('12345670'), ScanCategory.productBarcode);
    });

    test('còn lại là văn bản', () {
      expect(ScanItem.detectCategory('Xin chào'), ScanCategory.textNote);
      expect(ScanItem.detectCategory('1234567'), ScanCategory.textNote);
    });
  });

  test('ScanItem lưu và đọc lại JSON không mất dữ liệu', () {
    final item = ScanItem(
      id: '1',
      rawCode: '8934563138165',
      title: 'Mì gói',
      category: ScanCategory.productBarcode,
      amount: 5000,
      scannedAt: DateTime(2026, 12, 9, 15, 30),
      brand: 'Acecook',
    );

    final restored = ScanItem.fromJson(item.toJson());

    expect(restored.rawCode, item.rawCode);
    expect(restored.title, item.title);
    expect(restored.category, item.category);
    expect(restored.amount, item.amount);
    expect(restored.scannedAt, item.scannedAt);
    expect(restored.brand, item.brand);
    expect(restored.imageUrl, isNull);
  });
}
