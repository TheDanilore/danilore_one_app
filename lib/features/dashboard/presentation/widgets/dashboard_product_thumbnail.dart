import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Miniatura optimizada para dispositivos de gama baja con decodificación
/// acotada en RAM (`memCacheWidth` / `memCacheHeight` máx. 128 px).
class DashboardProductThumbnail extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final double borderRadius;
  final IconData fallbackIcon;
  final Color? fallbackBackgroundColor;
  final Color? fallbackIconColor;

  const DashboardProductThumbnail({
    super.key,
    required this.imageUrl,
    this.size = 36,
    this.borderRadius = 9,
    this.fallbackIcon = Icons.inventory_2_outlined,
    this.fallbackBackgroundColor,
    this.fallbackIconColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
    final cachePx = (size * dpr).round().clamp(48, 128);

    final bgColor =
        fallbackBackgroundColor ??
        (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9));
    final iconColor = fallbackIconColor ?? const Color(0xFF94A3B8);

    Widget fallback() => Container(
      color: bgColor,
      alignment: Alignment.center,
      child: Icon(fallbackIcon, size: size * 0.48, color: iconColor),
    );

    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child:
          hasImage
              ? CachedNetworkImage(
                imageUrl: imageUrl!.trim(),
                fit: BoxFit.cover,
                memCacheWidth: cachePx,
                memCacheHeight: cachePx,
                maxWidthDiskCache: cachePx * 2,
                maxHeightDiskCache: cachePx * 2,
                fadeInDuration: const Duration(milliseconds: 120),
                placeholder: (_, _) => fallback(),
                errorWidget: (_, _, _) => fallback(),
              )
              : fallback(),
    );
  }
}
