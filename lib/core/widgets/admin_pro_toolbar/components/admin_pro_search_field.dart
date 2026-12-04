import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

class AdminDesktopSearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final String? searchKeyHint;
  final bool searchOnSubmitOnly;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback onClearSearch;
  final VoidCallback? onScanBarcode;
  final String scanBarcodeTooltip;

  const AdminDesktopSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    this.searchKeyHint,
    required this.searchOnSubmitOnly,
    this.onSearchChanged,
    this.onSearchSubmitted,
    required this.onClearSearch,
    this.onScanBarcode,
    required this.scanBarcodeTooltip,
  });

  void _executeSearch(BuildContext context, [String? query]) {
    final text = query ?? controller.text;
    final trimmed = text.trim();
    onSearchSubmitted?.call(trimmed);
    onSearchChanged?.call(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final searchTooltipMsg =
        searchKeyHint != null && searchKeyHint!.isNotEmpty
            ? 'Buscar (Atajo: $searchKeyHint o Alt+$searchKeyHint)'
            : 'Buscar';

    return SizedBox(
      height: 40,
      child: Tooltip(
        message: searchTooltipMsg,
        waitDuration: const Duration(milliseconds: 600),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compactSearchBtn =
                constraints.maxWidth.isFinite && constraints.maxWidth < 240;

            return ListenableBuilder(
              listenable: Listenable.merge([controller, focusNode]),
              builder: (context, _) {
                final hasFocus = focusNode.hasFocus;
                final hasText = controller.text.isNotEmpty;
                final showSearchBtn = hasText || hasFocus;

                return Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? AppColors.darkSurfaceElevated
                            : AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color:
                          hasFocus
                              ? (isDark
                                  ? const Color(0xFF60A5FA)
                                  : AppColors.teal)
                              : (isDark
                                  ? AppColors.darkBorderSubtle
                                  : AppColors.border),
                      width: hasFocus ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          left: compactSearchBtn ? 8 : 11,
                          right: compactSearchBtn ? 4 : 6,
                        ),
                        child: Icon(
                          Icons.search_rounded,
                          color:
                              isDark ? const Color(0xFF60A5FA) : AppColors.teal,
                          size: 19,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          focusNode: focusNode,
                          onChanged: (val) {
                            if (searchOnSubmitOnly) {
                              if (val.isEmpty) {
                                _executeSearch(context, '');
                              }
                            } else {
                              onSearchChanged?.call(val);
                            }
                          },
                          onSubmitted: (val) => _executeSearch(context, val),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color:
                                isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                          ),
                          textAlignVertical: TextAlignVertical.center,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: hintText,
                            hintStyle: TextStyle(
                              color:
                                  isDark
                                      ? AppColors.darkTextMuted
                                      : AppColors.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      if (hasText)
                        IconButton(
                          icon: const Icon(
                            Icons.cancel_rounded,
                            color: AppColors.textMuted,
                            size: 17,
                          ),
                          tooltip: 'Limpiar búsqueda (Atajo: Esc)',
                          constraints: BoxConstraints(
                            minWidth: compactSearchBtn ? 24 : 28,
                            minHeight: 28,
                          ),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          splashRadius: 15,
                          onPressed: onClearSearch,
                        ),
                      if (onScanBarcode != null)
                        IconButton(
                          icon: const Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 18,
                          ),
                          color:
                              isDark
                                  ? const Color(0xFF60A5FA)
                                  : AppColors.tealDark,
                          tooltip: scanBarcodeTooltip,
                          constraints: BoxConstraints(
                            minWidth: compactSearchBtn ? 24 : 28,
                            minHeight: 28,
                          ),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          splashRadius: 15,
                          onPressed: () {
                            AppFeedbackService.lightImpact();
                            onScanBarcode!();
                          },
                        ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 180),
                          opacity: showSearchBtn ? 1.0 : 0.0,
                          child:
                              showSearchBtn
                                  ? Tooltip(
                                    message: 'Buscar (Atajo: Enter)',
                                    waitDuration: const Duration(
                                      milliseconds: 400,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 5),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: () => _executeSearch(context),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Ink(
                                            padding: EdgeInsets.symmetric(
                                              horizontal:
                                                  compactSearchBtn ? 6 : 8,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  isDark
                                                      ? const Color(
                                                        0xFF60A5FA,
                                                      ).withValues(alpha: 0.15)
                                                      : AppColors.teal
                                                          .withValues(
                                                            alpha: 0.1,
                                                          ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color:
                                                    isDark
                                                        ? const Color(
                                                          0xFF60A5FA,
                                                        ).withValues(alpha: 0.4)
                                                        : AppColors.teal
                                                            .withValues(
                                                              alpha: 0.35,
                                                            ),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.search_rounded,
                                                  size: 14,
                                                  color:
                                                      isDark
                                                          ? const Color(
                                                            0xFF60A5FA,
                                                          )
                                                          : AppColors.tealDark,
                                                ),
                                                if (!compactSearchBtn) ...[
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Buscar',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          isDark
                                                              ? const Color(
                                                                0xFF60A5FA,
                                                              )
                                                              : AppColors
                                                                  .tealDark,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  : const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class AdminMobileSearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final bool searchOnSubmitOnly;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback onClearSearch;
  final VoidCallback? onScanBarcode;
  final String scanBarcodeTooltip;

  const AdminMobileSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.searchOnSubmitOnly,
    this.onSearchChanged,
    this.onSearchSubmitted,
    required this.onClearSearch,
    this.onScanBarcode,
    required this.scanBarcodeTooltip,
  });

  void _executeSearch([String? query]) {
    final text = query ?? controller.text;
    final trimmed = text.trim();
    onSearchSubmitted?.call(trimmed);
    onSearchChanged?.call(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color:
                isDark
                    ? Colors.black.withValues(alpha: 0.15)
                    : Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: (val) {
          if (searchOnSubmitOnly) {
            if (val.isEmpty) {
              _executeSearch('');
            }
          } else {
            onSearchChanged?.call(val);
          }
        },
        onSubmitted: (val) => _executeSearch(val),
        textInputAction: TextInputAction.search,
        style: TextStyle(
          fontSize: 14,
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: hintText,
          hintStyle: TextStyle(
            color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
            fontSize: 13,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 36,
            minHeight: 36,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.textMuted,
            size: 19,
          ),
          suffixIconConstraints: const BoxConstraints(minHeight: 36),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final hasText = value.text.isNotEmpty;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasText)
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: AppColors.textMuted,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      splashRadius: 16,
                      onPressed: onClearSearch,
                    ),
                  if (onScanBarcode != null)
                    IconButton(
                      icon: Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 19,
                        color:
                            isDark
                                ? const Color(0xFF60A5FA)
                                : AppColors.primary,
                      ),
                      tooltip: scanBarcodeTooltip,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      splashRadius: 18,
                      onPressed: () {
                        AppFeedbackService.lightImpact();
                        onScanBarcode!();
                      },
                    ),
                  if (hasText)
                    IconButton(
                      icon: Icon(
                        Icons.search_rounded,
                        size: 19,
                        color:
                            isDark
                                ? const Color(0xFF60A5FA)
                                : AppColors.primary,
                      ),
                      tooltip: 'Buscar',
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      splashRadius: 18,
                      onPressed: () {
                        AppFeedbackService.lightImpact();
                        _executeSearch();
                      },
                    ),
                  const SizedBox(width: 4),
                ],
              );
            },
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 11,
          ),
        ),
      ),
    );
  }
}
