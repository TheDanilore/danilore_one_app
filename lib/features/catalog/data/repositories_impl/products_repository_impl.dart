import 'dart:collection';
import 'dart:typed_data';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/utils/friendly_error_message.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_image_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/variant_draft_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/attribute_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/bulk_import_models.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_variant_model.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_image_model.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/products_repository.dart';
import 'package:danilore_one_app/features/catalog/data/cache/catalog_lru_cache.dart';
import 'package:danilore_one_app/features/catalog/data/datasources/products_catalog_remote_datasource.dart';
import 'package:danilore_one_app/features/catalog/data/datasources/product_attributes_remote_datasource.dart';
import 'package:danilore_one_app/features/catalog/data/datasources/product_stock_remote_datasource.dart';
import 'package:danilore_one_app/features/catalog/data/datasources/product_media_remote_datasource.dart';
import 'package:danilore_one_app/features/catalog/data/datasources/product_bulk_import_remote_datasource.dart';
import 'package:danilore_one_app/features/catalog/data/datasources/product_reviews_remote_datasource.dart';

part 'products_repository_mutations.dart';

abstract class _ProductsRepositoryBase implements ProductsRepository {
  final SupabaseClient _supabase;
  late final ProductsCatalogRemoteDataSource _catalogDataSource;
  late final ProductAttributesRemoteDataSource _attributesDataSource;
  late final ProductStockRemoteDataSource _stockDataSource;
  late final ProductMediaRemoteDataSource _mediaDataSource;
  late final ProductBulkImportRemoteDataSource _bulkImportDataSource;
  late final ProductReviewsRemoteDataSource _reviewsDataSource;

  // L1 In-Memory Bounded LRU Cache para variantes activas y lotes (5 min TTL)
  static const int _maxVariantsBatchesCache = 25;
  static const Duration _variantsBatchesCacheTtl = Duration(minutes: 5);
  final LinkedHashMap<
    String,
    ({List<Map<String, dynamic>> data, DateTime timestamp})
  >
  _activeVariantsCache = LinkedHashMap();
  final LinkedHashMap<
    String,
    ({List<Map<String, dynamic>> data, DateTime timestamp})
  >
  _batchesForVariantCache = LinkedHashMap();

  // L1 In-Memory Cache para contexto de importación masiva (15 min TTL)
  static const Duration _importCatalogContextTtl = Duration(minutes: 15);
  ImportCatalogContext? _importCatalogContextCache;
  DateTime? _importCatalogContextCacheTime;

  void _cacheActiveVariants(String productId, List<Map<String, dynamic>> list) {
    _activeVariantsCache.remove(productId);
    if (_activeVariantsCache.length >= _maxVariantsBatchesCache) {
      _activeVariantsCache.remove(_activeVariantsCache.keys.first);
    }
    _activeVariantsCache[productId] = (data: list, timestamp: DateTime.now());
  }

  void _cacheBatchesForVariant(String key, List<Map<String, dynamic>> list) {
    _batchesForVariantCache.remove(key);
    if (_batchesForVariantCache.length >= _maxVariantsBatchesCache) {
      _batchesForVariantCache.remove(_batchesForVariantCache.keys.first);
    }
    _batchesForVariantCache[key] = (data: list, timestamp: DateTime.now());
  }

  void _clearLocalCaches() {
    _activeVariantsCache.clear();
    _batchesForVariantCache.clear();
    _importCatalogContextCache = null;
    _importCatalogContextCacheTime = null;
  }

  _ProductsRepositoryBase(this._supabase) {
    _catalogDataSource = ProductsCatalogRemoteDataSource(_supabase);
    _attributesDataSource = ProductAttributesRemoteDataSource(_supabase);
    _stockDataSource = ProductStockRemoteDataSource(_supabase);
    _mediaDataSource = ProductMediaRemoteDataSource(_supabase);
    _bulkImportDataSource = ProductBulkImportRemoteDataSource(_supabase);
    _reviewsDataSource = ProductReviewsRemoteDataSource(_supabase);
    CatalogLruCache.instance.registerClearListener(_clearLocalCaches);
  }

