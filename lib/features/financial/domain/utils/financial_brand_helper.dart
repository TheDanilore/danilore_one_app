import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';

/// Define la marca o proveedor financiero reconocido en el sistema (Perú / Latam).
enum FinancialBrandType {
  yape,
  plin,
  tunki,
  agora,
  bcp,
  bbva,
  interbank,
  scotiabank,
  bancoNacion,
  banbif,
  pichincha,
  cajaArequipa,
  cajaHuancayo,
  cajaCusco,
  cajaPiura,
  cajaMunicipal,
  caja,
  posNiubiz,
  posIzipay,
  digitalGeneral,
  bancoGeneral,
  otro,
}

class FinancialBrandPreset {
  final String key;
  final String label;
  final String defaultName;
  final String type; // 'CAJA', 'BANCO', 'DIGITAL', 'OTRO'
  final FinancialBrandType brandType;
  final Color primaryColor;
  final IconData icon;

  const FinancialBrandPreset({
    required this.key,
    required this.label,
    required this.defaultName,
    required this.type,
    required this.brandType,
    required this.primaryColor,
    required this.icon,
  });
}

class FinancialBrandInfo {
  final FinancialBrandType brand;
  final String label;
  final Color primaryColor;
  final Color bgColor;
  final Color textColor;
  final IconData icon;
  final String shortCode;

  const FinancialBrandInfo({
    required this.brand,
    required this.label,
    required this.primaryColor,
    required this.bgColor,
    required this.textColor,
    required this.icon,
    required this.shortCode,
  });
}

class _BrandBadgeSpec {
  final String assetPath;
  final BoxFit fit;
  final double paddingRatio;
  final Color? backgroundColor;
  final bool showBorder;
  final String? fallbackText;
  final double fallbackFontScale;

  const _BrandBadgeSpec({
    required this.assetPath,
    this.fit = BoxFit.contain,
    this.paddingRatio = 0.08,
    this.backgroundColor = Colors.white,
    this.showBorder = true,
    this.fallbackText,
    this.fallbackFontScale = 0.34,
  });
}

class FinancialBrandHelper {
  FinancialBrandHelper._();

  /// Catálogo de presets preconfigurados con logos, nombres y tipos por defecto.
  static const List<FinancialBrandPreset> presets = [
    FinancialBrandPreset(
      key: 'yape',
      label: 'Yape',
      defaultName: 'Yape',
      type: 'DIGITAL',
      brandType: FinancialBrandType.yape,
      primaryColor: Color(0xFF742284),
      icon: Icons.qr_code_2_rounded,
    ),
    FinancialBrandPreset(
      key: 'plin',
      label: 'Plin',
      defaultName: 'Plin',
      type: 'DIGITAL',
      brandType: FinancialBrandType.plin,
      primaryColor: Color(0xFF00B4D8),
      icon: Icons.send_to_mobile_rounded,
    ),
    FinancialBrandPreset(
      key: 'tunki',
      label: 'Tunki / Agora',
      defaultName: 'Tunki',
      type: 'DIGITAL',
      brandType: FinancialBrandType.tunki,
      primaryColor: Color(0xFFE91E63),
      icon: Icons.smartphone_rounded,
    ),
    FinancialBrandPreset(
      key: 'bcp',
      label: 'BCP',
      defaultName: 'BCP Soles',
      type: 'BANCO',
      brandType: FinancialBrandType.bcp,
      primaryColor: Color(0xFF002A8F),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'bbva',
      label: 'BBVA',
      defaultName: 'BBVA Continental',
      type: 'BANCO',
      brandType: FinancialBrandType.bbva,
      primaryColor: Color(0xFF004481),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'interbank',
      label: 'Interbank',
      defaultName: 'Interbank',
      type: 'BANCO',
      brandType: FinancialBrandType.interbank,
      primaryColor: Color(0xFF009B3A),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'scotiabank',
      label: 'Scotiabank',
      defaultName: 'Scotiabank',
      type: 'BANCO',
      brandType: FinancialBrandType.scotiabank,
      primaryColor: Color(0xFFEC111A),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'banco_nacion',
      label: 'Banco Nación',
      defaultName: 'Banco de la Nación',
      type: 'BANCO',
      brandType: FinancialBrandType.bancoNacion,
      primaryColor: Color(0xFF8A1538),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'banbif',
      label: 'BanBif / Pichincha',
      defaultName: 'BanBif Soles',
      type: 'BANCO',
      brandType: FinancialBrandType.banbif,
      primaryColor: Color(0xFF0072BC),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'caja_arequipa',
      label: 'Caja Arequipa',
      defaultName: 'Caja Arequipa',
      type: 'BANCO',
      brandType: FinancialBrandType.cajaArequipa,
      primaryColor: Color(0xFFC41230),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'caja_huancayo',
      label: 'Caja Huancayo',
      defaultName: 'Caja Huancayo',
      type: 'BANCO',
      brandType: FinancialBrandType.cajaHuancayo,
      primaryColor: Color(0xFFD32F2F),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'caja_cusco',
      label: 'Caja Cusco / Piura',
      defaultName: 'Caja Cusco',
      type: 'BANCO',
      brandType: FinancialBrandType.cajaCusco,
      primaryColor: Color(0xFF1976D2),
      icon: Icons.account_balance_rounded,
    ),
    FinancialBrandPreset(
      key: 'caja_principal',
      label: 'Caja Principal',
      defaultName: 'Caja Principal',
      type: 'CAJA',
      brandType: FinancialBrandType.caja,
      primaryColor: AppColors.teal,
      icon: Icons.point_of_sale_rounded,
    ),
    FinancialBrandPreset(
      key: 'pos_niubiz',
      label: 'Niubiz / Izipay',
      defaultName: 'POS Niubiz',
      type: 'DIGITAL',
      brandType: FinancialBrandType.posNiubiz,
      primaryColor: Color(0xFF475569),
      icon: Icons.credit_card_rounded,
    ),
  ];

