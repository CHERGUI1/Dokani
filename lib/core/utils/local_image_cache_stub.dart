import 'dart:typed_data';

class LocalImageCache {
  static Uint8List? getMemoryBytes(String productId) => null;

  static Future<Uint8List?> getCachedBytes(String productId) async => null;

  static Future<Uint8List?> cacheFromUrl({
    required String productId,
    required String imageUrl,
  }) async =>
      null;

  static Future<void> deleteCachedImage(String productId) async {}
}
