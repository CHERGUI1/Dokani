import 'dart:convert';
import 'package:http/http.dart' as http;

class BarcodeLookupResult {
  final String barcode;
  final String name;
  final String imageUrl;
  final String source;

  const BarcodeLookupResult({
    this.barcode = '',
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
      'code,product_name,product_name_ar,product_name_fr,brands,quantity,image_front_small_url,image_url';

  static Future<BarcodeLookupResult?> lookup(
    String rawBarcode, {
    required bool preferArabic,
  }) async {
    final barcode = rawBarcode.trim();
    if (barcode.length < 6) return null;

    try {
      final results = await Future.wait<BarcodeLookupResult?>([
        _queryByBarcode(
          host: 'world.openbeautyfacts.org',
          barcode: barcode,
          sourceName: 'Open Beauty Facts',
          preferArabic: preferArabic,
        ),
        _queryByBarcode(
          host: 'world.openfoodfacts.org',
          barcode: barcode,
          sourceName: 'Open Food Facts',
          preferArabic: preferArabic,
        ),
      ]);

      final withImage = results
          .where((r) => r != null && r.name.isNotEmpty && r.imageUrl.isNotEmpty)
          .firstOrNull;
      if (withImage != null) return withImage;

      return results.where((r) => r != null && r.name.isNotEmpty).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  /// Searches Open Beauty Facts & Open Food Facts by product name (offline-safe).
  static Future<List<BarcodeLookupResult>> searchByName(
    String rawQuery, {
    required bool preferArabic,
  }) async {
    final query = rawQuery.trim();
    if (query.length < 2) return const [];

    try {
      final results = await Future.wait<List<BarcodeLookupResult>>([
        _queryByName(
          host: 'world.openbeautyfacts.org',
          query: query,
          sourceName: 'Open Beauty Facts',
          preferArabic: preferArabic,
        ),
        _queryByName(
          host: 'world.openfoodfacts.org',
          query: query,
          sourceName: 'Open Food Facts',
          preferArabic: preferArabic,
        ),
      ]);

      final merged = <BarcodeLookupResult>[];
      final seenKeys = <String>{};
      for (final list in results) {
        for (final item in list) {
          final key = item.barcode.isNotEmpty
              ? item.barcode
              : item.name.toLowerCase();
          if (seenKeys.add(key)) {
            merged.add(item);
          }
        }
      }

      // Prioritize results with images
      merged.sort((a, b) {
        final aImg = a.imageUrl.isNotEmpty ? 1 : 0;
        final bImg = b.imageUrl.isNotEmpty ? 1 : 0;
        return bImg.compareTo(aImg);
      });

      return merged.take(10).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<BarcodeLookupResult?> _queryByBarcode({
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

      return _parseProductMap(
        product,
        fallbackBarcode: barcode,
        sourceName: sourceName,
        preferArabic: preferArabic,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<List<BarcodeLookupResult>> _queryByName({
    required String host,
    required String query,
    required String sourceName,
    required bool preferArabic,
  }) async {
    try {
      final uri = Uri.https(
        host,
        '/cgi/search.pl',
        {
          'search_terms': query,
          'search_simple': '1',
          'action': 'process',
          'json': '1',
          'page_size': '6',
          'fields': _fields,
        },
      );
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final products = decoded['products'] as List<dynamic>?;
      if (products == null) return const [];

      final list = <BarcodeLookupResult>[];
      for (final raw in products) {
        if (raw is Map<String, dynamic>) {
          final parsed = _parseProductMap(
            raw,
            fallbackBarcode: '',
            sourceName: sourceName,
            preferArabic: preferArabic,
          );
          if (parsed != null) list.add(parsed);
        }
      }
      return list;
    } catch (_) {
      return const [];
    }
  }

  static BarcodeLookupResult? _parseProductMap(
    Map<String, dynamic> product, {
    required String fallbackBarcode,
    required String sourceName,
    required bool preferArabic,
  }) {
    final code = (product['code']?.toString().trim() ?? '');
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

    final finalName = parts.join(' ').trim();
    if (finalName.isEmpty) return null;

    final imageSmall =
        (product['image_front_small_url'] as String?)?.trim() ?? '';
    final imageFull = (product['image_url'] as String?)?.trim() ?? '';

    return BarcodeLookupResult(
      barcode: code.isNotEmpty ? code : fallbackBarcode,
      name: finalName,
      imageUrl: imageSmall.isNotEmpty ? imageSmall : imageFull,
      source: sourceName,
    );
  }
}
