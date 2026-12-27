import 'package:flutter/material.dart';

class ProductThumbnail extends StatelessWidget {
  final String imageUrl;
  final double size;
  final double borderRadius;

  const ProductThumbnail({
    super.key,
    required this.imageUrl,
    this.size = 46,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFF1F5F9),
        child: Image.network(
          imageUrl.trim(),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(
            Icons.inventory_2_outlined,
            size: size * 0.48,
            color: Colors.grey[400],
          ),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Center(
              child: SizedBox(
                width: size * 0.36,
                height: size * 0.36,
                child: const CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
        ),
      ),
    );
  }
}
