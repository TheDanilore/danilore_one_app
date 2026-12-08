part of 'products_repository_impl.dart';

mixin _ProductsMutationsMixin on _ProductsRepositoryBase {
  @override
  Future<Either<Failure, String>> saveProductMaster(
    ProductEntity product,
    String? profileId,
  ) async {
    try {
      final isUpdating = product.id.isNotEmpty;
      final dataToSave = {
        'name': product.name,
        'is_active': product.isActive,
        'description': product.description,
        'category_id': product.categoryId,
        'brand_id': product.brandId,
        'details': product.details,
        'product_type': product.productType,
        'stock_control': product.stockControl,
        'uses_batches': product.usesBatches,
        if (isUpdating && profileId != null) 'updated_by': profileId,
        if (!isUpdating && profileId != null) 'created_by': profileId,
      };

      if (isUpdating) {
        await _supabase
            .from('products')
            .update(dataToSave)
            .eq('id', product.id);
        CatalogLruCache.instance.invalidateProduct(product.id);
        CatalogLruCache.instance.invalidateCatalog();
        return right(product.id);
      } else {
        final res =
            await _supabase
                .from('products')
                .insert(dataToSave)
                .select('id')
                .single();
        CatalogLruCache.instance.invalidateCatalog();
        return right(res['id'] as String);
      }
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, String>> saveVariant({
    required String productId,
    required Map<String, dynamic> variantData,
    String? variantId,
    String? profileId,
  }) async {
    try {
      final payload = {
        ...variantData,
        'product_id': productId,
        if (variantId != null && profileId != null) 'updated_by': profileId,
        if (variantId == null && profileId != null) 'created_by': profileId,
      };
      if (variantId != null) {
        await _supabase
            .from('product_variants')
            .update(payload)
            .eq('id', variantId);
        return right(variantId);
      } else {
        final res =
            await _supabase
                .from('product_variants')
                .insert(payload)
                .select('id')
                .single();
        return right(res['id'] as String);
      }
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> saveVariantAttributes(
    String variantId,
    List<String> attributeValueIds,
  ) async {
    try {
      await _supabase.rpc(
        'save_variant_attributes_rpc',
        params: {
          'p_variant_id': variantId,
          'p_attribute_value_ids': attributeValueIds,
        },
      );
      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, String?>> getFirstVariantId(String productId) async {
    try {
      final vResp =
          await _supabase
              .from('product_variants')
              .select('id')
              .eq('product_id', productId)
              .limit(1)
              .maybeSingle();
      return right(vResp?['id'] as String?);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, bool>> toggleWishlist(
    String productId,
    String profileId,
    bool currentState,
  ) async {
    try {
      if (currentState) {
        await _supabase
            .from('wishlist')
            .delete()
            .eq('profile_id', profileId)
            .eq('product_id', productId);
        return right(false);
      } else {
        final existing =
            await _supabase
                .from('wishlist')
                .select('id')
                .eq('profile_id', profileId)
                .eq('product_id', productId)
                .maybeSingle();
        if (existing != null) {
          await _supabase
              .from('wishlist')
              .delete()
              .eq('profile_id', profileId)
              .eq('product_id', productId);
          return right(false);
        }
        await _supabase.from('wishlist').insert({
          'profile_id': profileId,
          'product_id': productId,
        });
        return right(true);
      }
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> fetchAdminFinancialData(
    String productId,
  ) async {
    try {
      final response = await _supabase
          .from('order_items')
          .select(
            'quantity, unit_cost, applied_price, variant_id, orders!inner(status)',
          )
          .eq('product_id', productId)
          .eq('orders.status', 'COMPLETED')
          .limit(500);
      return right(List<Map<String, dynamic>>.from(response as List));
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<
    Either<
      Failure,
      ({
        List<Map<String, dynamic>> stocks,
        List<Map<String, dynamic>> batches,
        List<ProductImageEntity> images,
        List<ProductVariantEntity> variants,
        List<Map<String, dynamic>> reviews,
        List<Map<String, dynamic>> ingredients,
      })
    >
  >
  fetchProductExtraData(String productId) async {
    try {
      final queries = <Future<dynamic>>[
        _supabase
            .from('warehouse_stock_batches')
            .select(
              'id, available_quantity, variant_id, warehouse_id, batch_number, expiry_date, warehouses(name)',
            )
            .eq('product_id', productId)
            .order('expiry_date', ascending: true, nullsFirst: false),
        _supabase
            .from('product_images')
            .select(
              'id, product_id, variant_id, image_url, display_order, is_main',
            )
            .eq('product_id', productId)
            .order('display_order', ascending: true),
        _supabase
            .from('product_variants')
            .select(
              'id, product_id, sku, variant_attribute_values(attribute_values(id, value, attributes(name))), product_images(id, image_url, variant_id), sale_price, wholesale_price, wholesale_min_quantity, reorder_point, is_active, unit_cost',
            )
            .eq('product_id', productId)
            .eq('is_active', true)
            .order('created_at', ascending: true),
        _supabase
            .from('product_reviews')
            .select('rating, comment, user_name, created_at')
            .eq('product_id', productId)
            .order('created_at', ascending: false)
            .limit(50),
        _supabase
            .from('product_active_ingredients')
            .select(
              'concentration, unit, active_ingredients(id, name, description)',
            )
            .eq('product_id', productId),
      ];

      final results = await Future.wait(queries);

      final rawStocks = results[0] as List<dynamic>;
      final aggregatedStocks = <String, Map<String, dynamic>>{};
      final validBatches = <Map<String, dynamic>>[];

      for (final row in rawStocks) {
        final stock = (row['available_quantity'] as num?)?.toInt() ?? 0;
        validBatches.add(Map<String, dynamic>.from(row as Map));
        final wId = row['warehouse_id']?.toString() ?? 'unknown';
        final vId = row['variant_id']?.toString() ?? 'none';
        final key = '${wId}_$vId';
        if (aggregatedStocks.containsKey(key)) {
          aggregatedStocks[key]!['available_quantity'] =
              (aggregatedStocks[key]!['available_quantity'] as int) + stock;
        } else {
          aggregatedStocks[key] = {
            'warehouse_id': row['warehouse_id'],
            'variant_id': row['variant_id'],
            'warehouses': row['warehouses'],
            'available_quantity': stock,
          };
        }
      }

      return right((
        stocks: aggregatedStocks.values.toList(),
        batches: validBatches,
        images:
            (results[1] as List)
                .map(
                  (e) =>
                      ProductImageModel.fromJson(
                        Map<String, dynamic>.from(e),
                      ).toEntity(),
                )
                .toList(),
        variants:
            (results[2] as List)
                .map(
                  (e) =>
                      ProductVariantModel.fromJson(
                        Map<String, dynamic>.from(e),
                      ).toEntity(),
                )
                .toList(),
        reviews: List<Map<String, dynamic>>.from(results[3] as List),
        ingredients: List<Map<String, dynamic>>.from(results[4] as List),
      ));
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, Map<String, int>>> loadStockByVariant(
    String productId, {
    String? warehouseId,
  }) async {
    try {
      if (warehouseId != null && warehouseId.isNotEmpty) {
        final varRes = await _supabase
            .from('product_variants')
            .select('id')
            .eq('product_id', productId);
        final vIds =
            List<Map<String, dynamic>>.from(
              varRes,
            ).map((r) => r['id'] as String).toList();
        return await fetchVariantStockByVariantIds(
          vIds,
          warehouseId: warehouseId,
        );
      }
      final response = await _supabase
          .from('product_stock_summary')
          .select('variant_id, total_stock')
          .eq('product_id', productId);
      final map = <String, int>{};
      for (final row in List<Map<String, dynamic>>.from(response)) {
        final vid = row['variant_id'] as String?;
        final stock = (row['total_stock'] as num?)?.toInt() ?? 0;
        if (vid != null) map[vid] = stock;
      }
      return right(map);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> loadActiveVariants(
    String productId,
  ) async {
    try {
      final response = await _supabase
          .from('product_variants')
          .select(
            'id, product_id, sku, sale_price, wholesale_price, wholesale_min_quantity, is_active, unit_cost, product_images(id, product_id, variant_id, image_url, is_main, display_order), variant_attribute_values(attribute_values(id, value, attributes(id, name)))',
          )
          .eq('product_id', productId)
          .eq('is_active', true)
          .order('sku');
      final list = List<Map<String, dynamic>>.from(response);
      _cacheActiveVariants(productId, list);
      return right(list);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, Map<String, List<ProductVariantEntity>>>>
  fetchVariantsByProductIds(List<String> productIds) async {
    try {
      if (productIds.isEmpty) return right({});
      final response = await _supabase
          .from('product_variants')
          .select(
            '*, product_images(id, image_url, is_main, display_order), variant_attribute_values(attribute_values(id, value, attributes(id, name)))',
          )
          .inFilter('product_id', productIds)
          .eq('is_active', true)
          .order('sku');
      final raw = List<Map<String, dynamic>>.from(response);
      final map = <String, List<ProductVariantEntity>>{};
      for (final row in raw) {
        final pid = row['product_id'] as String;
        map
            .putIfAbsent(pid, () => [])
            .add(ProductVariantModel.fromJson(row).toEntity());
      }
      return right(map);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, Map<String, int>>> fetchVariantStockByVariantIds(
    List<String> variantIds, {
    String? warehouseId,
  }) async {
    try {
      if (variantIds.isEmpty) return right({});
      if (warehouseId != null && warehouseId.isNotEmpty) {
        final response = await _supabase
            .from('warehouse_stock_batches')
            .select('variant_id, available_quantity')
            .inFilter('variant_id', variantIds)
            .eq('warehouse_id', warehouseId);

        final map = <String, int>{};
        for (final row in List<Map<String, dynamic>>.from(response)) {
          final vid = row['variant_id'] as String?;
          final stock = (row['available_quantity'] as num?)?.toInt() ?? 0;
          if (vid != null) {
            map[vid] = (map[vid] ?? 0) + stock;
          }
        }
        return right(map);
      } else {
        final response = await _supabase
            .from('product_stock_summary')
            .select('variant_id, total_stock')
            .inFilter('variant_id', variantIds);

        final map = <String, int>{};
        for (final row in List<Map<String, dynamic>>.from(response)) {
          final vid = row['variant_id'] as String?;
          final stock = (row['total_stock'] as num?)?.toInt() ?? 0;
          if (vid != null) map[vid] = stock;
        }
        return right(map);
      }
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, bool>> checkWishlistState(
    String productId,
    String profileId,
  ) async {
    try {
      final res =
          await _supabase
              .from('wishlist')
              .select('id')
              .eq('profile_id', profileId)
              .eq('product_id', productId)
              .maybeSingle();
      return right(res != null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> clearCache() async {
    _clearLocalCaches();
    CatalogLruCache.instance.clear();
    return right(null);
  }

  @override
  Future<Either<Failure, void>> saveProductComplete(
    SaveProductPayload payload,
  ) async {
    final List<String> uploadedPaths = [];
    try {
      final imageUploadFutures =
          payload.images.asMap().entries.map((entry) async {
            final i = entry.key;
            final item = entry.value;
            final isMain = (i == 0);

            if (item.existingId != null) {
              return {
                'id': item.existingId,
                'image_url': item.existingUrl,
                'display_order': i,
                'is_main': isMain,
              };
            } else if (item.externalImageUrl != null &&
                item.externalImageUrl!.trim().isNotEmpty) {
              return {
                'image_url': item.externalImageUrl!.trim(),
                'display_order': i,
                'is_main': isMain,
              };
            } else if (item.newBytes != null) {
              final fileName =
                  '${DateTime.now().millisecondsSinceEpoch}_p$i.jpg';
              final path = 'productos/$fileName';
              await _supabase.storage
                  .from('products')
                  .uploadBinary(
                    path,
                    item.newBytes!,
                    fileOptions: const FileOptions(
                      contentType: 'image/jpeg',
                      upsert: false,
                    ),
                  );
              uploadedPaths.add(path);
              final publicUrl = _supabase.storage
                  .from('products')
                  .getPublicUrl(path);
              return {
                'image_url': publicUrl,
                'display_order': i,
                'is_main': isMain,
              };
            }
            return null;
          }).toList();

      final variantFutures =
          payload.variants.asMap().entries.map((entry) async {
            final i = entry.key;
            final draft = entry.value;
            String? newImageUrl;
            if (draft.newImageBytes != null) {
              final fileName =
                  '${DateTime.now().millisecondsSinceEpoch}_v$i.jpg';
              final path = 'variantes/$fileName';
              await _supabase.storage
                  .from('products')
                  .uploadBinary(
                    path,
                    draft.newImageBytes!,
                    fileOptions: const FileOptions(
                      contentType: 'image/jpeg',
                      upsert: false,
                    ),
                  );
              uploadedPaths.add(path);
              newImageUrl = _supabase.storage
                  .from('products')
                  .getPublicUrl(path);
            }

            final effectiveImageUrl = newImageUrl ?? draft.externalImageUrl;

            return {
              'id': draft.id,
              'sku': draft.sku,
              'barcode': draft.barcode,
              'unit_cost': draft.unitCost,
              'sale_price': draft.salePrice,
              'wholesale_price': draft.wholesalePrice,
              'wholesale_min_quantity': draft.wholesaleMinQuantity,
              'reorder_point': draft.reorderPoint,
              'is_active': draft.isActive,
              'attribute_value_ids': draft.attributeValueIds,
              'clear_images': draft.clearImages,
              if (effectiveImageUrl != null) 'image_url': effectiveImageUrl,
            };
          }).toList();

      final productImagesJson =
          (await Future.wait(
            imageUploadFutures,
          )).whereType<Map<String, dynamic>>().toList();
      final variantsJson = await Future.wait(variantFutures);

      final ingredientsJson =
          payload.ingredientsEnabled
              ? payload.ingredients
                  .map(
                    (ing) => {
                      'ingredient_id': ing.ingredientId,
                      'concentration': ing.concentration,
                      'unit': ing.unit,
                    },
                  )
                  .toList()
              : [];

      var effectiveProfileId = payload.profileId;
      if (effectiveProfileId == null || effectiveProfileId.trim().isEmpty) {
        final authUserId = _supabase.auth.currentUser?.id;
        if (authUserId != null) {
          try {
            final pRes =
                await _supabase
                    .from('profiles')
                    .select('id')
                    .eq('auth_user_id', authUserId)
                    .maybeSingle();
            effectiveProfileId = pRes?['id'] as String?;
          } catch (e) {
            LoggerService.w(
              'No se pudo resolver profile_id en saveProductComplete: $e',
              tag: 'PRODUCTS_REPO',
            );
          }
        }
      }

      final jsonPayload = {
        'is_updating': payload.isUpdating,
        'profile_id': effectiveProfileId,
        'product': {
          'id': payload.product.id,
          'name': payload.product.name,
          'description': payload.product.description,
          'category_id': payload.product.categoryId,
          'brand_id': payload.product.brandId,
          'is_active': payload.product.isActive,
          'details': payload.product.details,
          'product_type': payload.product.productType,
          'stock_control': payload.product.stockControl,
          'uses_batches': payload.product.usesBatches,
        },
        'removed_variant_ids': payload.removedVariantIds,
        'images': productImagesJson,
        'variants': variantsJson,
        'ingredients_enabled': payload.ingredientsEnabled,
        'ingredients': ingredientsJson,
      };

      await _catalogDataSource.saveProductComplete(jsonPayload);
      if (payload.product.id.isNotEmpty) {
        CatalogLruCache.instance.invalidateProduct(payload.product.id);
      }
      if (!payload.isUpdating) {
        CatalogLruCache.instance.invalidateCatalog();
      }
      return right(null);
    } catch (e, st) {
      if (uploadedPaths.isNotEmpty) {
        try {
          await _supabase.storage.from('products').remove(uploadedPaths);
        } catch (err) {
          LoggerService.e('Rollback failed for images: $err');
        }
      }
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, ImportCatalogContext>>
  getImportCatalogContext() async {
    final cached = _importCatalogContextCache;
    final cachedTime = _importCatalogContextCacheTime;
    if (cached != null &&
        cachedTime != null &&
        DateTime.now().difference(cachedTime) <
            _ProductsRepositoryBase._importCatalogContextTtl) {
      return right(cached);
    }

    try {
      final ctx = await _bulkImportDataSource.getImportCatalogContext();
      _importCatalogContextCache = ctx;
      _importCatalogContextCacheTime = DateTime.now();
      return right(ctx);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, List<ExistingVariant>>> findExistingVariants({
    required List<String> productNames,
    required List<String> skus,
    required String? warehouseId,
  }) async {
    try {
      final list = await _bulkImportDataSource.findExistingVariants(
        productNames: productNames,
        skus: skus,
        warehouseId: warehouseId,
      );
      return right(list);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, ImportBatchResult>> importCatalogBatch({
    required List<Map<String, dynamic>> products,
    required String? warehouseId,
    required String stockMode,
    required bool updatePrices,
    required String batchId,
  }) async {
    try {
      final res = await _bulkImportDataSource.importCatalogBatch(
        products: products,
        warehouseId: warehouseId,
        stockMode: stockMode,
        updatePrices: updatePrices,
        batchId: batchId,
      );
      _importCatalogContextCache = null;
      _importCatalogContextCacheTime = null;
      CatalogLruCache.instance.clear();
      return right(res);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, bool>> hasVariantSales(String variantId) async {
    try {
      final rows = await _supabase
          .from('order_items')
          .select('id')
          .eq('variant_id', variantId)
          .limit(1);
      return right((rows as List).isNotEmpty);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String id) async {
    try {
      final imageUrls = await _catalogDataSource.deleteProductSafely(id);
      CatalogLruCache.instance.removeProductFromPages(id);

      if (imageUrls.isNotEmpty) {
        try {
          await _mediaDataSource.deleteImagesFromUrls(imageUrls);
        } catch (e, st) {
          LoggerService.e(
            'Error al borrar imágenes del bucket',
            tag: 'PRODUCTS_REPO',
            error: e,
            stackTrace: st,
          );
        }
      }

      return right(null);
    } catch (e, st) {
      return _handleError(e, st);
    }
  }
}
