import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../utils/local_image_cache.dart';

/// Displays product thumbnail from local disk cache first (100% offline on mobile),
/// falling back to network URL and caching it silently for future offline use.
class ProductThumbnail extends StatefulWidget {
  final String? productId;
  final String imageUrl;
  final double size;
  final double borderRadius;

  const ProductThumbnail({
    super.key,
    this.productId,
    required this.imageUrl,
    this.size = 46,
    this.borderRadius = 10,
  });

  @override
  State<ProductThumbnail> createState() => _ProductThumbnailState();
}

class _ProductThumbnailState extends State<ProductThumbnail> {
  Uint8List? _localBytes;

  @override
  void initState() {
    super.initState();
    _loadLocalOrCache();
  }

  @override
  void didUpdateWidget(covariant ProductThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId ||
        oldWidget.imageUrl != widget.imageUrl) {
      _localBytes = null;
      _loadLocalOrCache();
    }
  }

  Future<void> _loadLocalOrCache() async {
    if (kIsWeb) return;
    final id = widget.productId;
    if (id == null || id.isEmpty) return;

    final inMem = LocalImageCache.getMemoryBytes(id);
    if (inMem != null) {
      if (mounted) setState(() => _localBytes = inMem);
      return;
    }

    final fromDisk = await LocalImageCache.getCachedBytes(id);
    if (fromDisk != null) {
      if (mounted) setState(() => _localBytes = fromDisk);
      return;
    }

    // Not cached locally yet: lazily download & save for future offline use
    if (widget.imageUrl.trim().isNotEmpty) {
      final downloaded = await LocalImageCache.cacheFromUrl(
        productId: id,
        imageUrl: widget.imageUrl,
      );
      if (downloaded != null && mounted) {
        setState(() => _localBytes = downloaded);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.imageUrl.trim();
    if (url.isEmpty && _localBytes == null) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: _localBytes != null
            ? Image.memory(
                _localBytes!,
                width: widget.size,
                height: widget.size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallbackIcon(),
              )
            : Image.network(
                url,
                width: widget.size,
                height: widget.size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallbackIcon(),
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: SizedBox(
                      width: widget.size * 0.34,
                      height: widget.size * 0.34,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _fallbackIcon() {
    return Icon(
      Icons.inventory_2_outlined,
      size: widget.size * 0.46,
      color: Colors.grey[400],
    );
  }
}
