import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/utils/isolate_utils.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/variant_draft_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_model.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_variant_model.dart';

class ProductsCatalogRemoteDataSource {
  final SupabaseClient _supabase;

  ProductsCatalogRemoteDataSource(this._supabase);

  String _mapStockFilterParam(CatalogStockFilter? filter) {
    return switch (filter) {
      CatalogStockFilter.inStock => 'in_stock',
      CatalogStockFilter.outOfStock => 'out_of_stock',
      _ => 'all',
    };
  }

  String _mapSortOptionParam(
    CatalogSortOption? sortOption, {
    required bool sortByPriceAsc,
  }) {
    if (sortOption != null) {
      return switch (sortOption) {
        CatalogSortOption.recent => 'recent',
        CatalogSortOption.nameAsc => 'name_asc',
        CatalogSortOption.nameDesc => 'name_desc',
        CatalogSortOption.priceAsc => 'price_asc',
        CatalogSortOption.priceDesc => 'price_desc',
        CatalogSortOption.costAsc => 'cost_asc',
        CatalogSortOption.costDesc => 'cost_desc',
        CatalogSortOption.highStock => 'high_stock',
        CatalogSortOption.lowStock => 'low_stock',
        CatalogSortOption.statusAsc => 'status_asc',
        CatalogSortOption.statusDesc => 'status_desc',
      };
    }
    return sortByPriceAsc ? 'price_asc' : 'recent';
  }

  Future<
    ({
      List<ProductEntity> products,
      int totalCount,
      CatalogMetricsSummary? metrics,
    })
  >
  getProducts({
    String? searchQuery,
    String? categoryId,
    String? brandId,
    bool? isActive,
    bool searchByIngredient = false,
    bool forCustomer = false,
    int limit = 15,
    int offset = 0,
    bool sortByPriceAsc = true,
    CatalogStockFilter? stockFilter,
    CatalogSortOption? sortOption,
  }) async {
    final cleanSearch = searchQuery?.trim();
    final rawResponse = await _supabase.rpc(
      'get_admin_catalog_page_rpc',
      params: {
        'p_search_query':
            (cleanSearch != null && cleanSearch.isNotEmpty)
                ? cleanSearch
                : null,
        'p_category_id':
            (categoryId != null && categoryId.isNotEmpty) ? categoryId : null,
        'p_brand_id': (brandId != null && brandId.isNotEmpty) ? brandId : null,
        'p_is_active': isActive,
        'p_search_by_ingredient': searchByIngredient,
        'p_stock_filter': _mapStockFilterParam(stockFilter),
        'p_sort_option': _mapSortOptionParam(
          sortOption,
          sortByPriceAsc: sortByPriceAsc,
        ),
        'p_for_customer': forCustomer,
        'p_limit': limit,
        'p_offset': offset,
      },
    );

    if (rawResponse is! Map) {
      return (
        products: <ProductEntity>[],
        totalCount: 0,
        metrics: const CatalogMetricsSummary.empty(),
      );
    }

    final payload = Map<String, dynamic>.from(rawResponse);
    final totalCount = (payload['total_count'] as num?)?.toInt() ?? 0;
    final rawMetrics = payload['metrics'];
    final CatalogMetricsSummary? metrics =
        rawMetrics is Map
            ? CatalogMetricsSummary.fromJson(
              Map<String, dynamic>.from(rawMetrics),
            )
            : null;
    final items = (payload['items'] as List?) ?? const [];

    if (items.isEmpty) {
      return (
        products: <ProductEntity>[],
        totalCount: totalCount,
        metrics: metrics,
      );
    }

    final entities = await IsolateUtils.run(() {
      return items
          .map(
            (json) =>
                ProductModel.fromJson(
                  Map<String, dynamic>.from(json as Map),
                ).toEntity(),
          )
          .toList(growable: false);
    });

    return (products: entities, totalCount: totalCount, metrics: metrics);
  }

  Future<int> bulkSetProductsActive(
    List<String> productIds,
    bool isActive,
  ) async {
    if (productIds.isEmpty) return 0;
    final result = await _supabase.rpc(
      'bulk_set_products_active_rpc',
      params: {'p_product_ids': productIds, 'p_is_active': isActive},
    );
    return (result as num?)?.toInt() ?? productIds.length;
  }

  Future<ProductEntity?> getProductById(String id) async {
    final response =
        await _supabase
            .from('products')
            .select(
              'id, name, is_active, description, category_id, brand_id, details, created_at, updated_at, stock_control, uses_batches, product_type, product_images(id, product_id, image_url, is_main, display_order), categories(name), brands(id, name, logo_url), warehouse_stock_batches(id, variant_id, warehouse_id, available_quantity, batch_number, expiry_date, product_id), product_variants(id, product_id, sku, barcode, unit_cost, sale_price, wholesale_price, wholesale_min_quantity, reorder_point, is_active, created_at, created_by, updated_by, product_images(id, product_id, image_url, is_main, display_order), variant_attribute_values(attribute_value_id, attribute_values(id, value, attributes(id, name))))',
            )
            .eq('id', id)
            .maybeSingle();

    if (response == null) return null;
    final model = ProductModel.fromJson(response);
    return model.toEntity();
  }

