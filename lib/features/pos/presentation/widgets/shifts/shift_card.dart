import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';

/// Tarjeta de turno de caja para vista móvil o modo tarjetas en Desktop/Tablet.
class ShiftCard extends StatefulWidget {
  final CashShiftEntity shift;
  final VoidCallback? onTap;
  final Future<void> Function()? onClose;

  const ShiftCard({super.key, required this.shift, this.onTap, this.onClose});

  @override
  State<ShiftCard> createState() => _ShiftCardState();
}

class _ShiftCardState extends State<ShiftCard> {
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'es');
  bool _isLoading = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final shift = widget.shift;
    final isOpen = shift.isOpen;
    final dark = AppColors.isDark(context);
    final surface = AppColors.surf(context);
    final titleColor = AppColors.txtPrimary(context);
    final secondaryColor = AppColors.txtSecondary(context);
    final successColor = AppColors.successText(context);
    final dangerColor = AppColors.dangerText(context);
    final badgeBg =
        isOpen ? AppColors.successBg(context) : AppColors.chipBg(context);
    final badgeFg = isOpen ? successColor : secondaryColor;

    return RepaintBoundary(
      child: MouseRegion(
        cursor:
            widget.onTap != null
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Container(
          decoration: BoxDecoration(
            color: _isHovered ? AppColors.surfHover(context) : surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  _isHovered
                      ? AppColors.tealBorder(context)
                      : AppColors.brdSubtle(context),
              width: _isHovered ? 1.4 : 1.0,
            ),
            boxShadow: dark ? null : AppColors.cardShadow(opacity: 0.03),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.point_of_sale_rounded,
                            color: badgeFg,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                shift.accountName ?? 'Caja',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: titleColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.play_circle_fill_rounded,
                                    size: 12,
                                    color: successColor.withValues(alpha: 0.85),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _dateFormat.format(
                                      shift.openedAt.toLocal(),
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: secondaryColor,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: AppColors.tabularFigures,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.person_outline_rounded,
                                    size: 12,
                                    color: AppColors.txtMuted(context),
                                  ),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: Text(
                                      (shift.openedByName ?? 'Sistema')
                                          .split(' ')
                                          .first,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: secondaryColor,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isOpen ? 'ABIERTO' : 'CERRADO',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: badgeFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfSubtle(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.brdSubtle(context)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Apertura',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: secondaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  FinancialCurrencyUtils.formatAmount(
                                    shift.openingAmount,
                                    currencyCode: 'PEN',
                                  ),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                    color: titleColor,
                                    fontFeatures: AppColors.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isOpen) ...[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cierre',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: secondaryColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    FinancialCurrencyUtils.formatAmount(
                                      shift.actualAmount ?? 0.0,
                                      currencyCode: 'PEN',
                                    ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: titleColor,
                                      fontFeatures: AppColors.tabularFigures,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Diferencia',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: secondaryColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    FinancialCurrencyUtils.formatAmount(
                                      shift.differenceAmount ?? 0.0,
                                      currencyCode: 'PEN',
                                    ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      fontFeatures: AppColors.tabularFigures,
                                      color:
                                          (shift.differenceAmount ?? 0.0) >= 0
                                              ? successColor
                                              : dangerColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (isOpen && widget.onClose != null)
                            ElevatedButton(
                              onPressed:
                                  _isLoading
                                      ? null
                                      : () async {
                                        setState(() => _isLoading = true);
                                        await widget.onClose!();
                                        if (mounted) {
                                          setState(() => _isLoading = false);
                                        }
                                      },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                minimumSize: const Size(0, 34),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child:
                                  _isLoading
                                      ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                      : const Text(
                                        'Cerrar Turno',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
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
      ),
    );
  }
}
