import 'dart:convert';
import 'package:http/http.dart' as http;

class ProductLookupResult {
  final String name;
  final String? brand;
  final String? imageUrl;

  const ProductLookupResult({
    required this.name,
    this.brand,
    this.imageUrl,
  });
}

class ProductLookupService {
  static Future<ProductLookupResult?> lookupBarcode(String barcode) async {
    final uri = Uri.parse(
      'https://world.openfoodfacts.org/api/v0/product/$barcode.json',
    );

    try {
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'BlueScanPro/1.0 (Flutter Student Project)'},
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['status'] != 1 || data['product'] is! Map<String, dynamic>) {
        return null;
      }

      final product = data['product'] as Map<String, dynamic>;
      final rawName = (product['product_name_vi'] as String?)?.trim();
      final fallbackName = (product['product_name'] as String?)?.trim();
      final name = (rawName != null && rawName.isNotEmpty)
          ? rawName
          : (fallbackName ?? '');

      if (name.isEmpty) return null;

      final brand = (product['brands'] as String?)?.trim();
      final imageUrl = (product['image_front_small_url'] as String?) ??
          (product['image_url'] as String?);

      return ProductLookupResult(
        name: name,
        brand: (brand != null && brand.isNotEmpty) ? brand : null,
        imageUrl: imageUrl,
      );
    } catch (_) {
      return null;
    }
  }
}