  Future<ProductVariantEntity?> getVariantById(String variantId) async {
    final response =
        await _supabase
            .from('product_variants')
            .select(
              'id, product_id, sku, barcode, unit_cost, sale_price, wholesale_price, wholesale_min_quantity, reorder_point, is_active, created_at, created_by, updated_by, product_images(id, product_id, image_url, is_main, display_order), variant_attribute_values(attribute_value_id, attribute_values(id, value, attributes(id, name)))',
            )
            .eq('id', variantId)
            .maybeSingle();

    if (response == null) return null;
    final model = ProductVariantModel.fromJson(response);
    return model.toEntity();
  }

  Future<List<VariantDraftEntity>> getVariantsDrafts(String productId) async {
    final response = await _supabase
        .from('product_variants')
        .select(
          'id, product_id, sku, barcode, unit_cost, sale_price, wholesale_price, wholesale_min_quantity, reorder_point, is_active, created_at, created_by, updated_by, product_images(id, product_id, image_url, is_main, display_order), variant_attribute_values(attribute_value_id, attribute_values(id, value, attributes(id, name)))',
        )
        .eq('product_id', productId)
        .eq('is_active', true)
        .order('created_at');

    return List<Map<String, dynamic>>.from(response).map((json) {
      final model = ProductVariantModel.fromJson(json);
      return VariantDraftEntity.fromVariant(model.toEntity());
    }).toList();
  }

  Future<Map<String, dynamic>> getActiveProductsAndVariants() async {
    final response = await _supabase
        .from('products')
        .select(
          'id, name, is_active, product_variants(id, product_id, sku, barcode, sale_price, is_active)',
        )
        .eq('is_active', true);

    final rawList = List<Map<String, dynamic>>.from(response);
    final products = <Map<String, dynamic>>[];
    final variants = <Map<String, dynamic>>[];

    for (final product in rawList) {
      final pVariants = (product['product_variants'] as List<dynamic>?) ?? [];
      products.add({
        'id': product['id'],
        'name': product['name'],
        'is_active': product['is_active'],
      });
      variants.addAll(pVariants.map((v) => Map<String, dynamic>.from(v)));
    }

    return {'products': products, 'variants': variants};
  }

  Future<List<Map<String, dynamic>>> searchProductsForEntry(String term) async {
    final clean = term.trim();
    if (clean.isEmpty) return const [];

    const entrySelect =
        'id, name, is_active, stock_control, uses_batches, product_type, '
        'product_images(id, product_id, image_url, is_main, display_order), '
        'product_variants(id, product_id, sku, barcode, unit_cost, sale_price, is_active)';

    final res = await _supabase
        .from('products')
        .select(entrySelect)
        .eq('is_active', true)
        .ilike('name', '%$clean%')
        .order('name', ascending: true)
        .limit(20);

    final list = List<Map<String, dynamic>>.from(res);

    if (list.length < 20) {
      final existingIds = list.map((p) => p['id'] as String).toSet();
      try {
        final variantMatches = await _supabase
            .from('product_variants')
            .select('product_id')
            .eq('is_active', true)
            .or('sku.ilike.%$clean%,barcode.ilike.%$clean%')
            .limit(20);

        final extraProductIds =
            (variantMatches as List)
                .map((v) => v['product_id'] as String?)
                .where((id) => id != null && !existingIds.contains(id))
                .cast<String>()
                .toSet()
                .toList();

        if (extraProductIds.isNotEmpty) {
          final extraProducts = await _supabase
              .from('products')
              .select(
                'id, name, uses_batches, product_images(image_url, is_main), product_variants(id, product_id, sku, barcode, unit_cost, sale_price, is_active)',
              )
              .eq('is_active', true)
              .inFilter('id', extraProductIds)
              .limit(20 - list.length);

          list.addAll(List<Map<String, dynamic>>.from(extraProducts));
        }
      } catch (e, st) {
        LoggerService.w(
          'Fallback en búsqueda secundaria por SKU/código de barras para "$clean"',
          tag: 'CATALOG_REMOTE_DS',
          error: e,
          stackTrace: st,
        );
      }
    }

    return list;
  }

  Future<void> setProductActive(String productId, bool isActive) async {
    await bulkSetProductsActive([productId], isActive);
  }

  Future<List<String>> deleteProductSafely(String id) async {
    final response = await _supabase.rpc(
      'delete_product_safely',
      params: {'p_product_id': id},
    );
    return (response as List<dynamic>?)?.map((e) => e.toString()).toList() ??
        [];
  }

  Future<void> deleteVariant(String variantId) async {
    await _supabase.from('product_variants').delete().eq('id', variantId);
  }

  Future<void> deactivateVariant(String variantId) async {
    await _supabase
        .from('product_variants')
        .update({'is_active': false})
        .eq('id', variantId);
  }

  Future<void> saveProductComplete(Map<String, dynamic> jsonPayload) async {
    await _supabase.rpc(
      'save_product_complete',
      params: {'payload': jsonPayload},
    );
  }
}
