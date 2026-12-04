import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';

/// Selector desplegable de cuentas financieras activas con soporte Dark Mode.
class MovementAccountSelector extends StatelessWidget {
  final String? value;
  final List<FinancialAccountEntity> accounts;
  final ValueChanged<String?> onChanged;
  final bool showBalances;
  final bool locked;

  const MovementAccountSelector({
    super.key,
    required this.value,
    required this.accounts,
    required this.onChanged,
    this.showBalances = true,
    this.locked = false,
  });

  IconData _iconForAccount(FinancialAccountEntity account) {
    final normalized = FinancialCurrencyUtils.normalizeAccountType(
      account.type,
    );
    if (normalized == 'CAJA') return Icons.point_of_sale_rounded;
    if (normalized == 'BANCO') return Icons.account_balance_rounded;
    if (normalized == 'DIGITAL') return Icons.phone_android_rounded;
    return Icons.savings_rounded;
  }

  Widget _buildAccountContent(
    BuildContext context,
    FinancialAccountEntity account, {
    required bool isLockedTile,
  }) {
    final dark = AppColors.isDark(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    final tealAccent = AppColors.tealText(context);
    final symbol = FinancialCurrencyUtils.formatSymbol(account.currencyCode);

    return Row(
      children: [
        Icon(_iconForAccount(account), size: 16, color: tealAccent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            account.name,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
              color: titleColor,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (showBalances) ...[
          const SizedBox(width: 8),
          Text(
            '$symbol ${FinancialCurrencyUtils.formatPlainNumber(account.balance)}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
              fontFeatures: AppColors.tabularFigures,
              color:
                  account.balance >= 0
                      ? tealAccent
                      : (dark ? AppColors.darkDangerText : AppColors.danger),
            ),
          ),
        ] else if (isLockedTile) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.chipBg(context),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline_rounded, size: 12, color: mutedColor),
                const SizedBox(width: 4),
                Text(
                  'Caja POS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context);
    final surface = dark ? AppColors.darkBackground : AppColors.surface;
    final border = AppColors.brdSubtle(context);
    final mutedColor = AppColors.txtSecondary(context);

    final effectiveValue =
        (value != null && accounts.any((a) => a.id == value))
            ? value
            : (accounts.isNotEmpty ? accounts.first.id : null);

    if (locked && accounts.isNotEmpty) {
      final selectedAccount =
          accounts.where((a) => a.id == effectiveValue).firstOrNull ??
          accounts.first;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: _buildAccountContent(
          context,
          selectedAccount,
          isLockedTile: true,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: effectiveValue,
          isExpanded: true,
          dropdownColor: AppColors.surf(context),
          icon: Icon(Icons.expand_more_rounded, size: 20, color: mutedColor),
          items:
              accounts
                  .map(
                    (a) => DropdownMenuItem<String>(
                      value: a.id,
                      child: _buildAccountContent(
                        context,
                        a,
                        isLockedTile: false,
                      ),
                    ),
                  )
                  .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