  Either<Failure, T> _handleError<T>(Object e, [StackTrace? st]) {
    LoggerService.e(
      'Error en ProductsRepositoryImpl',
      tag: 'PRODUCTS_REPO',
      error: e,
      stackTrace: st,
    );
    if (e is PostgrestException) {
      if (e.code == '23503') {
        return left(
          const ServerFailure(
            message:
                'No se puede eliminar: Este registro o sus valores están siendo utilizados por otros elementos (productos, variantes o inventario) en el sistema.',
            code: '23503',
          ),
        );
      }
      return left(
        ServerFailure(
          message: FriendlyErrorMessage.format(e),
          code: e.code ?? 'POSTGREST_ERROR',
        ),
      );
    } else if (e is StorageException) {
      return left(
        ServerFailure(
          message: 'Error en almacenamiento de imágenes: ${e.message}',
          code: e.statusCode?.toString() ?? 'STORAGE_ERROR',
        ),
      );
    } else if (e is AuthException) {
      return left(
        ServerFailure(
          message: 'Error de autenticación: ${e.message}',
          code: e.statusCode?.toString() ?? 'AUTH_ERROR',
        ),
      );
    }
    return left(Failure.from(e));
  }

  // ─── Reseñas y Compras ──────────────────────────────────────────

  @override
  Future<Either<Failure, bool>> checkCustomerPurchase(
    String productId,
    String profileId,
  ) async {
    try {
      final purchased = await _reviewsDataSource.checkCustomerPurchase(
        productId,
        profileId,
      );
      return right(purchased);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> addProductReview({
    required String productId,
    required String profileId,
    required String userName,
    required int rating,
    String? comment,
  }) async {
    try {
      await _reviewsDataSource.addProductReview(
        productId: productId,
        profileId: profileId,
        userName: userName,
        rating: rating,
        comment: comment,
      );
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  // ─── Catálogo y Productos ──────────────────────────────────────

  @override
  Future<Either<Failure, ({List<ProductEntity> products, int totalCount})>>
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
    try {
      final res = await _catalogDataSource.getProducts(
        searchQuery: searchQuery,
        categoryId: categoryId,
        brandId: brandId,
        isActive: isActive,
        searchByIngredient: searchByIngredient,
        forCustomer: forCustomer,
        limit: limit,
        offset: offset,
        sortByPriceAsc: sortByPriceAsc,
        stockFilter: stockFilter,
        sortOption: sortOption,
      );

      final cacheKey = CatalogLruCache.buildKey(
        searchQuery: searchQuery,
        categoryId: categoryId,
        brandId: brandId,
        isActive: isActive,
        searchByIngredient: searchByIngredient,
        forCustomer: forCustomer,
        limit: limit,
        offset: offset,
        sortOption: sortOption,
        stockFilter: stockFilter,
      );
      CatalogLruCache.instance.putPage(
        cacheKey,
        res.products,
        res.totalCount,
        metrics: res.metrics,
      );
      // Población proactiva de caché L1 individual para Zero-Shimmer al editar:
      for (final p in res.products) {
        CatalogLruCache.instance.putProduct(p.id, p);
      }

      return right((products: res.products, totalCount: res.totalCount));
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  ({List<ProductEntity> products, int totalCount})? getCachedProducts({
    String? searchQuery,
    String? categoryId,
    String? brandId,
    bool? isActive,
    bool searchByIngredient = false,
    bool forCustomer = false,
    int limit = 15,
    int offset = 0,
    CatalogStockFilter? stockFilter,
    CatalogSortOption? sortOption,
  }) {
    final key = CatalogLruCache.buildKey(
      searchQuery: searchQuery,
      categoryId: categoryId,
      brandId: brandId,
      isActive: isActive,
      searchByIngredient: searchByIngredient,
      forCustomer: forCustomer,
      limit: limit,
      offset: offset,
      sortOption: sortOption,
      stockFilter: stockFilter,
    );
    return CatalogLruCache.instance.getPage(key);
  }

  @override
  ({List<ProductEntity> products, int totalCount})? getAnyCachedProducts() {
    return CatalogLruCache.instance.getAnyPage();
  }

  @override
  CatalogMetricsSummary? getCachedMetrics({
    String? searchQuery,
    String? categoryId,
    String? brandId,
    bool? isActive,
    bool searchByIngredient = false,
    bool forCustomer = false,
    int limit = 15,
    int offset = 0,
    CatalogStockFilter? stockFilter,
    CatalogSortOption? sortOption,
  }) {
    final key = CatalogLruCache.buildKey(
      searchQuery: searchQuery,
      categoryId: categoryId,
      brandId: brandId,
      isActive: isActive,
      searchByIngredient: searchByIngredient,
      forCustomer: forCustomer,
      limit: limit,
      offset: offset,
      sortOption: sortOption,
      stockFilter: stockFilter,
    );
    return CatalogLruCache.instance.getMetrics(key);
  }

  @override
  CatalogMetricsSummary? getAnyCachedMetrics() {
    return CatalogLruCache.instance.getAnyMetrics();
  }

  @override
  void invalidateCatalogCache() {
    CatalogLruCache.instance.invalidateCatalog();
  }

  @override
  void patchStockInCache(
    Map<String, int> soldQuantities, {
    String? warehouseId,
  }) {
    CatalogLruCache.instance.decrementStock(
      soldQuantities,
      warehouseId: warehouseId,
    );
  }

  @override
  ProductEntity? getCachedProductById(String id) {
    return CatalogLruCache.instance.getProduct(id);
  }

  @override
  List<Map<String, dynamic>>? getCachedActiveVariants(String productId) {
    final entry = _activeVariantsCache[productId];
    if (entry != null) {
      if (DateTime.now().difference(entry.timestamp) <
          _variantsBatchesCacheTtl) {
        _activeVariantsCache.remove(productId);
        _activeVariantsCache[productId] = entry; // Refresh LRU order
        return entry.data;
      }
      _activeVariantsCache.remove(productId);
    }
    return null;
  }

  @override
  List<Map<String, dynamic>>? getCachedBatchesForVariant(
    String variantId,
    String warehouseId,
  ) {
    final key = '$variantId:$warehouseId';
    final entry = _batchesForVariantCache[key];
    if (entry != null) {
      if (DateTime.now().difference(entry.timestamp) <
          _variantsBatchesCacheTtl) {
        _batchesForVariantCache.remove(key);
        _batchesForVariantCache[key] = entry; // Refresh LRU order
        return entry.data;
      }
      _batchesForVariantCache.remove(key);
    }
    return null;
  }

  @override
  Future<Either<Failure, ProductEntity?>> getProductById(
    String id, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = getCachedProductById(id);
      if (cached != null) return right(cached);
    }
    try {
      final entity = await _catalogDataSource.getProductById(id);
      if (entity == null) {
        CatalogLruCache.instance.invalidateProduct(id);
        return right(null);
      }
      CatalogLruCache.instance.putProduct(id, entity);
      return right(entity);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, Map<String, int>>> getProductStock({
    List<String>? productIds,
  }) async {
    try {
      final map = await _stockDataSource.getProductStock(
        productIds: productIds,
      );
      return right(map);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> setProductActive({
    required String productId,
    required bool isActive,
  }) async {
    try {
      await _catalogDataSource.setProductActive(productId, isActive);
      CatalogLruCache.instance.patchProductsActive({productId}, isActive);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, int>> bulkSetProductsActive({
    required List<String> productIds,
    required bool isActive,
  }) async {
    try {
      final updatedCount = await _catalogDataSource.bulkSetProductsActive(
        productIds,
        isActive,
      );
      CatalogLruCache.instance.patchProductsActive(
        productIds.toSet(),
        isActive,
      );
      return right(updatedCount);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, ProductVariantEntity?>> getVariantById(
    String variantId,
  ) async {
    try {
      final variant = await _catalogDataSource.getVariantById(variantId);
      return right(variant);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, Map<String, int>>> getStockByVariant(
    String productId,
  ) async {
    try {
      final map = await _stockDataSource.getStockByVariant(productId);
      return right(map);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, List<VariantDraftEntity>>> getVariantsDrafts(
    String productId,
  ) async {
    try {
      final drafts = await _catalogDataSource.getVariantsDrafts(productId);
      return right(drafts);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>>
  getActiveProductsAndVariants() async {
    try {
      final res = await _catalogDataSource.getActiveProductsAndVariants();
      return right(res);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  // ─── Atributos ─────────────────────────────────────────────────

  @override
  Future<Either<Failure, AttributeEntity>> createAttribute(
    String name, {
    String? description,
  }) async {
    try {
      final attr = await _attributesDataSource.createAttribute(
        name,
        description: description,
      );
      return right(attr);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> updateAttribute(
    String id,
    String name, {
    String? description,
  }) async {
    try {
      await _attributesDataSource.updateAttribute(
        id,
        name,
        description: description,
      );
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> deleteAttribute(String id) async {
    try {
      final hasAssigned = await _attributesDataSource
          .hasAttributeValuesAssigned(id);
      if (hasAssigned) {
        return left(
          const ServerFailure(
            message:
                'No se puede eliminar: Esta propiedad o algunos de sus valores están asignados a variantes de productos existentes en el sistema.',
            code: '23503',
          ),
        );
      }
      await _attributesDataSource.deleteAttribute(id);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, AttributeValueEntity>> createAttributeValue(
    String attributeId,
    String value,
  ) async {
    try {
      final val = await _attributesDataSource.createAttributeValue(
        attributeId,
        value,
      );
      return right(val);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> updateAttributeValue(
    String valueId,
    String value,
  ) async {
    try {
      await _attributesDataSource.updateAttributeValue(valueId, value);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> deleteAttributeValue(String valueId) async {
    try {
      final usageCheck = await _supabase
          .from('variant_attribute_values')
          .select('variant_id')
          .eq('attribute_value_id', valueId)
          .limit(1);

      if ((usageCheck as List).isNotEmpty) {
        return left(
          const ServerFailure(
            message:
                'No se puede eliminar: Este valor está siendo utilizado en una o más variantes de productos existentes.',
            code: '23503',
          ),
        );
      }
      await _attributesDataSource.deleteAttributeValue(valueId);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, List<AttributeEntity>>> getAttributes() async {
    try {
      final list = await _attributesDataSource.getAttributes();
      return right(list);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchAttributes(
    String term,
  ) async {
    try {
      final res = await _attributesDataSource.searchAttributes(term);
      return right(res);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchAttributeValues(
    String attributeId,
    String term,
  ) async {
    try {
      final res = await _attributesDataSource.searchAttributeValues(
        attributeId,
        term,
      );
      return right(res);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getOrCreateAttribute(
    String name,
  ) async {
    try {
      final res = await _attributesDataSource.getOrCreateAttribute(name);
      return right(res);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getOrCreateAttributeValue(
    String attributeId,
    String value,
  ) async {
    try {
      final res = await _attributesDataSource.getOrCreateAttributeValue(
        attributeId,
        value,
      );
      return right(res);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  // ─── Entradas y Lotes ──────────────────────────────────────────

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchProductsForEntry(
    String term,
  ) async {
    try {
      final res = await _catalogDataSource.searchProductsForEntry(term);
      return right(res);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getBatchesForVariant(
    String variantId,
    String warehouseId,
  ) async {
    try {
      final list = await _stockDataSource.getBatchesForVariant(
        variantId,
        warehouseId,
      );
      _cacheBatchesForVariant('$variantId:$warehouseId', list);
      return right(list);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  // ─── Imágenes y Variantes ──────────────────────────────────────

  @override
  Future<Either<Failure, List<ProductImageEntity>>> getProductImages(
    String productId,
  ) async {
    try {
      final list = await _mediaDataSource.getProductImages(productId);
      return right(list);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, String?>> uploadImageToStorage(
    Uint8List bytes,
    String folder,
  ) async {
    try {
      final url = await _mediaDataSource.uploadImageToStorage(bytes, folder);
      return right(url);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> deleteProductImage(
    String id,
    String imageUrl,
  ) async {
    try {
      await _mediaDataSource.deleteProductImage(id, imageUrl);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> syncProductImages(
    List<Map<String, dynamic>> payload,
  ) async {
    try {
      await _mediaDataSource.syncProductImages(payload);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> deleteVariant(String variantId) async {
    try {
      await _catalogDataSource.deleteVariant(variantId);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> deactivateVariant(String variantId) async {
    try {
      await _catalogDataSource.deactivateVariant(variantId);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> clearVariantImages(String variantId) async {
    try {
      await _supabase
          .from('product_images')
          .update({'variant_id': null})
          .eq('variant_id', variantId);
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }
}

@LazySingleton(as: ProductsRepository)
class ProductsRepositoryImpl extends _ProductsRepositoryBase
    with _ProductsMutationsMixin {
  ProductsRepositoryImpl(super._supabase);
}
