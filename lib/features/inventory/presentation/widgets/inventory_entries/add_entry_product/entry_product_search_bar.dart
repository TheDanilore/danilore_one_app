import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_model.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_variant_model.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/add_entry_product/add_entry_product_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/add_entry_product/entry_product_common_widgets.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/add_entry_product/entry_product_formatters.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_camera_scanner_dialog.dart';

/// Buscador de productos inline para el modal de entradas.
/// Renderiza los resultados dentro del cuerpo scrollable (sin Overlay flotante)
/// evitando tapar los botones de acción del diálogo y reportando errores de red explícitos.
class EntryProductSearchBar extends StatefulWidget {
  final String? warehouseId;
  final bool autofocus;
  final ValueChanged<ProductModel> onProductSelected;
  final ValueChanged<ProductVariantModel?> onVariantSelected;
  final ValueChanged<String>? onQueryChanged;
  final ValueChanged<bool>? onLoadingChanged;
  final ValueChanged<bool>? onNoResultsChanged;

  const EntryProductSearchBar({
    super.key,
    this.warehouseId,
    this.autofocus = true,
    required this.onProductSelected,
    required this.onVariantSelected,
    this.onQueryChanged,
    this.onLoadingChanged,
    this.onNoResultsChanged,
  });

  @override
  State<EntryProductSearchBar> createState() => _EntryProductSearchBarState();
}

class _EntryProductSearchBarState extends State<EntryProductSearchBar> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounceTimer;
  int _searchGen = 0;
  bool _isSearching = false;
  List<ProductModel> _results = const [];
  String? _searchError;
  String _lastQuery = '';

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged(String raw) {
    final query = raw.trim();
    if (query != _lastQuery) {
      _lastQuery = query;
      widget.onQueryChanged?.call(query);
    }

    _debounceTimer?.cancel();

    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _results = const [];
        _searchError = null;
      });
      widget.onLoadingChanged?.call(false);
      widget.onNoResultsChanged?.call(false);
      return;
    }

    if (!_isSearching) {
      setState(() {
        _isSearching = true;
        _searchError = null;
      });
      widget.onLoadingChanged?.call(true);
    }

    final gen = ++_searchGen;
    _debounceTimer = Timer(
      const Duration(milliseconds: 250),
      () => _executeSearch(query, gen),
    );
  }

  Future<void> _executeSearch(String query, int gen) async {
    if (!mounted || gen != _searchGen) return;

    final cubit = context.read<AddEntryProductCubit>();
    final res = await cubit.searchProductsResult(query);
    if (!mounted || gen != _searchGen) return;

    res.fold(
      (failure) {
        setState(() {
          _isSearching = false;
          _results = const [];
          _searchError = failure.message;
        });
        widget.onLoadingChanged?.call(false);
        widget.onNoResultsChanged?.call(false);
      },
      (items) {
        setState(() {
          _isSearching = false;
          _results = items;
          _searchError = null;
        });
        widget.onLoadingChanged?.call(false);
        widget.onNoResultsChanged?.call(items.isEmpty);
      },
    );
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchGen++;
    _ctrl.clear();
    _lastQuery = '';
    setState(() {
      _isSearching = false;
      _results = const [];
      _searchError = null;
    });
    widget.onQueryChanged?.call('');
    widget.onLoadingChanged?.call(false);
    widget.onNoResultsChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _ctrl,
          focusNode: _focusNode,
          autofocus: widget.autofocus,
          textInputAction: TextInputAction.search,
          style: textTheme.bodyLarge,
          onChanged: _onTextChanged,
          decoration: entryInputDecoration(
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
                      if (res.variant != null) {
                        widget.onVariantSelected(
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
                  leading: EntryProductThumbnail(imageUrl: imgUrl, size: 44),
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
                    widget.onQueryChanged?.call('');
                    widget.onNoResultsChanged?.call(false);
                    widget.onProductSelected(p);
                  },
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
