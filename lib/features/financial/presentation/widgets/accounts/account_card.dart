import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_brand_helper.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';

/// Tarjeta individual de Cuenta Financiera con diseño limpio (Apple HIG / Linear):
/// - Jerarquía de 2 filas (máximo 1 píldora de moneda + metadatos limpios con `·`).
/// - Cero colores quemados (100% tokens adaptativos [AppColors]).
/// - Transición implícita fluida (140ms, `Curves.easeOutCubic`) y target táctil 44pt en móvil.
class AccountCard extends StatefulWidget {
  final FinancialAccountEntity account;
  final bool isSelected;
  final bool canManage;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const AccountCard({
    super.key,
    required this.account,
    this.isSelected = false,
    this.canManage = true,
    required this.onTap,
    required this.onEdit,
  });

  @override
  State<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<AccountCard> {
  bool _isHovered = false;

  String _buildSubtitle(FinancialAccountEntity account, String normalizedType) {
    final typeLabel = switch (normalizedType.toUpperCase()) {
      'CAJA' => 'Caja',
      'BANCO' => 'Banco',
      'DIGITAL' => 'Digital',
      _ => normalizedType,
    };
    final scope =
        (account.warehouseName != null && account.warehouseName!.isNotEmpty)
            ? account.warehouseName!
            : 'Global';
    return '$typeLabel · $scope';
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final isSelected = widget.isSelected;
    final isMobile = MediaQuery.sizeOf(context).width < 720;
    final titleColor = AppColors.txtPrimary(context);
    final secondaryColor = AppColors.txtSecondary(context);
    final mutedColor = AppColors.txtMuted(context);
    final tealText = AppColors.tealText(context);

    final bgColor =
        isSelected
            ? AppColors.tealBg(context)
            : (_isHovered
                ? AppColors.surfHover(context)
                : (account.isActive
                    ? AppColors.surf(context)
                    : AppColors.surfSubtle(context)));

    final borderColor =
        isSelected
            ? AppColors.tealBorder(context)
            : (_isHovered
                ? AppColors.brdSubtle(context)
                : AppColors.brd(context));

    final currencyCode = account.currencyCode.toUpperCase();
    final isUsd = currencyCode == 'USD';
    final normalizedType = FinancialCurrencyUtils.normalizeAccountType(
      account.type,
    );
    final subtitle = _buildSubtitle(account, normalizedType);

    return RepaintBoundary(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () {
                AppFeedbackService.selectionClick();
                widget.onTap();
              },
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  if (isSelected)
                    Positioned(
                      left: 0,
                      top: 10,
                      bottom: 10,
                      child: Container(
                        width: 3.5,
                        decoration: BoxDecoration(
                          color: tealText,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.brdSubtle(context),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Center(
                            child: FinancialBrandHelper.buildBrandBadge(
                              name: account.name,
                              type: account.type,
                              size: 40,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      account.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color:
                                            account.isActive
                                                ? titleColor
                                                : mutedColor,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          isUsd
                                              ? AppColors.warningBg(context)
                                              : AppColors.tealBg(context),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color:
                                            isUsd
                                                ? AppColors.warningBorder(
                                                  context,
                                                )
                                                : AppColors.tealBorder(context),
                                      ),
                                    ),
                                    child: Text(
                                      currencyCode,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            isUsd
                                                ? AppColors.warningText(context)
                                                : tealText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color:
                                          account.isActive
                                              ? AppColors.successText(context)
                                              : mutedColor,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            account.isActive
                                                ? secondaryColor
                                                : mutedColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  FinancialCurrencyUtils.formatAmount(
                                    account.balance,
                                    currencyCode: account.currencyCode,
                                  ),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                    color:
                                        account.isActive
                                            ? titleColor
                                            : mutedColor,
                                    fontFeatures: AppColors.tabularFigures,
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Filtrando',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: tealText,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (widget.canManage) ...[
                              const SizedBox(width: 6),
                              Tooltip(
                                message: 'Editar cuenta',
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () {
                                        AppFeedbackService.selectionClick();
                                        widget.onEdit();
                                      },
                                      borderRadius: BorderRadius.circular(10),
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minWidth: isMobile ? 44 : 30,
                                          minHeight: isMobile ? 44 : 30,
                                        ),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 140,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color:
                                                (_isHovered || isSelected)
                                                    ? AppColors.surfElevated(
                                                      context,
                                                    )
                                                    : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                            border: Border.all(
                                              color:
                                                  (_isHovered || isSelected)
                                                      ? AppColors.brdSubtle(
                                                        context,
                                                      )
                                                      : AppColors.brd(
                                                        context,
                                                      ).withValues(alpha: 0.6),
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.edit_outlined,
                                            size: 14,
                                            color:
                                                (_isHovered || isSelected)
                                                    ? titleColor
                                                    : secondaryColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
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
    );
  }
}
