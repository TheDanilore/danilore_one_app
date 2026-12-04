import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';

/// Utilidad para obtener el monograma (1 o 2 iniciales) del nombre del producto.
String getProductMonogram(String name) {
  final clean = name.trim();
  if (clean.isEmpty) return 'PR';
  final parts = clean.split(RegExp(r'\s+'));
  if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
  return clean.length >= 2
      ? clean.substring(0, 2).toUpperCase()
      : clean[0].toUpperCase();
}

/// Avatar de producto optimizado para dispositivos de baja gama:
/// usa caché en disco + decodificación acotada en RAM (`memCacheWidth <= 128 px`)
/// y fallback estático a monograma (0 spinners 60fps en listas).
class ProductAvatar extends StatelessWidget {
  final ProductEntity product;
  final double size;

  const ProductAvatar({super.key, required this.product, required this.size});

  @override
  Widget build(BuildContext context) {
    final imageUrl = product.primaryImageUrl?.trim();
    final borderRadius = BorderRadius.circular(size > 44 ? 14 : 8);

    if (imageUrl != null && imageUrl.isNotEmpty) {
      final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
      final cachePx = (size * dpr).round().clamp(48, 128);

      return ClipRRect(
        borderRadius: borderRadius,
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          memCacheWidth: cachePx,
          memCacheHeight: cachePx,
          maxWidthDiskCache: cachePx * 2,
          maxHeightDiskCache: cachePx * 2,
          fadeInDuration: const Duration(milliseconds: 120),
          placeholder:
              (_, _) => ProductMonogramAvatar(name: product.name, size: size),
          errorWidget:
              (_, _, _) =>
                  ProductMonogramAvatar(name: product.name, size: size),
        ),
      );
    }

    return ProductMonogramAvatar(name: product.name, size: size);
  }
}

/// Monograma estético con las iniciales del producto.
class ProductMonogramAvatar extends StatelessWidget {
  final String name;
  final double size;

  const ProductMonogramAvatar({
    super.key,
    required this.name,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final monogram = getProductMonogram(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color:
            isDark
                ? const Color(0xFF1E293B)
                : AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(size > 44 ? 14 : 8),
        border: Border.all(
          color:
              isDark
                  ? const Color(0xFF334155)
                  : AppColors.primary.withValues(alpha: 0.12),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        monogram,
        style: TextStyle(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
          color: isDark ? const Color(0xFF94A3B8) : AppColors.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
