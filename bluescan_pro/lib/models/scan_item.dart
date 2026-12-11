import 'dart:convert';

enum ScanCategory { productBarcode, paymentQr, webUrl, textNote }

class ScanItem {
  final String id;
  final String rawCode;
  final String title;
  final ScanCategory category;
  final double amount;
  final DateTime scannedAt;
  final String? brand;
  final String? imageUrl;

  ScanItem({
    required this.id,
    required this.rawCode,
    required this.title,
    required this.category,
    this.amount = 0,
    required this.scannedAt,
    this.brand,
    this.imageUrl,
  });

  static ScanCategory detectCategory(String code) {
    final lower = code.toLowerCase().trim();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('www.')) {
      return ScanCategory.webUrl;
    }
    if (lower.startsWith('000201')) {
      return ScanCategory.paymentQr;
    }
    if (RegExp(r'^\d{8,14}$').hasMatch(lower)) {
      return ScanCategory.productBarcode;
    }
    return ScanCategory.textNote;
  }

  static String defaultTitleFor(ScanCategory category) {
    switch (category) {
      case ScanCategory.productBarcode:
        return 'Sản phẩm mã vạch';
      case ScanCategory.paymentQr:
        return 'Mã QR Thanh toán';
      case ScanCategory.webUrl:
        return 'Liên kết Website';
      case ScanCategory.textNote:
        return 'Nội dung QR / Văn bản';
    }
  }

  String get categoryLabel {
    switch (category) {
      case ScanCategory.productBarcode:
        return 'Mã vạch';
      case ScanCategory.paymentQr:
        return 'Thanh toán';
      case ScanCategory.webUrl:
        return 'Website';
      case ScanCategory.textNote:
        return 'Văn bản';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'rawCode': rawCode,
      'title': title,
      'category': category.index,
      'amount': amount,
      'scannedAt': scannedAt.toIso8601String(),
      'brand': brand,
      'imageUrl': imageUrl,
    };
  }

  factory ScanItem.fromMap(Map<String, dynamic> map) {
    return ScanItem(
      id: map['id'] as String,
      rawCode: map['rawCode'] as String,
      title: map['title'] as String,
      category: ScanCategory.values[map['category'] as int],
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      scannedAt: DateTime.parse(map['scannedAt'] as String),
      brand: map['brand'] as String?,
      imageUrl: map['imageUrl'] as String?,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory ScanItem.fromJson(String source) =>
      ScanItem.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
