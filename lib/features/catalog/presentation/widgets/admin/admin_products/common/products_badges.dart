import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/catalog/presentation/utils/catalog_formatters.dart';

/// Píldora de estado Activo/Inactivo con soporte para micro-interacción y tooltip.
class ProductStatusPill extends StatelessWidget {
  final bool isActive;
  final VoidCallback? onTap;
  final bool isDense;

  const ProductStatusPill({
    super.key,
    required this.isActive,
    this.onTap,
    this.isDense = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bgColor =
        isActive ? AppColors.successBg(context) : AppColors.chipBg(context);
    final textColor =
        isActive
            ? AppColors.successText(context)
            : AppColors.txtSecondary(context);
    final dotColor =
        isActive
            ? (isDark ? AppColors.darkSuccessText : AppColors.success)
            : AppColors.txtMutedAccessible(context);
    final borderColor =
        isActive ? AppColors.successBorder(context) : AppColors.brd(context);

    return Tooltip(
      message:
          onTap == null
              ? (isActive ? 'Activo' : 'Inactivo')
              : (isActive ? 'Clic para desactivar' : 'Clic para activar'),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(
              horizontal: isDense ? 8 : 10,
              vertical: isDense ? 3 : 4.5,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isActive ? 'Activo' : 'Inactivo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isDense ? 11 : 12,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Badge de stock semántico accesible WCAG AAA con micro-icono y bordes definidos.
class ProductStockBadge extends StatelessWidget {
  final int stock;

  const ProductStockBadge({super.key, required this.stock});

  @override
  Widget build(BuildContext context) {
    final isOut = stock <= 0;
    final isLow = stock > 0 && stock <= 5;

    final Color bgColor;
    final Color textColor;
    final Color borderColor;
    final IconData iconData;
    final String text;

    if (isOut) {
      bgColor = AppColors.dangerBg(context);
      textColor = AppColors.dangerText(context);
      borderColor = AppColors.dangerBorder(context);
      iconData = Icons.highlight_off_rounded;
      text = 'Agotado';
    } else if (isLow) {
      bgColor = AppColors.warningBg(context);
      textColor = AppColors.warningText(context);
      borderColor = AppColors.warningBorder(context);
      iconData = Icons.warning_amber_rounded;
      text = 'Bajo ($stock)';
    } else {
      bgColor = AppColors.tealBg(context);
      textColor = AppColors.tealText(context);
      borderColor = AppColors.tealBorder(context);
      iconData = Icons.check_circle_outline_rounded;
      text = '${CatalogFormatters.formatInt(stock)} unid.';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconData, size: 12, color: textColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: AppColors.tabularFigures,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge del tipo de producto (Físico, Digital, Medicamento, etc.).
class ProductTypeBadge extends StatelessWidget {
  final String type;

  const ProductTypeBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lower = type.toLowerCase();
    final isGood = lower == 'good' || lower == 'fisico' || lower == 'físico';
    final isService = lower == 'servicio' || lower == 'digital';
    final isMedicine = lower == 'medicamento';

    final String label;
    final IconData icon;
    final Color textColor;
    final Color bgColor;

    if (isGood) {
      label = 'Físico';
      icon = Icons.inventory_2_outlined;
      textColor =
          isDark
              ? AppColors.darkTextSecondary
              : AppColors.badgeNeutralTextLight;
      bgColor = AppColors.chipBg(context);
    } else if (isService) {
      label = 'Digital';
      icon = Icons.cloud_outlined;
      textColor = AppColors.purpleText(context);
      bgColor = AppColors.purpleBg(context);
    } else if (isMedicine) {
      label = 'Medicamento';
      icon = Icons.medication_outlined;
      textColor = AppColors.infoText(context);
      bgColor = AppColors.infoBg(context);
    } else {
      label = type;
      icon = Icons.category_outlined;
      textColor =
          isDark
              ? AppColors.darkTextSecondary
              : AppColors.badgeNeutralTextLight;
      bgColor = AppColors.chipBg(context);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: textColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: textColor,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip segmentado de filtro con soporte para iconos e interactividad animada.
class ProductSegmentChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;

  const ProductSegmentChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppColors.radiusSm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? AppColors.primary
                  : (isDark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.background),
          borderRadius: BorderRadius.circular(AppColors.radiusSm),
          border: Border.all(
            color:
                isSelected
                    ? AppColors.primary
                    : (isDark ? AppColors.darkBorder : AppColors.border),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color:
                    isSelected
                        ? Colors.white
                        : (iconColor ??
                            (isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary)),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color:
                    isSelected
                        ? Colors.white
                        : (isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
