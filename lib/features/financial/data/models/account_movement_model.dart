import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';

class AccountMovementModel {
  final String id;
  final String? accountId;
  final String movementType;
  final double amount;
  final String description;
  final String? referenceType;
  final String? referenceId;
  final DateTime createdAt;
  final String? shiftId;

  // Multimoneda
  final String currencyCode;
  final double exchangeRate;
  final double amountBase;

  final Map<String, dynamic>? financialAccount;
  final Map<String, dynamic>? profile;

  AccountMovementModel({
    required this.id,
    this.accountId,
    required this.movementType,
    required this.amount,
    required this.description,
    this.referenceType,
    this.referenceId,
    required this.createdAt,
    this.shiftId,
    this.currencyCode = 'PEN',
    this.exchangeRate = 1.0,
    this.amountBase = 0.0,
    this.financialAccount,
    this.profile,
  });

  String? get accountName => financialAccount?['name'] as String?;
  String? get accountType => financialAccount?['type'] as String?;
  String? get userFullName => profile?['full_name'] as String?;
  String get createdByName =>
      profile?['full_name'] as String? ?? 'Sistema / Desconocido';

  factory AccountMovementModel.fromJson(Map<String, dynamic> map) {
    final accMap =
        map['financial_accounts'] is Map
            ? Map<String, dynamic>.from(map['financial_accounts'] as Map)
            : null;
    final profMap =
        map['profiles'] is Map
            ? Map<String, dynamic>.from(map['profiles'] as Map)
            : null;

    final rawCurrency =
        (map['currency_code'] as String?) ??
        (accMap?['currency_code'] as String?) ??
        'PEN';

    return AccountMovementModel(
      id: map['id'] as String? ?? '',
      accountId: (map['account_id'] as String?) ?? (accMap?['id'] as String?),
      movementType: map['movement_type'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      description: map['description'] as String? ?? '',
      referenceType: map['reference_type'] as String?,
      referenceId: map['reference_id'] as String?,
      createdAt:
          map['created_at'] != null
              ? DateTime.parse(map['created_at'] as String)
              : DateTime.now(),
      shiftId: map['shift_id'] as String?,
      currencyCode: rawCurrency.toUpperCase(),
      exchangeRate: (map['exchange_rate'] as num?)?.toDouble() ?? 1.0,
      amountBase:
          (map['amount_base'] as num?)?.toDouble() ??
          (map['amount'] as num?)?.toDouble() ??
          0.0,
      financialAccount: accMap,
      profile: profMap,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'account_id': accountId,
      'movement_type': movementType,
      'amount': amount,
      'description': description,
      'reference_type': referenceType,
      'reference_id': referenceId,
      'created_at': createdAt.toIso8601String(),
      'shift_id': shiftId,
      'currency_code': currencyCode,
      'exchange_rate': exchangeRate,
      'amount_base': amountBase,
      'financial_accounts': financialAccount,
      'profiles': profile,
    };
  }

  AccountMovementEntity toEntity() {
    return AccountMovementEntity(
      id: id,
      accountId: accountId,
      movementType: movementType,
      amount: amount,
      description: description,
      referenceType: referenceType,
      referenceId: referenceId,
      createdAt: createdAt,
      shiftId: shiftId,
      currencyCode: currencyCode,
      exchangeRate: exchangeRate,
      amountBase: amountBase,
      accountName: accountName,
      accountType: accountType,
      createdByName: createdByName,
    );
  }
}
