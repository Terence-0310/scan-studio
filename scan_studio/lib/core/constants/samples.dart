/// Một ảnh mẫu offline đóng gói sẵn trong app (thư mục assets/samples/).
class SampleImage {
  const SampleImage(this.label, this.asset, this.description);

  final String label;
  final String asset;
  final String description;
}

/// Danh mục ảnh mẫu dùng để demo khi không có mã thật trong tay.
///
/// Kết quả nhận diện LUÔN do engine phân tích ảnh thật — app không ghi sẵn
/// kết quả nào cho các ảnh này.
class Samples {
  Samples._();

  static const barcodes = [
    SampleImage(
      'Nhiều mã',
      'assets/samples/multi_codes.png',
      '4 mã khác loại trong cùng 1 ảnh',
    ),
    SampleImage('Website', 'assets/samples/qr_url.png', 'QR chứa liên kết'),
    SampleImage('Wi-Fi', 'assets/samples/qr_wifi.png', 'QR cấu hình Wi-Fi'),
    SampleImage('Danh bạ', 'assets/samples/qr_vcard.png', 'QR vCard'),
    SampleImage(
      'EAN-13',
      'assets/samples/barcode_ean13.png',
      'Mã vạch sản phẩm',
    ),
    SampleImage('Điện thoại', 'assets/samples/qr_phone.png', 'QR tel:'),
    SampleImage('SMS', 'assets/samples/qr_sms.png', 'QR SMSTO:'),
    SampleImage(
      'Ảnh mờ',
      'assets/samples/qr_blurry.png',
      'QR mờ, tương phản thấp — có thể không nhận diện được',
    ),
    SampleImage(
      'Không có mã',
      'assets/samples/no_code.png',
      'Ảnh không chứa mã nào — kết quả đúng là 0 mã',
    ),
  ];

  static const document = SampleImage(
    'Tài liệu',
    'assets/samples/document_sample.jpg',
    'Trang giấy chụp nghiêng để thử dò viền',
  );

  static const all = [...barcodes, document];
}