  static const Map<FinancialBrandType, FinancialBrandInfo> _brandCatalog = {
    FinancialBrandType.yape: FinancialBrandInfo(
      brand: FinancialBrandType.yape,
      label: 'Yape',
      primaryColor: Color(0xFF742284),
      bgColor: Color(0xFFF6E8FA),
      textColor: Color(0xFF742284),
      icon: Icons.qr_code_2_rounded,
      shortCode: 'YAPE',
    ),
    FinancialBrandType.plin: FinancialBrandInfo(
      brand: FinancialBrandType.plin,
      label: 'Plin',
      primaryColor: Color(0xFF00B4D8),
      bgColor: Color(0xFFE0F7FA),
      textColor: Color(0xFF007791),
      icon: Icons.send_to_mobile_rounded,
      shortCode: 'PLIN',
    ),
    FinancialBrandType.tunki: FinancialBrandInfo(
      brand: FinancialBrandType.tunki,
      label: 'Tunki / Agora',
      primaryColor: Color(0xFFE91E63),
      bgColor: Color(0xFFFCE4EC),
      textColor: Color(0xFFC2185B),
      icon: Icons.smartphone_rounded,
      shortCode: 'TUNKI',
    ),
    FinancialBrandType.bcp: FinancialBrandInfo(
      brand: FinancialBrandType.bcp,
      label: 'BCP',
      primaryColor: Color(0xFF002A8F),
      bgColor: Color(0xFFE8EEF9),
      textColor: Color(0xFF002A8F),
      icon: Icons.account_balance_rounded,
      shortCode: 'BCP',
    ),
    FinancialBrandType.bbva: FinancialBrandInfo(
      brand: FinancialBrandType.bbva,
      label: 'BBVA',
      primaryColor: Color(0xFF004481),
      bgColor: Color(0xFFE6EEF5),
      textColor: Color(0xFF004481),
      icon: Icons.account_balance_rounded,
      shortCode: 'BBVA',
    ),
    FinancialBrandType.interbank: FinancialBrandInfo(
      brand: FinancialBrandType.interbank,
      label: 'Interbank',
      primaryColor: Color(0xFF009B3A),
      bgColor: Color(0xFFE6F7ED),
      textColor: Color(0xFF007A2E),
      icon: Icons.account_balance_rounded,
      shortCode: 'IBK',
    ),
    FinancialBrandType.scotiabank: FinancialBrandInfo(
      brand: FinancialBrandType.scotiabank,
      label: 'Scotiabank',
      primaryColor: Color(0xFFEC111A),
      bgColor: Color(0xFFFDE8E9),
      textColor: Color(0xFFC70D15),
      icon: Icons.account_balance_rounded,
      shortCode: 'SCOTIA',
    ),
    FinancialBrandType.bancoNacion: FinancialBrandInfo(
      brand: FinancialBrandType.bancoNacion,
      label: 'Banco Nación',
      primaryColor: Color(0xFF8A1538),
      bgColor: Color(0xFFF7E6EB),
      textColor: Color(0xFF8A1538),
      icon: Icons.account_balance_rounded,
      shortCode: 'BN',
    ),
    FinancialBrandType.banbif: FinancialBrandInfo(
      brand: FinancialBrandType.banbif,
      label: 'BanBif / Pichincha',
      primaryColor: Color(0xFF0072BC),
      bgColor: Color(0xFFE1F5FE),
      textColor: Color(0xFF01579B),
      icon: Icons.account_balance_rounded,
      shortCode: 'BANBIF',
    ),
    FinancialBrandType.cajaArequipa: FinancialBrandInfo(
      brand: FinancialBrandType.cajaArequipa,
      label: 'Caja Arequipa',
      primaryColor: Color(0xFFC41230),
      bgColor: Color(0xFFFCE8EB),
      textColor: Color(0xFFC41230),
      icon: Icons.account_balance_rounded,
      shortCode: 'CAQ',
    ),
    FinancialBrandType.cajaHuancayo: FinancialBrandInfo(
      brand: FinancialBrandType.cajaHuancayo,
      label: 'Caja Huancayo',
      primaryColor: Color(0xFFD32F2F),
      bgColor: Color(0xFFFFEBEE),
      textColor: Color(0xFFC62828),
      icon: Icons.account_balance_rounded,
      shortCode: 'CMAC',
    ),
    FinancialBrandType.cajaMunicipal: FinancialBrandInfo(
      brand: FinancialBrandType.cajaMunicipal,
      label: 'Caja Municipal',
      primaryColor: Color(0xFF1976D2),
      bgColor: Color(0xFFE3F2FD),
      textColor: Color(0xFF0D47A1),
      icon: Icons.account_balance_rounded,
      shortCode: 'CAJA',
    ),
    FinancialBrandType.caja: FinancialBrandInfo(
      brand: FinancialBrandType.caja,
      label: 'Caja Física',
      primaryColor: AppColors.teal,
      bgColor: Color(0xFFE6FFFA),
      textColor: AppColors.tealDark,
      icon: Icons.point_of_sale_rounded,
      shortCode: 'CAJA',
    ),
    FinancialBrandType.posNiubiz: FinancialBrandInfo(
      brand: FinancialBrandType.posNiubiz,
      label: 'POS / Tarjeta',
      primaryColor: Color(0xFF475569),
      bgColor: Color(0xFFF1F5F9),
      textColor: Color(0xFF334155),
      icon: Icons.credit_card_rounded,
      shortCode: 'POS',
    ),
    FinancialBrandType.digitalGeneral: FinancialBrandInfo(
      brand: FinancialBrandType.digitalGeneral,
      label: 'Billetera Digital',
      primaryColor: Color(0xFF8E24AA),
      bgColor: Color(0xFFF3E5F5),
      textColor: Color(0xFF6A1B9A),
      icon: Icons.smartphone_rounded,
      shortCode: 'DIGITAL',
    ),
    FinancialBrandType.bancoGeneral: FinancialBrandInfo(
      brand: FinancialBrandType.bancoGeneral,
      label: 'Cuenta Bancaria',
      primaryColor: Color(0xFF0288D1),
      bgColor: Color(0xFFE1F5FE),
      textColor: Color(0xFF01579B),
      icon: Icons.account_balance_rounded,
      shortCode: 'BANCO',
    ),
    FinancialBrandType.otro: FinancialBrandInfo(
      brand: FinancialBrandType.otro,
      label: 'Otra Cuenta',
      primaryColor: AppColors.textSecondary,
      bgColor: Color(0xFFF1F5F9),
      textColor: AppColors.textPrimary,
      icon: Icons.account_balance_wallet_rounded,
      shortCode: 'OTRO',
    ),
  };

