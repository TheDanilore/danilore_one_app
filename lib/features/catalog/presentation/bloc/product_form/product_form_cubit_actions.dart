part of 'product_form_cubit.dart';

mixin _ProductFormActionsMixin on _ProductFormCubitBase {
  // ── Detalles ─────────────────────────────────────────────────────────────────

  void addDetailRow() {
    _detailRows = [..._detailRows, DetailModel()];
    markAsDirty();
    _syncState();
  }

  void removeDetailRow(int index) {
    _detailRows = List.of(_detailRows)..removeAt(index);
    markAsDirty();
    _syncState();
  }

  void updateDetailRow(
    int index,
    DetailModel updated, {
    bool syncState = false,
  }) {
    final rows = List.of(_detailRows);
    rows[index] = updated;
    _detailRows = rows;
    markAsDirty();
    if (syncState) _syncState();
  }

  // ── Ingredientes ─────────────────────────────────────────────────────────────

  void addIngredientRow() {
    _ingredientRows = [..._ingredientRows, IngredientRowModel()];
    markAsDirty();
    _syncState();
  }

  void removeIngredientRow(int index) {
    _ingredientRows = List.of(_ingredientRows)..removeAt(index);
    markAsDirty();
    _syncState();
  }

  void updateIngredientRow(
    int index,
    IngredientRowModel updated, {
    bool syncState = false,
  }) {
    final rows = List.of(_ingredientRows);
    rows[index] = updated;
    _ingredientRows = rows;
    markAsDirty();
    if (syncState) _syncState();
  }

  // ── Imágenes ─────────────────────────────────────────────────────────────────

  Future<void> addDroppedFiles(List<XFile> archivos) async {
    final result = await ProductFormImageHelper.processAndAddImageFiles(
      archivos,
      _formImages,
    );
    _formImages = result.updatedImages;
    markAsDirty();
    emit(
      state.copyWith(
        formImages: List.of(_formImages),
        isDirty: _isDirty,
        snackMessage: result.feedbackMessage,
      ),
    );
  }

  Future<void> pickImages() async {
    final archivos = await ProductFormImageHelper.pickImages();
    if (archivos.isEmpty) return;

    final result = await ProductFormImageHelper.processAndAddImageFiles(
      archivos,
      _formImages,
    );
    _formImages = result.updatedImages;
    markAsDirty();
    emit(
      state.copyWith(
        formImages: List.of(_formImages),
        isDirty: _isDirty,
        snackMessage: result.feedbackMessage,
      ),
    );
  }

  void addImageUrl(String rawUrl) {
    final url = rawUrl.trim();
    if (url.isEmpty) return;

    if (_formImages.length >= ProductFormImageHelper.maxImages) {
      emit(
        state.copyWith(
          snackMessage:
              'Límite de imágenes alcanzado (${ProductFormImageHelper.maxImages} fotos máximo).',
        ),
      );
      return;
    }

    _formImages = [..._formImages, FormImageItem(externalUrl: url)];
    markAsDirty();
    _syncState();
  }

  void removeImage(int index) {
    if (index < 0 || index >= _formImages.length) return;
    _formImages = List.of(_formImages)..removeAt(index);
    markAsDirty();
    emit(
      state.copyWith(
        formImages: List.of(_formImages),
        isDirty: _isDirty,
        snackMessage: 'Imagen removida del borrador.',
      ),
    );
  }

  void reorderImages(int oldIndex, int newIndex) {
    final list = List.of(_formImages);
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    _formImages = list;
    markAsDirty();
    _syncState();
  }

  // ── Variantes ────────────────────────────────────────────────────────────────

  void addVariantDraft() {
    if (_variantDrafts.isEmpty) {
      _variantDrafts = [VariantDraftFormModel()];
      markAsDirty();
      _syncState();
      return;
    }

    final template = _variantDrafts.last;
    final base = _variantDrafts.first;

    String pick(String primary, String fallback) =>
        primary.trim().isNotEmpty ? primary : fallback;

    final sourceAttrs =
        template.selectedAttributes.isNotEmpty
            ? template.selectedAttributes
            : base.selectedAttributes;
    final inheritedAttributeKeys = <Map<String, dynamic>>[];
    final seenAttrIds = <Object>{};
    for (final attr in sourceAttrs) {
      final attrId = attr['attribute_id'];
      final attrName = attr['attribute_name']?.toString().trim() ?? '';
      if (attrId != null && attrName.isNotEmpty && seenAttrIds.add(attrId)) {
        inheritedAttributeKeys.add({
          'attribute_id': attrId,
          'attribute_name': attrName,
          'value_id': null,
          'value_name': '',
        });
      }
    }

    final nextDraft = VariantDraftFormModel(
      unitCost: pick(template.unitCost, base.unitCost),
      price: pick(template.price, base.price),
      wholesalePrice: pick(template.wholesalePrice, base.wholesalePrice),
      wholesaleMinQuantity: pick(
        template.wholesaleMinQuantity,
        base.wholesaleMinQuantity,
      ),
      reorderPoint: pick(template.reorderPoint, base.reorderPoint),
      selectedAttributes: inheritedAttributeKeys,
    );

    _variantDrafts = [..._variantDrafts, nextDraft];
    markAsDirty();
    _syncState();
  }

  void duplicateVariantDraft(int index) {
    final original = _variantDrafts[index];
    final copiedAttributes =
        original.selectedAttributes
            .map((a) => Map<String, dynamic>.from(a))
            .toList();
    final copy = original.copyWith(
      id: null,
      sku: original.sku.isNotEmpty ? '${original.sku}-COPY' : '',
      reorderPoint: original.reorderPoint,
      unitCost: original.unitCost,
      price: original.price,
      wholesalePrice: original.wholesalePrice,
      wholesaleMinQuantity: original.wholesaleMinQuantity,
      isActive: original.isActive,
      selectedAttributes: copiedAttributes,
      urlsExistentes: List.of(original.urlsExistentes),
      nuevasImagenes: List.of(original.nuevasImagenes),
    );
    final list = List.of(_variantDrafts)..insert(index + 1, copy);
    _variantDrafts = list;
    markAsDirty();
    _syncState();
  }

  Future<void> removeVariantDraft(int index) async {
    if (index < 0 || index >= _variantDrafts.length) return;
    final draft = _variantDrafts[index];

    if (draft.id != null && draft.id!.isNotEmpty) {
      try {
        final hasSales = await _unwrap(_hasVariantSalesUC(draft.id!));
        if (hasSales) {
          emit(
            state.copyWith(
              snackError:
                  'No se puede eliminar: Esta variante tiene ventas asociadas.',
            ),
          );
          return;
        }
      } catch (e) {
        emit(
          state.copyWith(snackError: ProductFormDtoMapper.parseNetworkError(e)),
        );
        return;
      }

      if (!_removedVariantIds.contains(draft.id!)) {
        _removedVariantIds.add(draft.id!);
      }
    }

    _variantDrafts = List.of(_variantDrafts)..removeAt(index);
    markAsDirty();
    emit(
      state.copyWith(
        variantDrafts: List.of(_variantDrafts),
        removedVariantIds: List.of(_removedVariantIds),
        isDirty: _isDirty,
        snackMessage: 'Variante removida del borrador.',
      ),
    );
  }

  Future<void> pickVariantImage(int index) async {
    final draft = _variantDrafts[index];
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);

    if (file != null) {
      final bytesOriginales = await file.readAsBytes();
      final bytesOptimizados = await ProductFormImageHelper.optimizeImageBytes(
        bytesOriginales,
      );

      final updated = draft.copyWith(
        urlsExistentes: [],
        nuevasImagenes: [bytesOptimizados],
      );
      final list = List.of(_variantDrafts);
      list[index] = updated;
      _variantDrafts = list;
      markAsDirty();
      _syncState();
    }
  }

  bool _areSelectedAttributesEqual(
    List<Map<String, dynamic>> a,
    List<Map<String, dynamic>> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final itemA = a[i];
      final itemB = b[i];
      if (itemA['attribute_id'] != itemB['attribute_id'] ||
          itemA['value_id'] != itemB['value_id'] ||
          itemA['attribute_name'] != itemB['attribute_name'] ||
          itemA['value_name'] != itemB['value_name']) {
        return false;
      }
    }
    return true;
  }

  void updateVariantDraft(
    int index,
    VariantDraftFormModel updated, {
    bool syncState = false,
  }) {
    if (index >= 0 && index < _variantDrafts.length) {
      final current = _variantDrafts[index];
      final isSame =
          current.sku == updated.sku &&
          current.barcode == updated.barcode &&
          current.price == updated.price &&
          current.wholesalePrice == updated.wholesalePrice &&
          current.wholesaleMinQuantity == updated.wholesaleMinQuantity &&
          current.reorderPoint == updated.reorderPoint &&
          current.unitCost == updated.unitCost &&
          current.isActive == updated.isActive &&
          current.externalImageUrl == updated.externalImageUrl &&
          listEquals(current.urlsExistentes, updated.urlsExistentes) &&
          current.nuevasImagenes.length == updated.nuevasImagenes.length &&
          _areSelectedAttributesEqual(
            current.selectedAttributes,
            updated.selectedAttributes,
          );

      if (isSame) return;

      _variantDrafts[index] = updated;
      markAsDirty();
      if (syncState) _syncState();
    }
  }

  // ── Guardado ─────────────────────────────────────────────────────────────────

  Future<void> saveProduct({
    required String nombre,
    required String desc,
    required List<IngredientRowModel> ingredients,
  }) async {
    final cleanNombre = nombre.trim();
    if (cleanNombre.isEmpty) {
      emit(
        state.copyWith(snackError: 'El nombre del producto es obligatorio.'),
      );
      return;
    }

    final variantError = ProductFormDtoMapper.validateVariants(
      _variantDrafts,
      _hasMultipleVariants,
    );
    if (variantError != null) {
      emit(state.copyWith(snackError: variantError));
      return;
    }

    final sourceIngredients =
        _ingredientRows.isNotEmpty ? _ingredientRows : ingredients;
    if (_ingredientsEnabled) {
      final ingError = ProductFormDtoMapper.validateIngredients(
        sourceIngredients,
      );
      if (ingError != null) {
        emit(state.copyWith(snackError: ingError));
        return;
      }
    }

    _isSaving = true;
    _syncState();

    try {
      final isUpdating = _productToEdit != null;
      final profileIdRes = await _getCurrentProfileIdUC.call();
      final profileId = profileIdRes.fold((l) => null, (r) => r);

      final updatedChangelog = List<Map<String, dynamic>>.from(_changelog);
      updatedChangelog.insert(0, {
        'action':
            isUpdating
                ? 'Ficha y datos actualizados'
                : 'Ficha creada e inventario registrado',
        'time': 'Hace unos momentos',
        'author': 'Usuario actual',
      });
      _changelog = updatedChangelog;

      final payload = ProductFormDtoMapper.buildSavePayload(
        productToEdit: _productToEdit,
        nombre: nombre,
        desc: desc,
        categoryId: _selectedCategoryId,
        brandId: _selectedBrandId,
        productType: _productType,
        stockControl: _stockControl,
        batchManagementEnabled: _batchManagementEnabled,
        isActive: _isActive,
        salesChannels: _salesChannels,
        slug: _slug,
        seoTitle: _seoTitle,
        seoDescription: _seoDescription,
        changelog: _changelog,
        detailRows: _detailRows,
        formImages: _formImages,
        variantDrafts: _variantDrafts,
        removedVariantIds: _removedVariantIds,
        ingredientsEnabled: _ingredientsEnabled,
        ingredientRows: sourceIngredients,
        profileId: profileId,
      );

      final result = await _saveProductUC.call(payload);

      result.fold(
        (failure) {
          emit(
            state.copyWith(
              snackError: ProductFormDtoMapper.parseNetworkError(
                failure.message,
              ),
            ),
          );
        },
        (_) {
          _removedVariantIds.clear();
          _isDirty = false;
          emit(
            state.copyWith(saveSuccess: true, isDirty: false, isSaving: false),
          );
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error saving product',
        tag: 'PRODUCT_FORM_CUBIT',
        error: e,
        stackTrace: st,
      );
      emit(
        state.copyWith(snackError: ProductFormDtoMapper.parseNetworkError(e)),
      );
    } finally {
      _isSaving = false;
      if (!state.saveSuccess) _syncState();
    }
  }
}
