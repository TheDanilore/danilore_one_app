import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Overlay desacoplado de historial de búsquedas recientes para [CatalogHeader].
class CatalogSearchHistoryOverlay extends StatelessWidget {
  final LayerLink layerLink;
  final List<String> history;
  final ValueChanged<String> onSelect;
  final ValueChanged<int> onRemoveAt;
  final VoidCallback onClearAll;

  const CatalogSearchHistoryOverlay({
    super.key,
    required this.layerLink,
    required this.history,
    required this.onSelect,
    required this.onRemoveAt,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 900;

    return Positioned(
      width: isDesktop ? 420 : (screenWidth - 32),
      child: CompositedTransformFollower(
        link: layerLink,
        showWhenUnlinked: false,
        offset: const Offset(0, 48),
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(12),
          shadowColor: Colors.black.withValues(alpha: isDark ? 0.4 : 0.15),
          color: isDark ? AppColors.darkSurface : Colors.white,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.border,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Búsquedas Recientes',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color:
                              isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                        ),
                      ),
                      InkWell(
                        onTap: onClearAll,
                        child: const Text(
                          'Limpiar',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 180),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: history.length,
                    itemBuilder: (context, index) {
                      final item = history[index];
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 0,
                        ),
                        visualDensity: VisualDensity.compact,
                        leading: Icon(
                          Icons.history_rounded,
                          size: 16,
                          color:
                              isDark
                                  ? AppColors.darkTextMuted
                                  : AppColors.textMuted,
                        ),
                        title: Text(
                          item,
                          style: TextStyle(
                            fontSize: 13,
                            color:
                                isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color:
                                isDark
                                    ? AppColors.darkTextMuted
                                    : AppColors.textMuted,
                          ),
                          onPressed: () => onRemoveAt(index),
                        ),
                        onTap: () => onSelect(item),
                      );
                    },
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