  static const Map<FinancialBrandType, _BrandBadgeSpec> _badgeSpecs = {
    FinancialBrandType.yape: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/yape.png',
      fit: BoxFit.cover,
      paddingRatio: 0,
      showBorder: false,
      fallbackText: 'Y',
      fallbackFontScale: 0.58,
    ),
    FinancialBrandType.plin: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/plin.png',
      fit: BoxFit.cover,
      paddingRatio: 0,
      showBorder: false,
      fallbackText: 'P',
      fallbackFontScale: 0.58,
    ),
    FinancialBrandType.tunki: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/tunki.png',
      fit: BoxFit.contain,
      paddingRatio: 0.08,
    ),
    FinancialBrandType.bcp: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/bcp.png',
      fit: BoxFit.contain,
      paddingRatio: 0.10,
      fallbackText: 'BCP',
      fallbackFontScale: 0.34,
    ),
    FinancialBrandType.bbva: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/bbva.png',
      fit: BoxFit.contain,
      paddingRatio: 0.12,
      fallbackText: 'BBVA',
      fallbackFontScale: 0.27,
    ),
    FinancialBrandType.interbank: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/interbank.png',
      fit: BoxFit.cover,
      paddingRatio: 0,
      backgroundColor: Color(0xFF009B3A),
      showBorder: false,
      fallbackText: 'IBK',
      fallbackFontScale: 0.32,
    ),
    FinancialBrandType.scotiabank: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/scotiabank.png',
      fit: BoxFit.contain,
      paddingRatio: 0.10,
      fallbackText: 'S',
      fallbackFontScale: 0.58,
    ),
    FinancialBrandType.bancoNacion: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/banco_nacion.png',
      fit: BoxFit.contain,
      paddingRatio: 0.08,
      fallbackText: 'BN',
      fallbackFontScale: 0.38,
    ),
    FinancialBrandType.banbif: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/banbif.png',
      fit: BoxFit.contain,
      paddingRatio: 0.10,
      fallbackText: 'BanBif',
      fallbackFontScale: 0.26,
    ),
    FinancialBrandType.cajaHuancayo: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/caja_huancayo.png',
    ),
    FinancialBrandType.cajaArequipa: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/caja_arequipa.png',
    ),
    FinancialBrandType.cajaPiura: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/caja_piura.png',
    ),
    FinancialBrandType.cajaCusco: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/caja_cusco.png',
    ),
    FinancialBrandType.caja: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/caja_principal.png',
      fit: BoxFit.cover,
      paddingRatio: 0,
      showBorder: false,
    ),
    FinancialBrandType.posNiubiz: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/pos_niubiz.png',
      fit: BoxFit.cover,
      paddingRatio: 0,
      showBorder: false,
    ),
    FinancialBrandType.posIzipay: _BrandBadgeSpec(
      assetPath: 'assets/icons/banks/pos_izipay.png',
      fit: BoxFit.cover,
      paddingRatio: 0,
      showBorder: false,
    ),
  };

  /// Identifica la marca financiera a partir del nombre, tipo o preset explícito.
  static FinancialBrandInfo getBrand({
    required String name,
    String? type,
    String? brandKey,
  }) {
    if (brandKey != null && brandKey.isNotEmpty && brandKey != 'auto') {
      final found = presets.where((p) => p.key == brandKey).firstOrNull;
      if (found != null) {
        return _fromBrandType(found.brandType);
      }
    }

    final n = name.trim().toUpperCase();
    final t = FinancialCurrencyUtils.normalizeAccountType(type ?? '');

    if (n.contains('YAPE')) return _fromBrandType(FinancialBrandType.yape);
    if (n.contains('PLIN')) return _fromBrandType(FinancialBrandType.plin);
    if (n.contains('TUNKI') || n.contains('AGORA') || n.contains('BIM')) {
      return _fromBrandType(FinancialBrandType.tunki);
    }
    if (n.contains('BCP') ||
        n.contains('CRÉDITO DEL PERÚ') ||
        n.contains('CREDITO DEL PERU')) {
      return _fromBrandType(FinancialBrandType.bcp);
    }
    if (n.contains('BBVA') || n.contains('CONTINENTAL')) {
      return _fromBrandType(FinancialBrandType.bbva);
    }
    if (n.contains('INTERBANK') || n.contains('IBK')) {
      return _fromBrandType(FinancialBrandType.interbank);
    }
    if (n.contains('SCOTIA') || n.contains('SCOTIABANK')) {
      return _fromBrandType(FinancialBrandType.scotiabank);
    }
    if (n.contains('BANCO DE LA NACION') ||
        n.contains('BANCO DE LA NACIÓN') ||
        n.contains('BN') ||
        n.contains('NACION') ||
        n.contains('NACIÓN')) {
      return _fromBrandType(FinancialBrandType.bancoNacion);
    }
    if (n.contains('BANBIF') || n.contains('BIF')) {
      return _fromBrandType(FinancialBrandType.banbif);
    }
    if (n.contains('PICHINCHA') || n.contains('FINANCIERO')) {
      return _fromBrandType(FinancialBrandType.pichincha);
    }
    if (n.contains('AREQUIPA')) {
      return _fromBrandType(FinancialBrandType.cajaArequipa);
    }
    if (n.contains('HUANCAYO')) {
      return _fromBrandType(FinancialBrandType.cajaHuancayo);
    }
    if (n.contains('CUSCO')) {
      return _fromBrandType(FinancialBrandType.cajaCusco);
    }
    if (n.contains('PIURA')) {
      return _fromBrandType(FinancialBrandType.cajaPiura);
    }
    if (n.contains('TRUJILLO') || n.contains('SULLANA') || n.contains('ICA')) {
      return _fromBrandType(FinancialBrandType.cajaMunicipal);
    }
    if (n.contains('NIUBIZ') ||
        n.contains('IZIPAY') ||
        n.contains('CULQI') ||
        n.contains('POS') ||
        n.contains('TARJETA') ||
        n.contains('STRIPE') ||
        n.contains('PAYPAL')) {
      return _fromBrandType(FinancialBrandType.posNiubiz);
    }
    if (t == 'CAJA' || n.contains('CAJA') || n.contains('EFECTIVO')) {
      return _fromBrandType(FinancialBrandType.caja);
    }
    if (t == 'DIGITAL' || n.contains('BILLETERA')) {
      return _fromBrandType(FinancialBrandType.digitalGeneral);
    }
    if (t == 'BANCO' || n.contains('BANCO') || n.contains('CUENTA')) {
      return _fromBrandType(FinancialBrandType.bancoGeneral);
    }

    return _fromBrandType(FinancialBrandType.otro);
  }

  static FinancialBrandInfo _fromBrandType(FinancialBrandType type) {
    final normalized = switch (type) {
      FinancialBrandType.agora => FinancialBrandType.tunki,
      FinancialBrandType.pichincha => FinancialBrandType.banbif,
      FinancialBrandType.cajaCusco ||
      FinancialBrandType.cajaPiura => FinancialBrandType.cajaMunicipal,
      FinancialBrandType.posIzipay => FinancialBrandType.posNiubiz,
      _ => type,
    };
    return _brandCatalog[normalized] ?? _brandCatalog[FinancialBrandType.otro]!;
  }

  /// Retorna el símbolo de moneda formateado a partir del código.
  static String formatCurrencySymbol(String? currencyCode) {
    final c = (currencyCode ?? 'PEN').trim().toUpperCase();
    if (c == 'USD' || c == 'DOL' || c == 'DOLARES' || c == 'DÓLARES') {
      return r'$';
    }
    return FinancialCurrencyUtils.formatSymbol(c);
  }

  /// Renderiza un avatar / logo oficial o vectorial estilizado para la marca financiera.
  static Widget buildBrandBadge({
    required String name,
    String? type,
    String? brandKey,
    double size = 32,
    bool showBorder = true,
  }) {
    final info = getBrand(name: name, type: type, brandKey: brandKey);
    final spec = _badgeSpecs[info.brand];

    if (spec == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: info.bgColor,
          borderRadius: BorderRadius.circular(size * 0.28),
          border:
              showBorder
                  ? Border.all(color: info.primaryColor.withValues(alpha: 0.25))
                  : null,
        ),
        alignment: Alignment.center,
        child: Icon(info.icon, size: size * 0.52, color: info.primaryColor),
      );
    }

    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: info.primaryColor,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child:
          spec.fallbackText != null
              ? Text(
                spec.fallbackText!,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: size * spec.fallbackFontScale,
                  letterSpacing: -0.3,
                ),
              )
              : Icon(info.icon, size: size * 0.52, color: Colors.white),
    );

    // Escala de decodificación 2x para evitar texturas RGBA gigantes en memoria RAM.
    final cachePx = (size * 2).round().clamp(32, 160);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: spec.backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(size * 0.24),
        border:
            spec.showBorder
                ? Border.all(color: const Color(0xFFE2E8F0), width: 0.8)
                : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Padding(
          padding: EdgeInsets.all(size * spec.paddingRatio),
          child: Image.asset(
            spec.assetPath,
            width: size,
            height: size,
            cacheWidth: cachePx,
            cacheHeight: cachePx,
            fit: spec.fit,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stackTrace) => fallback,
          ),
        ),
      ),
    );
  }
}
