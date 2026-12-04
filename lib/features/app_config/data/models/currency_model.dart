import 'package:danilore_one_app/features/app_config/domain/entities/currency_entity.dart';

class CurrencyModel extends CurrencyEntity {
  const CurrencyModel({
    required super.id,
    required super.code,
    required super.name,
    required super.symbol,
    required super.exchangeRate,
    super.isBase = false,
    super.isActive = true,
    super.updatedAt,
  });

  factory CurrencyModel.fromJson(Map<String, dynamic> json) {
    final code = (json['code'] as String? ?? 'PEN').toUpperCase();
    final rawId = json['id'] as String?;
    final rawRate = json['suggested_exchange_rate'] ?? json['exchange_rate'];

    return CurrencyModel(
      id: (rawId != null && rawId.isNotEmpty) ? rawId : code,
      code: code,
      name: json['name'] as String? ?? '',
      symbol: json['symbol'] as String? ?? 'S/',
      exchangeRate: (rawRate as num?)?.toDouble() ?? 1.0,
      isBase: json['is_base'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      updatedAt:
          json['updated_at'] != null
              ? DateTime.tryParse(json['updated_at'] as String)
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.isNotEmpty ? id : code,
      'code': code,
      'name': name,
      'symbol': symbol,
      'suggested_exchange_rate': exchangeRate,
      'is_base': isBase,
      'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  CurrencyEntity toEntity() => this;
}
