part of 'purchase_orders_repository_impl.dart';

mixin _PurchaseOrdersMutationsMixin on _PurchaseOrdersRepositoryBase {
  Future<String?> _resolveProfileId() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return null;
    final profile = await _supabase
        .from('profiles')
        .select('id')
        .eq('auth_user_id', currentUser.id)
        .maybeSingle()
        .timeout(_PurchaseOrdersRepositoryBase._timeout);
    return profile?['id'] as String?;
  }

  @override
  Future<Either<Failure, void>> updateOrderStatus(
    String poId,
    String status,
  ) async {
    try {
      if (status == 'CANCELLED') {
        final profileId = await _resolveProfileId();

        final res = await _supabase
            .rpc(
              'cancel_purchase_order_rpc',
              params: {'p_purchase_order_id': poId, 'p_profile_id': profileId},
            )
            .timeout(_PurchaseOrdersRepositoryBase._timeout);

        if (res is Map && res['success'] == false) {
          return Left(
            ServerFailure(
              message:
                  res['error']?.toString() ??
                  'Error al anular la orden de compra.',
            ),
          );
        }
        _invalidateOrdersCache();
        _itemsCache.remove(poId);
        _invalidateCatalogsCache();
        return const Right(null);
      }

      await _supabase
          .from('purchase_orders')
          .update({
            'status': status,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', poId)
          .timeout(_PurchaseOrdersRepositoryBase._timeout);
      _invalidateOrdersCache();
      _itemsCache.remove(poId);
      _invalidateCatalogsCache();
      return const Right(null);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'updateOrderStatus PostgrestException: ${e.message}',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'updateOrderStatus error: $e',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> createPurchaseOrder({
    required String supplierId,
    required String supplierName,
    required String warehouseId,
    required List<dynamic> items,
    required double totalAmount,
    required String paymentMode,
    required String paymentStatus,
    required String? accountId,
    required String? activeShiftId,
    required DateTime? dueDate,
    required DateTime? documentDate,
    required String documentType,
    required String? documentNumber,
    required String? notes,
    String currencyCode = 'PEN',
    double exchangeRate = 1.0,
    String? idempotencyKey,
  }) async {
    try {
      final itemsJson = _serializeItemsForRpc(items);
      final baseParams = <String, dynamic>{
        'p_supplier_id': supplierId,
        'p_supplier_name': supplierName,
        'p_warehouse_id': warehouseId,
        'p_total_amount': totalAmount,
        'p_payment_method': paymentMode,
        'p_payment_status': paymentStatus,
        'p_account_id': accountId,
        'p_active_shift_id': activeShiftId,
        'p_due_date': dueDate?.toIso8601String().split('T').first,
        'p_document_date': documentDate?.toIso8601String().split('T').first,
        'p_document_type': documentType,
        'p_document_number': documentNumber,
        'p_notes': notes,
        'p_profile_id': null,
        'p_items': itemsJson,
        'p_currency_code': currencyCode,
        'p_exchange_rate': exchangeRate,
      };

      dynamic rpcRes;
      try {
        rpcRes = await _supabase
            .rpc(
              'create_purchase_order_rpc',
              params: {
                ...baseParams,
                if (idempotencyKey != null) 'p_idempotency_key': idempotencyKey,
              },
            )
            .timeout(_PurchaseOrdersRepositoryBase._timeout);
      } on PostgrestException catch (e, st) {
        if (!_PurchaseOrdersRepositoryBase._isMissingRpc(e) ||
            idempotencyKey == null) {
          rethrow;
        }
        LoggerService.w(
          'create_purchase_order_rpc legada (17 args) detectada; reintentando sin p_idempotency_key.',
          tag: _PurchaseOrdersRepositoryBase._tag,
          error: e,
          stackTrace: st,
        );
        rpcRes = await _supabase
            .rpc('create_purchase_order_rpc', params: baseParams)
            .timeout(_PurchaseOrdersRepositoryBase._timeout);
      }

      if (rpcRes != null && rpcRes is Map) {
        final isSuccess = rpcRes['success'] as bool? ?? false;
        if (isSuccess) {
          _invalidateOrdersCache();
          _invalidateCatalogsCache();
          return const Right(null);
        } else if (rpcRes['error'] != null) {
          return Left(ServerFailure(message: rpcRes['error'].toString()));
        }
      }
      return const Left(
        ServerFailure(
          message:
              'El servidor rechazó la creación de la orden (respuesta no confirmada).',
        ),
      );
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'createPurchaseOrder PostgrestException: ${e.message}',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'createPurchaseOrder unexpected error: $e',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> updatePurchaseOrder({
    required String orderId,
    required String supplierId,
    required String supplierName,
    required String warehouseId,
    required List<dynamic> items,
    required double totalAmount,
    required String paymentMode,
    required String paymentStatus,
    required DateTime? dueDate,
    required DateTime? documentDate,
    required String documentType,
    required String? documentNumber,
    required String? notes,
  }) async {
    try {
      final rpcRes = await _supabase
          .rpc(
            'update_purchase_order_rpc',
            params: {
              'p_order_id': orderId,
              'p_supplier_id': supplierId,
              'p_warehouse_id': warehouseId,
              'p_items': _serializeItemsForRpc(items),
              'p_due_date': dueDate?.toIso8601String(),
              'p_payment_mode': paymentMode,
              'p_payment_status': paymentStatus,
              'p_document_type': documentType,
              'p_document_number': documentNumber,
              'p_document_date': documentDate?.toIso8601String(),
              'p_notes': notes,
            },
          )
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      if (rpcRes is Map) {
        if (rpcRes['success'] == true) {
          _invalidateOrdersCache();
          _itemsCache.remove(orderId);
          _invalidateCatalogsCache();
          return const Right(null);
        }
        return Left(
          ServerFailure(
            message:
                rpcRes['error']?.toString() ??
                'Error al actualizar la orden de compra.',
          ),
        );
      }

      return const Left(
        ServerFailure(
          message: 'Respuesta inesperada al actualizar la orden de compra.',
        ),
      );
    } on PostgrestException catch (e, st) {
      if (_PurchaseOrdersRepositoryBase._isMissingRpc(e)) {
        LoggerService.w(
          'update_purchase_order_rpc no instalada; usando fallback legacy.',
          tag: _PurchaseOrdersRepositoryBase._tag,
          error: e,
          stackTrace: st,
        );
        return _updatePurchaseOrderLegacy(
          orderId: orderId,
          supplierId: supplierId,
          supplierName: supplierName,
          warehouseId: warehouseId,
          items: items,
          totalAmount: totalAmount,
          paymentMode: paymentMode,
          paymentStatus: paymentStatus,
          dueDate: dueDate,
          documentDate: documentDate,
          documentType: documentType,
          documentNumber: documentNumber,
          notes: notes,
        );
      }
      LoggerService.e(
        'updatePurchaseOrder PostgrestException: ${e.message}',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'updatePurchaseOrder unexpected error: $e',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  Future<Either<Failure, void>> _updatePurchaseOrderLegacy({
    required String orderId,
    required String supplierId,
    required String supplierName,
    required String warehouseId,
    required List<dynamic> items,
    required double totalAmount,
    required String paymentMode,
    required String paymentStatus,
    required DateTime? dueDate,
    required DateTime? documentDate,
    required String documentType,
    required String? documentNumber,
    required String? notes,
  }) async {
    try {
      final currentPo = await _supabase
          .from('purchase_orders')
          .select(
            'id, status, amount_paid, payment_method, supplier_id, total_amount',
          )
          .eq('id', orderId)
          .maybeSingle()
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      if (currentPo == null) {
        return const Left(
          ServerFailure(message: 'La orden de compra no existe.'),
        );
      }

      final status = currentPo['status']?.toString().toUpperCase();
      final amountPaid = (currentPo['amount_paid'] as num?)?.toDouble() ?? 0.0;
      if (status != 'PENDING' || amountPaid > 0) {
        return const Left(
          ServerFailure(
            message:
                'Solo se pueden editar órdenes en estado PENDIENTE y sin pagos registrados.',
          ),
        );
      }

      final itemsCheck = await _supabase
          .from('purchase_order_items')
          .select('quantity_received')
          .eq('purchase_order_id', orderId)
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      final hasReceived = (itemsCheck as List).any((it) {
        final qr = (it['quantity_received'] as num?)?.toDouble() ?? 0.0;
        return qr > 0;
      });
      if (hasReceived) {
        return const Left(
          ServerFailure(
            message:
                'No se puede editar una orden que ya tiene mercadería recibida.',
          ),
        );
      }

      await _supabase
          .from('purchase_orders')
          .update({
            'supplier_id': supplierId,
            'supplier_name': supplierName,
            'warehouse_id': warehouseId,
            'total_amount': totalAmount,
            'payment_method': paymentMode,
            'payment_status': paymentStatus,
            'due_date': dueDate?.toIso8601String().split('T').first,
            'document_date': documentDate?.toIso8601String().split('T').first,
            'document_type': documentType,
            'document_number': documentNumber,
            'notes': notes,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', orderId)
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      await _supabase
          .from('purchase_order_items')
          .delete()
          .eq('purchase_order_id', orderId)
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      final itemsToInsert =
          items.map((item) {
            final rawVariantId = item.variantId?.toString().trim();
            final safeVariantId =
                (rawVariantId != null && rawVariantId.isNotEmpty)
                    ? rawVariantId
                    : null;
            final subtotal =
                (item.quantity as num).toDouble() *
                (item.unitCost as num).toDouble();
            final expDate = item.expiryDate;
            final expDateStr =
                (expDate is DateTime)
                    ? expDate.toIso8601String().split('T').first
                    : null;

            return {
              'purchase_order_id': orderId,
              'product_id': item.productId,
              'variant_id': safeVariantId,
              'quantity_ordered': item.quantity,
              'quantity_received': 0.0,
              'unit_cost': item.unitCost,
              'net_cost': item.unitCost,
              'subtotal': subtotal,
              'batch_number': item.batchNumber ?? 'DEFAULT',
              'expiry_date': expDateStr,
            };
          }).toList();

      await _supabase
          .from('purchase_order_items')
          .insert(itemsToInsert)
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      _invalidateOrdersCache();
      _itemsCache.remove(orderId);
      _invalidateCatalogsCache();
      return const Right(null);
    } catch (e, st) {
      LoggerService.e(
        '_updatePurchaseOrderLegacy error: $e',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> receiveOrderItems({
    required String poId,
    required List<Map<String, dynamic>> receivedItems,
    required String warehouseId,
  }) async {
    try {
      final itemsPayload =
          receivedItems.map((pItem) {
            return {
              'receiveQty': (pItem['receiveQty'] as num).toDouble(),
              'fullyReceived': pItem['fullyReceived'] as bool? ?? false,
              'product_id': pItem['product_id'],
              'variant_id': pItem['variant_id'],
              'uses_batches': pItem['uses_batches'] as bool? ?? false,
              'batch_number': pItem['batch_number'],
              'expiry_date': pItem['expiry_date'],
            };
          }).toList();

      final response = await _supabase
          .rpc(
            'rpc_receive_purchase_order_items',
            params: {
              'p_order_id': poId,
              'p_warehouse_id': warehouseId,
              'p_items': itemsPayload,
            },
          )
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      if (response is Map && response['success'] == false) {
        return Left(
          ServerFailure(
            message:
                response['error']?.toString() ??
                'Error al procesar inventario.',
          ),
        );
      }

      _invalidateOrdersCache();
      _itemsCache.remove(poId);
      _invalidateCatalogsCache();
      return const Right(null);
    } catch (e, st) {
      LoggerService.e(
        'receiveOrderItems error: $e',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  static String _generateUuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  @override
  Future<Either<Failure, void>> registerOrderPayment({
    required String orderId,
    required String supplierId,
    required double amount,
    required String accountId,
    required String? shiftId,
  }) async {
    try {
      final profileId = await _resolveProfileId();
      final shortOrderCode =
          (orderId.length >= 8 ? orderId.substring(0, 8) : orderId)
              .toUpperCase();
      final response = await _supabase
          .rpc(
            'register_supplier_credit_payment_rpc',
            params: {
              'p_supplier_id': supplierId,
              'p_credit_id': null,
              'p_amount': amount,
              'p_account_id': accountId,
              'p_order_id': orderId,
              'p_notes': 'Pago de Orden de Compra #$shortOrderCode',
              'p_shift_id': shiftId,
              'p_profile_id': profileId,
              'p_idempotency_key': _generateUuidV4(),
            },
          )
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      final result = response as Map<String, dynamic>?;
      final didSucceed = result?['success'] == true;
      if (!didSucceed) {
        final errMsg =
            result?['error'] as String? ??
            result?['detail'] as String? ??
            'Error desconocido en el servidor.';
        return Left(ServerFailure(message: errMsg));
      }
      _invalidateOrdersCache();
      _invalidateCatalogsCache();
      return const Right(null);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'registerOrderPayment PostgrestException: ${e.message}',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'registerOrderPayment unexpected error: $e',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateOrderPaymentMethod({
    required String orderId,
    required String supplierId,
    required String newMethod,
    required String oldMethod,
    required double orderAmount,
  }) async {
    try {
      final profileId = await _resolveProfileId();
      final response = await _supabase
          .rpc(
            'update_po_payment_method_rpc',
            params: {
              'p_order_id': orderId,
              'p_supplier_id': supplierId,
              'p_new_method': newMethod,
              'p_old_method': oldMethod,
              'p_order_amount': orderAmount,
              'p_profile_id': profileId,
            },
          )
          .timeout(_PurchaseOrdersRepositoryBase._timeout);

      final result = response as Map<String, dynamic>?;
      final didSucceed = result?['success'] == true;
      if (!didSucceed) {
        final errMsg =
            result?['error'] as String? ??
            result?['detail'] as String? ??
            'Error desconocido en el servidor.';
        return Left(ServerFailure(message: errMsg));
      }
      _invalidateOrdersCache();
      _invalidateCatalogsCache();
      return const Right(null);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'updateOrderPaymentMethod PostgrestException: ${e.message}',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'updateOrderPaymentMethod unexpected error: $e',
        tag: _PurchaseOrdersRepositoryBase._tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }
}
