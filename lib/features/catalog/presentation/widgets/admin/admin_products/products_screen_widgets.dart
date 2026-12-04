import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/core/utils/hardware_barcode_gun_detector.dart';

/// Manejador reutilizable de atajos de teclado y pistola de código de barras HID
/// para `AdminProductsScreen`.
class ProductsKeyboardHandler extends StatelessWidget {
  final FocusNode screenFocusNode;
  final FocusNode searchFocusNode;
  final TextEditingController searchController;
  final HardwareBarcodeGunDetector gunDetector;
  final bool canCreate;
  final bool Function() hasSelection;
  final ValueChanged<String> onBarcodeDetected;
  final VoidCallback onNewProduct;
  final VoidCallback onRefresh;
  final VoidCallback onToggleView;
  final VoidCallback onClearSelection;
  final VoidCallback onClearSearch;
  final Widget child;

  const ProductsKeyboardHandler({
    super.key,
    required this.screenFocusNode,
    required this.searchFocusNode,
    required this.searchController,
    required this.gunDetector,
    required this.canCreate,
    required this.hasSelection,
    required this.onBarcodeDetected,
    required this.onNewProduct,
    required this.onRefresh,
    required this.onToggleView,
    required this.onClearSelection,
    required this.onClearSearch,
    required this.child,
  });

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (FocusUtils.hasSystemModifier) return KeyEventResult.ignored;

    final barcode = gunDetector.onKeyEvent(event);
    if (barcode != null) {
      onBarcodeDetected(barcode);
      return KeyEventResult.handled;
    }

    final primaryContext = FocusManager.instance.primaryFocus?.context;
    final hasAnyEditableFocus =
        FocusUtils.isInputFieldFocused(searchFocusNode) ||
        (primaryContext != null &&
            (primaryContext.widget is EditableText ||
                primaryContext.findAncestorWidgetOfExactType<EditableText>() !=
                    null ||
                primaryContext.findAncestorStateOfType<EditableTextState>() !=
                    null));

    if (hasAnyEditableFocus) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        searchFocusNode.unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
        screenFocusNode.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.slash) {
      searchFocusNode.requestFocus();
      searchController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: searchController.text.length,
      );
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyN) {
      if (canCreate) {
        onNewProduct();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.keyR) {
      onRefresh();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyV) {
      onToggleView();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape) {
      if (hasSelection()) {
        onClearSelection();
        return KeyEventResult.handled;
      }
      if (searchController.text.isNotEmpty) {
        searchController.clear();
        onClearSearch();
        return KeyEventResult.handled;
      }
      if (searchFocusNode.hasFocus) {
        searchFocusNode.unfocus();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: screenFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: child,
    );
  }
}

/// Estado vacío limpio cuando ningún producto coincide con la búsqueda o filtros.
class ProductsEmptyState extends StatelessWidget {
  final VoidCallback onResetFilters;

  const ProductsEmptyState({super.key, required this.onResetFilters});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(
                  alpha: isDark ? 0.16 : 0.06,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 32,
                color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No se encontraron productos',
              style: TextStyle(
                color:
                    isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Prueba ajustando el término de búsqueda o cambiando los filtros seleccionados.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color:
                    isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onResetFilters,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Restablecer Filtros'),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppColors.radiusSm),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner discreto no bloqueante (SWR) cuando existe un error de red/servidor
/// durante la revalidación mientras se muestran productos en caché local.
class ProductsOfflineBanner extends StatelessWidget {
  final String message;
  final bool isNetworkError;
  final VoidCallback onRetry;

  const ProductsOfflineBanner({
    super.key,
    required this.message,
    required this.isNetworkError,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isNetworkError ? AppColors.warningDark : AppColors.danger;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(
              isNetworkError
                  ? Icons.wifi_off_rounded
                  : Icons.error_outline_rounded,
              size: 16,
              color: accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isNetworkError
                    ? 'Sin conexión — mostrando última copia en caché.'
                    : 'No se pudo actualizar: $message',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.darkTextPrimary : accent,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: accent,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              child: const Text(
                'Reintentar',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón flotante móvil estilo Apple HIG con desenfoque translúcido, borde 1px,
/// contracción orgánica al hacer scroll (220ms) y feedback háptico.
class ProductsMobileFab extends StatelessWidget {
  final bool extended;
  final VoidCallback onPressed;
  final String label;

  const ProductsMobileFab({
    super.key,
    required this.extended,
    required this.onPressed,
    this.label = 'Nuevo Producto',
  });

  bool get _isTouchPlatform =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.brandPrimary(context);
    final bgColor = accent.withValues(alpha: isDark ? 0.90 : 0.92);
    final borderColor =
        isDark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.24);

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              if (_isTouchPlatform) HapticFeedback.lightImpact();
              onPressed();
            },
            borderRadius: BorderRadius.circular(28),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 52,
              padding: EdgeInsets.symmetric(horizontal: extended ? 18 : 14),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: borderColor, width: 1),
                boxShadow: AppColors.cardShadow(opacity: 0.14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_rounded, color: Colors.white, size: 22),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child:
                        extended
                            ? Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(
                                label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            )
                            : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
