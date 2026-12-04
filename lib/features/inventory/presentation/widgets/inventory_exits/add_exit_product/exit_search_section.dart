import 'dart:async';

import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_model.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_variant_model.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/products_repository.dart';
import 'package:danilore_one_app/features/inventory/data/cache/exit_product_cache.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/add_exit_product/exit_sheet_helpers.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_camera_scanner_dialog.dart';

/// Buscador de productos inline para el modal de salidas.
/// Renderiza los resultados dentro del cuerpo scrollable (sin Overlay flotante)
/// evitando tapar los botones de acción del diálogo y reportando errores explícitos.
class ExitSearchSection extends StatefulWidget {
  final String warehouseId;
  final bool autofocus;
  final ProductsRepository repository;
  final ValueChanged<ProductModel> onProductSelected;
  final ValueChanged<ProductVariantModel>? onVariantSelected;

  const ExitSearchSection({
    super.key,
    required this.warehouseId,
    required this.repository,
    required this.onProductSelected,
    this.onVariantSelected,
    this.autofocus = true,
  });

  @override
  State<ExitSearchSection> createState() => _ExitSearchSectionState();
}

class _ExitSearchSectionState extends State<ExitSearchSection> {
  static const String _tag = 'ExitSearchSection';

  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounceTimer;
  int _searchGen = 0;
  bool _isSearching = false;
  bool _hasSearched = false;
  List<ProductModel> _results = const [];
  String? _searchError;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged(String raw) {
    final query = raw.trim();
    _debounceTimer?.cancel();

    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _hasSearched = false;
        _results = const [];
        _searchError = null;
      });
      return;
    }

    final cached = ExitProductCache.instance.getSearchResults(query);
    if (cached != null) {
      setState(() {
        _isSearching = false;
        _hasSearched = true;
        _results = cached;
        _searchError = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchError = null;
    });

    final gen = ++_searchGen;
    _debounceTimer = Timer(
      const Duration(milliseconds: 280),
      () => _executeSearch(query, gen),
    );
  }

  Future<void> _executeSearch(String query, int gen) async {
    if (!mounted || gen != _searchGen) return;

    final res = await widget.repository.searchProductsForEntry(query);
    if (!mounted || gen != _searchGen) return;

    res.fold(
      (failure) {
        LoggerService.w(
          'Error buscando productos en salida: ${failure.message}',
          tag: _tag,
        );
        setState(() {
          _isSearching = false;
          _hasSearched = true;
          _results = const [];
          _searchError = failure.message;
        });
      },
      (items) {
        final products =
            items
                .map((p) => ProductModel.fromJson(Map<String, dynamic>.from(p)))
                .toList();
        ExitProductCache.instance.putSearchResults(query, products);
        setState(() {
          _isSearching = false;
          _hasSearched = true;
          _results = products;
          _searchError = null;
        });
      },
    );
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchGen++;
    _ctrl.clear();
    setState(() {
      _isSearching = false;
      _hasSearched = false;
      _results = const [];
      _searchError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ExitFieldLabel('Producto'),
        const SizedBox(height: 8),
        TextField(
          controller: _ctrl,
          focusNode: _focusNode,
          autofocus: widget.autofocus,
          textInputAction: TextInputAction.search,
          style: textTheme.bodyLarge,
          onChanged: _onTextChanged,
          decoration: exitInputDecoration(
            hint: 'Buscar por nombre, SKU o código...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.textMuted,
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isSearching)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else if (_ctrl.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                      size: 18,
                    ),
                    tooltip: 'Limpiar búsqueda',
                    splashRadius: 18,
                    onPressed: _clearSearch,
                  ),
                IconButton(
                  icon: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  tooltip: 'Escanear código (QR / Barras)',
                  splashRadius: 18,
                  onPressed: () async {
                    final res = await PosCameraScannerDialog.show(
                      context,
                      warehouseId: widget.warehouseId,
                    );
                    if (res != null && mounted) {
                      widget.onProductSelected(
                        ProductModel.fromEntity(res.product),
                      );
                      if (res.variant != null &&
                          widget.onVariantSelected != null) {
                        widget.onVariantSelected!(
                          ProductVariantModel.fromEntity(res.variant!),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        if (_searchError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 18,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _searchError!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final q = _ctrl.text.trim();
                    if (q.isNotEmpty) {
                      setState(() {
                        _isSearching = true;
                        _searchError = null;
                      });
                      _executeSearch(q, ++_searchGen);
                    }
                  },
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ] else if (_results.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 260),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _results.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final p = _results[index];
                String? imgUrl;
                if (p.images.isNotEmpty) {
                  imgUrl =
                      p.images
                          .firstWhere(
                            (img) => img.isMain,
                            orElse: () => p.images.first,
                          )
                          .imageUrl;
                }
                final variantCount = p.productVariants.length;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: ExitProductThumbnail(imageUrl: imgUrl, size: 44),
                  title: Text(
                    p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle:
                      variantCount > 1
                          ? Text(
                            '$variantCount variantes',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          )
                          : null,
                  onTap: () {
                    AppFeedbackService.lightImpact();
                    widget.onProductSelected(p);
                  },
                );
              },
            ),
          ),
        ] else if (_hasSearched &&
            !_isSearching &&
            _ctrl.text.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'No se encontraron productos para "${_ctrl.text.trim()}".',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ] else if (_ctrl.text.trim().isEmpty)
          const ExitSearchHint(),
      ],
    );
  }
}
