// ─── PAYMENT & WAREHOUSE & ACCOUNT CARD ──────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/inventory/data/models/warehouse_model.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_brand_helper.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/pos/domain/utils/pos_calculator_utils.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';

class PaymentWarehouseAccountCard extends StatelessWidget {
  final String paymentMethod;
  final List<WarehouseModel> warehouseList;
  final String? selectedWarehouseId;
  final List<Map<String, dynamic>> accountsList;
  final String? selectedAccountId;
  final CashShiftEntity? activeShift;
  final bool isCredito;
  final ValueChanged<String?> onWarehouseChanged;
  final ValueChanged<String?> onAccountChanged;
  final ValueChanged<bool> onCreditoToggle;
  final bool? showBalances;

  const PaymentWarehouseAccountCard({
    super.key,
    required this.paymentMethod,
    required this.warehouseList,
    required this.selectedWarehouseId,
    required this.accountsList,
    required this.selectedAccountId,
    required this.activeShift,
    required this.isCredito,
    required this.onWarehouseChanged,
    required this.onAccountChanged,
    required this.onCreditoToggle,
    this.showBalances,
  });

  bool _resolveShowBalances(BuildContext context) {
    if (showBalances != null) return showBalances!;
    try {
      final AuthUserEntity? user = context.select(
        (AuthCubit c) => c.state.currentUser,
      );
      if (user == null) return true;
      return user.hasAnyPermission([
        AppPermissions.reportsFinancial,
        AppPermissions.financialAccountsManage,
      ]);
    } catch (_) {
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedAcc =
        selectedAccountId != null
            ? accountsList.firstWhere(
              (a) => a['id'] == selectedAccountId,
              orElse: () => <String, dynamic>{},
            )
            : <String, dynamic>{};
    final selectedType = selectedAcc['type'] as String? ?? '';
    final isCajaSelected = !isCredito && selectedType == 'CAJA';

    // Cuentas digitales y bancarias son globales (visibles para todas las tiendas).
    // Las cajas físicas (CAJA) se filtran para la tienda activa.
    final availableAccounts =
        accountsList.where((acc) {
          final type = acc['type'] as String? ?? 'OTRO';
          final whId = acc['warehouse_id'] as String?;
          if (type != 'CAJA') return true;
          if (selectedWarehouseId == null) return true;
          return whId == null || whId == selectedWarehouseId;
        }).toList();

    final sortedAccounts = List<Map<String, dynamic>>.from(availableAccounts)
      ..sort((a, b) {
        const order = ['CAJA', 'DIGITAL', 'BANCO', 'OTRO'];
        final ai = order.indexOf(a['type'] as String? ?? 'OTRO');
        final bi = order.indexOf(b['type'] as String? ?? 'OTRO');
        return ai.compareTo(bi);
      });

    final surfaceColor = AppColors.surf(context);
    final tileBg = AppColors.inputFill(context);
    final borderColor = AppColors.brd(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    final dark = AppColors.isDark(context);
    final effectiveShowBalances = _resolveShowBalances(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Título de Sección ─────────────────────────────────────
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 15,
                color: mutedColor,
              ),
              const SizedBox(width: 6),
              Text(
                'MÉTODO DE PAGO',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: mutedColor,
                ),
              ),
              const Spacer(),
              if (isCredito || selectedAcc.isNotEmpty)
                Text(
                  isCredito
                      ? 'Crédito'
                      : (selectedType == 'CAJA'
                          ? 'Efectivo'
                          : (selectedAcc['name'] as String? ?? '')),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isCredito ? Colors.deepOrange : AppColors.teal,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // ── Grilla 2x2 estructurada (Zero Horizontal Scroll / Sin textos cortados) ──
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 8) / 2;

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...sortedAccounts.map((acc) {
                    final accName = acc['name'] as String? ?? '';
                    final type = acc['type'] as String? ?? 'OTRO';
                    final isCaja = type == 'CAJA';
                    final brand = FinancialBrandHelper.getBrand(
                      name: accName,
                      type: type,
                    );
                    final chipColor = brand.primaryColor;
                    final currencyCode =
                        acc['currency_code'] as String? ?? 'PEN';
                    final isSelected =
                        !isCredito && acc['id'] == selectedAccountId;
                    final rawBalance =
                        (acc['balance'] as num?)?.toDouble() ?? 0.0;
                    final formattedBalance =
                        FinancialCurrencyUtils.formatAmount(
                          rawBalance,
                          currencyCode: currencyCode,
                        );
                    final isCashRegister =
                        PosCalculatorUtils.accountRequiresShift(acc);

                    final titleText =
                        accName.isNotEmpty
                            ? accName
                            : (isCaja ? 'Efectivo' : 'Cuenta');
                    final subtitleText =
                        effectiveShowBalances
                            ? formattedBalance
                            : FinancialCurrencyUtils.accountTypeLabel(type);
                    final tooltipMsg =
                        effectiveShowBalances
                            ? (isCaja
                                ? 'Efectivo · $accName • $formattedBalance'
                                : '$accName ($formattedBalance)')
                            : (isCaja ? 'Efectivo · $accName' : accName);

                    return SizedBox(
                      width: itemWidth,
                      height: 48,
                      child: Tooltip(
                        message: tooltipMsg,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => onAccountChanged(acc['id'] as String),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isSelected
                                        ? chipColor.withValues(alpha: 0.1)
                                        : tileBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected ? chipColor : borderColor,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  FinancialBrandHelper.buildBrandBadge(
                                    name: accName,
                                    type: type,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          titleText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                isSelected
                                                    ? chipColor
                                                    : titleColor,
                                          ),
                                        ),
                                        Text(
                                          subtitleText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            fontFeatures:
                                                AppColors.tabularFigures,
                                            color:
                                                isSelected
                                                    ? chipColor.withValues(
                                                      alpha: 0.85,
                                                    )
                                                    : mutedColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isCashRegister) ...[
                                    const SizedBox(width: 4),
                                    Tooltip(
                                      message:
                                          activeShift != null
                                              ? 'Turno abierto'
                                              : 'Turno de caja cerrado',
                                      child: Icon(
                                        activeShift != null
                                            ? Icons.check_circle_rounded
                                            : Icons.lock_clock_rounded,
                                        size: 14,
                                        color:
                                            activeShift != null
                                                ? AppColors.success
                                                : const Color(0xFFF59E0B),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),

                  // ── Tarjeta de CRÉDITO integrada en la grilla ────────────────
                  SizedBox(
                    width: itemWidth,
                    height: 48,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          if (!isCredito) {
                            onCreditoToggle(true);
                          }
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                isCredito
                                    ? Colors.deepOrange.withValues(alpha: 0.1)
                                    : tileBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color:
                                  isCredito ? Colors.deepOrange : borderColor,
                              width: isCredito ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color:
                                      isCredito
                                          ? Colors.deepOrange.withValues(
                                            alpha: 0.15,
                                          )
                                          : surfaceColor,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.handshake_rounded,
                                  size: 15,
                                  color:
                                      isCredito
                                          ? Colors.deepOrange
                                          : mutedColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'CRÉDITO',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            isCredito
                                                ? Colors.deepOrange
                                                : titleColor,
                                      ),
                                    ),
                                    Text(
                                      'A cuenta',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            isCredito
                                                ? Colors.deepOrange.withValues(
                                                  alpha: 0.85,
                                                )
                                                : mutedColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // ── Aviso si la tienda activa no tiene caja física ──
          if (!availableAccounts.any((a) => a['type'] == 'CAJA')) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color:
                    dark
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.14)
                        : Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color:
                      dark
                          ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
                          : Colors.amber.shade200,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color:
                        dark ? const Color(0xFFFBBF24) : Colors.amber.shade800,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Esta tienda no tiene una caja física asignada para cobros en efectivo. Cambie de tienda o cree una en Cuentas y Bancos.',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color:
                            dark
                                ? const Color(0xFFFDE68A)
                                : Colors.amber.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── Banner contextual de Turno (Solo cuando se elige Efectivo sin Turno Abierto) ──
          if (isCajaSelected && activeShift == null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color:
                    dark
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.14)
                        : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_clock_rounded,
                    size: 15,
                    color:
                        dark
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFFB45309),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Turno cerrado en caja física. Abre turno o cobra con Yape/BCP/Crédito.',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            dark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
