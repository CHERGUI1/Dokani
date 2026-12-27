import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class LocalImageCache {
  static final Map<String, Uint8List> _memoryCache = {};
  static Directory? _cacheDir;

  static const Map<String, String> _headers = {
    'User-Agent': 'DOKANI-POS/1.0 (https://github.com/CHERGUI1/Dokani)',
  };

  static Future<Directory> _getDir() async {
    if (_cacheDir != null) return _cacheDir!;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}product_images');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cacheDir = dir;
    return dir;
  }

  static String _safeKey(String productId) {
    return productId.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  }

  static Uint8List? getMemoryBytes(String productId) {
    if (productId.isEmpty) return null;
    return _memoryCache[_safeKey(productId)];
  }

  static Future<Uint8List?> getCachedBytes(String productId) async {
    if (productId.isEmpty) return null;
    final key = _safeKey(productId);
    final inMem = _memoryCache[key];
    if (inMem != null) return inMem;

    try {
      final dir = await _getDir();
      final file = File('${dir.path}${Platform.pathSeparator}$key.jpg');
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        if (bytes.isNotEmpty) {
          _memoryCache[key] = bytes;
          return bytes;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<Uint8List?> cacheFromUrl({
    required String productId,
    required String imageUrl,
  }) async {
    final url = imageUrl.trim();
    if (productId.isEmpty || url.isEmpty) return null;
    final key = _safeKey(productId);

    try {
      final response = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final bytes = response.bodyBytes;
        final dir = await _getDir();
        final file = File('${dir.path}${Platform.pathSeparator}$key.jpg');
        await file.writeAsBytes(bytes, flush: true);
        _memoryCache[key] = bytes;
        return bytes;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> deleteCachedImage(String productId) async {
    if (productId.isEmpty) return;
    final key = _safeKey(productId);
    _memoryCache.remove(key);
    try {
      final dir = await _getDir();
      final file = File('${dir.path}${Platform.pathSeparator}$key.jpg');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
