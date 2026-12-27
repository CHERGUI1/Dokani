import 'dart:convert';
import 'package:http/http.dart' as http;

class BarcodeLookupResult {
  final String name;
  final String imageUrl;
  final String source;

  const BarcodeLookupResult({
    required this.name,
    required this.imageUrl,
    required this.source,
  });
}

/// Fast, keyless, offline-safe product lookup using Open Beauty Facts & Open Food Facts.
class BarcodeLookupService {
  static const Map<String, String> _headers = {
    'User-Agent': 'DOKANI-POS/1.0 (https://github.com/CHERGUI1/Dokani)',
    'Accept': 'application/json',
  };

  static const String _fields =
      'product_name,product_name_ar,product_name_fr,brands,quantity,image_front_small_url,image_url';

  static Future<BarcodeLookupResult?> lookup(
    String rawBarcode, {
    required bool preferArabic,
  }) async {
    final barcode = rawBarcode.trim();
    if (barcode.length < 6) return null;

    try {
      final results = await Future.wait<BarcodeLookupResult?>([
        _queryEndpoint(
          host: 'world.openbeautyfacts.org',
          barcode: barcode,
          sourceName: 'Open Beauty Facts',
          preferArabic: preferArabic,
        ),
        _queryEndpoint(
          host: 'world.openfoodfacts.org',
          barcode: barcode,
          sourceName: 'Open Food Facts',
          preferArabic: preferArabic,
        ),
      ]);

      // Prefer whichever returned both a name and an image, otherwise first valid result
      final withImage = results
          .where((r) => r != null && r.name.isNotEmpty && r.imageUrl.isNotEmpty)
          .firstOrNull;
      if (withImage != null) return withImage;

      return results.where((r) => r != null && r.name.isNotEmpty).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  static Future<BarcodeLookupResult?> _queryEndpoint({
    required String host,
    required String barcode,
    required String sourceName,
    required bool preferArabic,
  }) async {
    try {
      final uri = Uri.https(
        host,
        '/api/v2/product/$barcode.json',
        {'fields': _fields},
      );
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 4));

      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['status'] != 1) return null;

      final product = decoded['product'] as Map<String, dynamic>?;
      if (product == null) return null;

      final nameAr = (product['product_name_ar'] as String?)?.trim() ?? '';
      final nameFr = (product['product_name_fr'] as String?)?.trim() ?? '';
      final nameGeneric = (product['product_name'] as String?)?.trim() ?? '';
      final brands = (product['brands'] as String?)?.trim() ?? '';
      final quantity = (product['quantity'] as String?)?.trim() ?? '';

      String baseName;
      if (preferArabic) {
        baseName = nameAr.isNotEmpty
            ? nameAr
            : (nameFr.isNotEmpty ? nameFr : nameGeneric);
      } else {
        baseName = nameFr.isNotEmpty
            ? nameFr
            : (nameGeneric.isNotEmpty ? nameGeneric : nameAr);
      }

      if (baseName.isEmpty && brands.isEmpty) return null;

      final primaryBrand = brands.split(',').first.trim();
      final parts = <String>[];
      if (primaryBrand.isNotEmpty &&
          !baseName.toLowerCase().contains(primaryBrand.toLowerCase())) {
        parts.add(primaryBrand);
      }
      if (baseName.isNotEmpty) {
        parts.add(baseName);
      }
      if (quantity.isNotEmpty &&
          !baseName.toLowerCase().contains(quantity.toLowerCase())) {
        parts.add(quantity);
      }

      final imageSmall =
          (product['image_front_small_url'] as String?)?.trim() ?? '';
      final imageFull = (product['image_url'] as String?)?.trim() ?? '';

      return BarcodeLookupResult(
        name: parts.join(' ').trim(),
        imageUrl: imageSmall.isNotEmpty ? imageSmall : imageFull,
        source: sourceName,
      );
    } catch (_) {
      return null;
    }
  }
}
