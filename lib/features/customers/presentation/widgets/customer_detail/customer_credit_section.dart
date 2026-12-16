import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/features/customers/domain/entities/credit_movement_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_credits/customer_credit_payment_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/customer_credit/customer_credits_cubit.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/customers/presentation/utils/customer_credit_report_launcher.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_detail/customer_section_card.dart';

class CustomerCreditSection extends StatelessWidget {
  final double debt;
  final double limit;
  final bool isActive;
  final String creditId;
  final CustomerEntity customer;
  final List<CreditMovementEntity> movements;
  final VoidCallback onPaymentRegistered;

  const CustomerCreditSection({
    super.key,
    required this.debt,
    required this.limit,
    required this.isActive,
    required this.creditId,
    required this.customer,
    required this.movements,
    required this.onPaymentRegistered,
  });

  void _showRegisterPayment(BuildContext context) {
    CustomerCreditPaymentSheet.show(
      context,
      onSaved: onPaymentRegistered,
      account: CustomerCreditEntity(
        id: creditId,
        customerRecordId: customer.id,
        profileId: customer.id,
        currentDebt: debt,
        creditLimit: limit,
        isActive: isActive,
      ),
      onSavePayment: (
        amount,
        accountId,
        orderId,
        notes,
        shiftId,
        idempotencyKey,
      ) async {
        await context.read<CustomerCreditsCubit>().registerPayment(
          amount: amount,
          accountId: accountId,
          orderId: orderId,
          notes: notes,
          shiftId: shiftId,
          idempotencyKey: idempotencyKey,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.danger;
    final successTone = isDark ? AppColors.darkSuccessText : AppColors.success;
    final tealTone = isDark ? AppColors.darkTealText : AppColors.tealDark;

    final isUnlimited = limit <= 0; // misma regla que ficha rápida y POS
    final pct = isUnlimited ? 0.0 : (debt / limit).clamp(0.0, 1.0);
    final available =
        isUnlimited ? 0.0 : (limit - debt).clamp(0.0, double.infinity);
    final isRisk = !isUnlimited && pct >= 0.8;

    return CustomerSectionCard(
      title: 'Línea de Crédito',
      icon: Icons.credit_card_rounded,
      trailing:
          !isActive
              ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: dangerTone.withValues(alpha: isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Inactivo',
                  style: TextStyle(
                    fontSize: 11,
                    color: dangerTone,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
              : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila de Estadísticas de Crédito
          Row(
            children: [
              Expanded(
                child: _CreditStat(
                  label: 'Deuda Pendiente',
                  value: 'S/ ${debt.toStringAsFixed(2)}',
                  color: debt > 0 ? dangerTone : AppColors.txtPrimary(context),
                  icon: Icons.trending_up_rounded,
                ),
              ),
              const SizedBox(width: 8),
              if (isUnlimited)
                Expanded(
                  child: _CreditStat(
                    label: 'Límite',
                    value: 'Sin límite ∞',
                    color: tealTone,
                    icon: Icons.all_inclusive_rounded,
                  ),
                )
              else ...[
                Expanded(
                  child: _CreditStat(
                    label: 'Disponible',
                    value: 'S/ ${available.toStringAsFixed(2)}',
                    color: isActive ? successTone : AppColors.txtMuted(context),
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CreditStat(
                    label: 'Límite Total',
                    value: 'S/ ${limit.toStringAsFixed(2)}',
                    color: AppColors.txtSecondary(context),
                    icon: Icons.speed_rounded,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),

          if (isUnlimited)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: tealTone.withValues(alpha: isDark ? 0.16 : 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tealTone.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_rounded, size: 16, color: tealTone),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Línea de crédito abierta sin límite configurado',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tealTone,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(begin: 0, end: pct),
              builder: (context, value, child) {
                final animColor = Color.lerp(
                  successTone,
                  dangerTone,
                  value >= 0.8 ? 1.0 : (value / 0.8),
                );

                return Semantics(
                  label: 'Crédito usado: ${(value * 100).toStringAsFixed(0)}%',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: value,
                      backgroundColor: AppColors.brd(context),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        animColor ?? (isRisk ? dangerTone : successTone),
                      ),
                      minHeight: 8,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isRisk) ...[
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 13,
                        color: dangerTone,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      isRisk
                          ? 'Nivel de riesgo crediticio alto'
                          : 'Estado regular',
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            isRisk ? dangerTone : AppColors.txtMuted(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${(pct * 100).toStringAsFixed(0)}% utilizado',
                  style: TextStyle(
                    fontSize: 11,
                    color:
                        isRisk ? dangerTone : AppColors.txtSecondary(context),
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
              ],
            ),
          ],

          if (isActive) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                icon: Icon(
                  Icons.payments_rounded,
                  color: debt > 0 ? Colors.white : AppColors.txtMuted(context),
                  size: 19,
                ),
                label: Text(
                  debt > 0
                      ? 'Registrar Pago de Crédito'
                      : 'Sin Deuda Pendiente',
                  style: TextStyle(
                    color:
                        debt > 0 ? Colors.white : AppColors.txtMuted(context),
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    height: 1.2,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      debt > 0
                          ? AppColors.teal
                          : AppColors.surfElevated(context),
                  foregroundColor: Colors.white,
                  elevation: debt > 0 ? 2 : 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: debt > 0 ? AppColors.teal : AppColors.brd(context),
                    ),
                  ),
                ),
                onPressed:
                    debt > 0
                        ? () {
                          HapticFeedback.lightImpact();
                          _showRegisterPayment(context);
                        }
                        : null,
              ),
            ),
          ],

          if (creditId.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton.icon(
                icon: Icon(
                  Icons.picture_as_pdf_rounded,
                  size: 18,
                  color: dangerTone,
                ),
                label: Text(
                  'Generar Reporte Detallado',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.txtPrimary(context),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.brd(context)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  CustomerCreditReportLauncher.show(
                    context,
                    creditId: creditId,
                    customerId: customer.id,
                    customerName: customer.fullName,
                    currentDebt: debt,
                    phone: customer.phone,
                    initialMovements: movements,
                  );
                },
              ),
            ),
          ],

          if (movements.isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(height: 1, color: AppColors.brd(context)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Movimientos recientes',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.txtPrimary(context),
                  ),
                ),
                HoverShortcutTooltip(
                  message: 'Abrir estado de cuenta completo',
                  child: TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      context.push(
                        '/customer-credit-movements/$creditId',
                        extra: {
                          'customerName': customer.fullName,
                          'currentDebt': debt,
                          'creditLimit': limit,
                          'customerId': customer.id,
                        },
                      );
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Row(
                      children: [
                        Text(
                          'Ver historial completo',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: brand,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: brand,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...movements.take(5).map((m) => _CreditMovementRow(movement: m)),
          ],
        ],
      ),
    );
  }
}

class _CreditMovementRow extends StatelessWidget {
  final CreditMovementEntity movement;
  const _CreditMovementRow({required this.movement});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final isCharge = movement.movementType == 'CHARGE';
    final color =
        isCharge
            ? (isDark ? AppColors.darkDangerText : AppColors.danger)
            : (isDark ? AppColors.darkSuccessText : AppColors.success);
    final icon =
        isCharge ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;
    final prefix = isCharge ? '+' : '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfElevated(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.brd(context).withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCharge
                      ? 'Cargo (Venta a crédito)'
                      : 'Abono / Pago${movement.paymentMethod != null ? ' (${movement.paymentMethod})' : ''}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.txtPrimary(context),
                  ),
                ),
                if (movement.notes != null && movement.notes!.isNotEmpty)
                  Text(
                    movement.notes!,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.txtMuted(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$prefix S/ ${movement.amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFeatures: AppColors.tabularFigures,
                ),
              ),
              Text(
                DateFormat(
                  'd MMM, HH:mm',
                  'es',
                ).format((movement.createdAt ?? DateTime.now()).toLocal()),
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppColors.txtMuted(context),
                  fontWeight: FontWeight.w500,
                  fontFeatures: AppColors.tabularFigures,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreditStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData? icon;

  const _CreditStat({
    required this.label,
    required this.value,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfElevated(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brd(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.txtMuted(context),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              letterSpacing: -0.2,
              fontFeatures: AppColors.tabularFigures,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
