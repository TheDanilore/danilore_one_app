import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_modal_sheet.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';

/// Modal de opciones rápidas para una línea de crédito de cliente.
class CustomerAccountOptionsSheet {
  static String _getInitials(String? name) {
    if (name == null || name.trim().isEmpty) return 'CL';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  static void show(
    BuildContext context, {
    required CustomerCreditEntity account,
    required VoidCallback onPay,
    required VoidCallback onHistory,
    VoidCallback? onReport,
    required VoidCallback onEditLimit,
    required VoidCallback onToggleStatus,
  }) {
    AdaptiveModalSheet.show<void>(
      context,
      maxWidth: 480,
      builder: (ctx) {
        final isDark = AppColors.isDark(ctx);
        final brand = AppColors.brandPrimary(ctx);
        final successTone =
            isDark ? AppColors.darkSuccessText : AppColors.successDark;
        final errorTone = isDark ? AppColors.darkDangerText : AppColors.error;
        final canPay = account.isActive && account.currentDebt > 0;
        final availableLabel =
            account.isUnlimited
                ? 'Ilimitado'
                : 'S/ ${account.availableCredit.toStringAsFixed(2)}';

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: brand.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _getInitials(account.customerName),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: brand,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.customerName ?? 'Cliente',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.txtPrimary(ctx),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Deuda: S/ ${account.currentDebt.toStringAsFixed(2)} · Disp: $availableLabel',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.txtMuted(ctx),
                              fontFeatures: AppColors.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: AppColors.brd(ctx)),
              const SizedBox(height: 8),
              ListTile(
                minVerticalPadding: 10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:
                        canPay
                            ? successTone.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            )
                            : AppColors.surfElevated(ctx),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.payments_rounded,
                    color: canPay ? successTone : AppColors.txtMuted(ctx),
                    size: 20,
                  ),
                ),
                title: Text(
                  'Registrar Pago / Abono',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color:
                        canPay
                            ? AppColors.txtPrimary(ctx)
                            : AppColors.txtMuted(ctx),
                  ),
                ),
                subtitle: Text(
                  account.currentDebt <= 0
                      ? 'Esta línea no presenta saldo pendiente'
                      : 'Amortizar saldo deudor',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.txtMuted(ctx),
                  ),
                ),
                enabled: canPay,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(ctx);
                  onPay();
                },
              ),
              ListTile(
                minVerticalPadding: 10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: brand.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.history_rounded, color: brand, size: 20),
                ),
                title: Text(
                  'Ver historial de movimientos',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.txtPrimary(ctx),
                  ),
                ),
                subtitle: Text(
                  'Revisar cargos, abonos y comprobantes',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.txtMuted(ctx),
                  ),
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(ctx);
                  onHistory();
                },
              ),
              if (onReport != null)
                ListTile(
                  minVerticalPadding: 10,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: errorTone.withValues(alpha: isDark ? 0.16 : 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.picture_as_pdf_rounded,
                      color: errorTone,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'Generar Reporte Detallado',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.txtPrimary(ctx),
                    ),
                  ),
                  subtitle: Text(
                    'Pedidos, boletas, productos y movimientos',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.txtMuted(ctx),
                    ),
                  ),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(ctx);
                    onReport();
                  },
                ),
              ListTile(
                minVerticalPadding: 10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.surfElevated(ctx),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    color: AppColors.txtSecondary(ctx),
                    size: 20,
                  ),
                ),
                title: Text(
                  'Editar Límite de Crédito',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.txtPrimary(ctx),
                  ),
                ),
                subtitle: Text(
                  'Modificar cupo total asignado',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.txtMuted(ctx),
                  ),
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(ctx);
                  onEditLimit();
                },
              ),
              ListTile(
                minVerticalPadding: 10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (account.isActive ? errorTone : successTone)
                        .withValues(alpha: isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    account.isActive
                        ? Icons.block_rounded
                        : Icons.check_circle_rounded,
                    color: account.isActive ? errorTone : successTone,
                    size: 20,
                  ),
                ),
                title: Text(
                  account.isActive ? 'Suspender Línea' : 'Reactivar Línea',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: account.isActive ? errorTone : successTone,
                  ),
                ),
                subtitle: Text(
                  account.isActive
                      ? 'Bloquear nuevas compras a crédito'
                      : 'Habilitar compras a crédito',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.txtMuted(ctx),
                  ),
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(ctx);
                  onToggleStatus();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
