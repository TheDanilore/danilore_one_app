part of 'customers_remote_datasource.dart';

mixin _CustomersRemoteDataSourceMutations on _CustomersRemoteDataSourceBase {
  @override
  Future<CustomerEntity> createCustomer({
    required String fullName,
    String? phone,
    String? documentNumber,
    String? documentType,
  }) async {
    final cleanName = fullName.trim();
    final cleanPhone =
        (phone != null && phone.trim().isNotEmpty) ? phone.trim() : null;
    final cleanDoc =
        (documentNumber != null && documentNumber.trim().isNotEmpty)
            ? documentNumber.trim()
            : null;
    final cleanDocType = documentType ?? 'DNI';

    try {
      final dynamic rpcResp = await _supabase
          .rpc(
            'save_customer_full_profile_rpc',
            params: {
              'p_full_name': cleanName,
              'p_phone': cleanPhone,
              'p_document_number': cleanDoc,
              'p_document_type': cleanDocType,
              'p_is_active': true,
              'p_wallet_delta': 0,
              'p_has_credit': true,
              'p_credit_limit': 0.0,
            },
          )
          .timeout(_CustomersRemoteDataSourceBase._timeout);

      if (rpcResp is Map<String, dynamic>) {
        final newId =
            (rpcResp['customer_id'] ?? rpcResp['profile_id']) as String?;
        if (newId != null && newId.isNotEmpty) {
          return await getCustomerDetail(newId);
        }
      }
    } on PostgrestException catch (e) {
      if (!_isMissingRpc(e)) rethrow;
      LoggerService.w(
        'save_customer_full_profile_rpc no disponible en createCustomer; usando fallback sobre customers.',
        tag: _CustomersRemoteDataSourceBase._tag,
      );
    }

    final custType = cleanDocType == 'RUC' ? 'COMPANY' : 'PERSON';
    const validDocTypes = {'DNI', 'RUC', 'CE', 'PASAPORTE'};
    final normDocType =
        validDocTypes.contains(cleanDocType) ? cleanDocType : 'OTRO';

    final res = await _supabase
        .from('customers')
        .insert({
          'customer_type': custType,
          'full_name': cleanName,
          'is_active': true,
          'document_type': normDocType,
          if (cleanPhone != null) 'phone': cleanPhone,
          if (cleanDoc != null) 'document_number': cleanDoc,
        })
        .select(_CustomersRemoteDataSourceBase._customerSelectColumns)
        .single()
        .timeout(_CustomersRemoteDataSourceBase._timeout);

    final customerId = res['id'] as String;

    try {
      await _supabase
          .from('customer_credits')
          .insert({
            'customer_record_id': customerId,
            'credit_limit': 0.0,
            'current_debt': 0.0,
            'is_active': true,
          })
          .timeout(_CustomersRemoteDataSourceBase._timeout);
    } catch (creditErr, st) {
      LoggerService.w(
        'No se pudo inicializar customer_credits en createCustomer fallback',
        tag: _CustomersRemoteDataSourceBase._tag,
        error: creditErr,
        stackTrace: st,
      );
    }

    return _mapCustomerRow(res, overrideDebt: 0.0, overrideCreditLimit: 0.0);
  }

  @override
  Future<CustomerEntity> updateCustomer({
    required String customerId,
    required String fullName,
    String? phone,
    String? documentNumber,
    String? documentType,
    bool? isActive,
  }) async {
    final data = <String, dynamic>{
      'full_name': fullName.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (phone != null) {
      data['phone'] = phone.trim().isEmpty ? null : phone.trim();
    }
    if (documentNumber != null) {
      data['document_number'] =
          documentNumber.trim().isEmpty ? null : documentNumber.trim();
    }
    if (documentType != null) {
      data['document_type'] = documentType;
      data['customer_type'] = documentType == 'RUC' ? 'COMPANY' : 'PERSON';
    }
    if (isActive != null) {
      data['is_active'] = isActive;
    }

    final res = await _supabase
        .from('customers')
        .update(data)
        .eq('id', customerId)
        .select(_CustomersRemoteDataSourceBase._customerSelectColumns)
        .single()
        .timeout(_CustomersRemoteDataSourceBase._timeout);

    return _mapCustomerRow(res);
  }

  @override
  Future<void> saveCustomerFullProfile({
    String? customerId,
    required String fullName,
    String? phone,
    String? documentNumber,
    String? documentType,
    required bool isActive,
    required int walletAdjustDelta,
    required double currentWalletBalance,
    required bool hasCredit,
    required bool creditExistsInDb,
    String? creditId,
    required bool creditIsActive,
    required double newCreditLimit,
  }) async {
    final cleanName = fullName.trim();
    final cleanPhone =
        (phone != null && phone.trim().isNotEmpty) ? phone.trim() : null;
    final cleanDoc =
        (documentNumber != null && documentNumber.trim().isNotEmpty)
            ? documentNumber.trim()
            : null;
    final cleanDocType = documentType ?? 'DNI';

    try {
      await _supabase
          .rpc(
            'save_customer_full_profile_rpc',
            params: {
              'p_customer_id': customerId,
              'p_full_name': cleanName,
              'p_phone': cleanPhone,
              'p_document_number': cleanDoc,
              'p_document_type': cleanDocType,
              'p_is_active': isActive,
              'p_wallet_delta': walletAdjustDelta,
              'p_has_credit': hasCredit,
              'p_credit_limit': newCreditLimit,
            },
          )
          .timeout(_CustomersRemoteDataSourceBase._timeout);
      return;
    } on PostgrestException catch (e) {
      if (!_isMissingRpc(e)) rethrow;
      LoggerService.w(
        'save_customer_full_profile_rpc no disponible; usando fallback sobre customers.',
        tag: _CustomersRemoteDataSourceBase._tag,
      );
    }

    String? adminProfileId;
    final authUserId = _supabase.auth.currentUser?.id;
    if (authUserId != null) {
      final adminResp = await _supabase
          .from('profiles')
          .select('id')
          .or('auth_user_id.eq.$authUserId,id.eq.$authUserId')
          .maybeSingle()
          .timeout(_CustomersRemoteDataSourceBase._timeout);
      if (adminResp != null) adminProfileId = adminResp['id'] as String?;
    }

    final custType = cleanDocType == 'RUC' ? 'COMPANY' : 'PERSON';
    const validDocTypes = {'DNI', 'RUC', 'CE', 'PASAPORTE'};
    final normDocType =
        validDocTypes.contains(cleanDocType) ? cleanDocType : 'OTRO';

    final customerData = <String, dynamic>{
      'customer_type': custType,
      'full_name': cleanName,
      'phone': cleanPhone,
      'document_type': normDocType,
      'document_number': cleanDoc,
      'is_active': isActive,
      'updated_by': adminProfileId,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    String finalCustomerId;
    if (customerId != null) {
      final nextWallet =
          (currentWalletBalance + walletAdjustDelta).clamp(0, 99999999).toInt();
      if (walletAdjustDelta != 0) {
        customerData['wallet_balance'] = nextWallet;
      }

      await _supabase
          .from('customers')
          .update(customerData)
          .eq('id', customerId)
          .timeout(_CustomersRemoteDataSourceBase._timeout);
      finalCustomerId = customerId;

      if (walletAdjustDelta != 0) {
        await _supabase
            .from('wallet_movements')
            .insert({
              'customer_id': finalCustomerId,
              'points': walletAdjustDelta,
              'movement_type': 'ADJUSTMENT',
              'description':
                  walletAdjustDelta > 0
                      ? 'Ajuste manual (+$walletAdjustDelta monedas)'
                      : 'Ajuste manual ($walletAdjustDelta monedas)',
            })
            .timeout(_CustomersRemoteDataSourceBase._timeout);
      }
    } else {
      final initialWallet = walletAdjustDelta > 0 ? walletAdjustDelta : 0;
      final inserted = await _supabase
          .from('customers')
          .insert({
            ...customerData,
            'wallet_balance': initialWallet,
            'created_by': adminProfileId,
          })
          .select('id')
          .single()
          .timeout(_CustomersRemoteDataSourceBase._timeout);
      finalCustomerId = inserted['id'] as String;

      if (initialWallet > 0) {
        await _supabase
            .from('wallet_movements')
            .insert({
              'customer_id': finalCustomerId,
              'points': initialWallet,
              'movement_type': 'ADJUSTMENT',
              'description': 'Ajuste manual (+$initialWallet monedas)',
            })
            .timeout(_CustomersRemoteDataSourceBase._timeout);
      }
    }

    if (hasCredit) {
      final existingCredit =
          creditExistsInDb ||
          (await _supabase
                  .from('customer_credits')
                  .select('id')
                  .eq('customer_record_id', finalCustomerId)
                  .maybeSingle()
                  .timeout(_CustomersRemoteDataSourceBase._timeout)) !=
              null;

      if (existingCredit) {
        final updateQuery = _supabase.from('customer_credits').update({
          'credit_limit': newCreditLimit,
          'is_active': true,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
        if (creditId != null) {
          await updateQuery
              .eq('id', creditId)
              .timeout(_CustomersRemoteDataSourceBase._timeout);
        } else {
          await updateQuery
              .eq('customer_record_id', finalCustomerId)
              .timeout(_CustomersRemoteDataSourceBase._timeout);
        }
      } else {
        await _supabase
            .from('customer_credits')
            .insert({
              'customer_record_id': finalCustomerId,
              'credit_limit': newCreditLimit,
              'current_debt': 0.0,
              'is_active': true,
              'created_by': adminProfileId,
            })
            .timeout(_CustomersRemoteDataSourceBase._timeout);
      }
    } else if (creditExistsInDb && creditId != null && creditIsActive) {
      await _supabase
          .from('customer_credits')
          .update({
            'is_active': false,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', creditId)
          .timeout(_CustomersRemoteDataSourceBase._timeout);
    }
  }

  @override
  Future<void> toggleCustomerStatus(String customerId, bool isActive) async {
    try {
      await _supabase
          .rpc(
            'toggle_customer_status_rpc',
            params: {'p_customer_id': customerId, 'p_is_active': isActive},
          )
          .timeout(_CustomersRemoteDataSourceBase._timeout);
      return;
    } on PostgrestException catch (e) {
      if (!_isMissingRpc(e)) rethrow;
      LoggerService.w(
        'toggle_customer_status_rpc no disponible; usando fallback sobre customers.',
        tag: _CustomersRemoteDataSourceBase._tag,
      );
    }

    await _supabase
        .from('customers')
        .update({
          'is_active': isActive,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', customerId)
        .timeout(_CustomersRemoteDataSourceBase._timeout);
  }
}
