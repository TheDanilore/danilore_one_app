import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';

/// Patrón iPadOS / Tablet Split-View (Master-Detail) para cuentas de crédito.
/// Muestra a la izquierda la lista compacta de clientes y a la derecha el panel
/// financiero persistente con acciones rápidas e ingreso directo al historial.
class CreditsTabletMasterDetail extends StatelessWidget {
  final List<CustomerCreditEntity> accounts;
  final String? selectedAccountId;
  final ValueChanged<CustomerCreditEntity> onSelectAccount;
  final ValueChanged<CustomerCreditEntity> onPayTap;
  final ValueChanged<CustomerCreditEntity> onHistoryTap;
  final ValueChanged<CustomerCreditEntity>? onReportTap;
  final ValueChanged<CustomerCreditEntity> onEditTap;
  final ValueChanged<CustomerCreditEntity> onToggleStatusTap;

  const CreditsTabletMasterDetail({
    super.key,
    required this.accounts,
    required this.selectedAccountId,
    required this.onSelectAccount,
    required this.onPayTap,
    required this.onHistoryTap,
    this.onReportTap,
    required this.onEditTap,
    required this.onToggleStatusTap,
  });

  String _getInitials(String? name) {
    if (name == null || name.trim().isEmpty) return 'CL';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final splitHeight = (viewportHeight - 280).clamp(480.0, 660.0);
    final activeAccount =
        accounts.where((a) => a.id == selectedAccountId).firstOrNull ??
        accounts.first;

    return Container(
      height: splitHeight,
      decoration: BoxDecoration(
        color: AppColors.surf(context),
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.brd(context), width: 1.1),
        boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.035),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Panel Izquierdo: Lista Master
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfSubtle(context),
                    border: Border(
                      bottom: BorderSide(color: AppColors.rowDivider(context)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'CUENTAS DE CRÉDITO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppColors.txtMutedAccessible(context),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${accounts.length} en pág.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          fontFeatures: AppColors.tabularFigures,
                          color: AppColors.txtSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(10),
                    itemCount: accounts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final account = accounts[index];
                      return _TabletCreditMasterTile(
                        account: account,
                        initials: _getInitials(account.customerName),
                        isSelected: account.id == activeAccount.id,
                        onTap: () => onSelectAccount(account),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          VerticalDivider(
            width: 1,
            thickness: 1,
            color: AppColors.dividerColor(context),
          ),

          // Panel Derecho: Inspector financiero persistente
          Expanded(
            flex: 6,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) {
                return FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.015, 0),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                );
              },
              child: _TabletCreditDetailPane(
                key: ValueKey(activeAccount.id),
                account: activeAccount,
                initials: _getInitials(activeAccount.customerName),
                onPayTap: () => onPayTap(activeAccount),
                onHistoryTap: () => onHistoryTap(activeAccount),
                onReportTap:
                    onReportTap != null
                        ? () => onReportTap!(activeAccount)
                        : null,
                onEditTap: () => onEditTap(activeAccount),
                onToggleStatusTap: () => onToggleStatusTap(activeAccount),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabletCreditMasterTile extends StatefulWidget {
  final CustomerCreditEntity account;
  final String initials;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabletCreditMasterTile({
    required this.account,
    required this.initials,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_TabletCreditMasterTile> createState() =>
      _TabletCreditMasterTileState();
}

class _TabletCreditMasterTileState extends State<_TabletCreditMasterTile> {
  bool _isHovered = false;

  bool get _isTouch =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final accent = AppColors.brandPrimary(context);
    final isDark = AppColors.isDark(context);
    final isRisk = !a.isUnlimited && a.usagePercent >= 0.8 && !a.isMaxedOut;

    final bgColor =
        widget.isSelected
            ? Color.alphaBlend(
              accent.withValues(alpha: isDark ? 0.16 : 0.06),
              AppColors.surf(context),
            )
            : (_isHovered
                ? AppColors.surfHover(context)
                : AppColors.surf(context));
    final borderColor =
        widget.isSelected
            ? accent
            : (_isHovered
                ? accent.withValues(alpha: 0.35)
                : AppColors.brd(context));

    final debtColor =
        a.currentDebt > 0
            ? (a.isMaxedOut || isRisk
                ? AppColors.dangerText(context)
                : AppColors.txtPrimary(context))
            : AppColors.successText(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: widget.isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              if (_isTouch) HapticFeedback.selectionClick();
              widget.onTap();
            },
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.2 : 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.initials,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandPrimarySoft(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.customerName ?? 'Cliente Desconocido',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.txtPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          a.customerDocument?.isNotEmpty == true
                              ? 'Doc: ${a.customerDocument}'
                              : (a.customerPhone?.isNotEmpty == true
                                  ? 'Tel: ${a.customerPhone}'
                                  : 'Cuenta de crédito'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.txtSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'S/ ${a.currentDebt.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppColors.tabularFigures,
                          color: debtColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        !a.isActive
                            ? 'Suspendida'
                            : (a.isUnlimited
                                ? 'Ilimitado'
                                : '${(a.usagePercent * 100).toStringAsFixed(0)}% uso'),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          fontFeatures: AppColors.tabularFigures,
                          color:
                              !a.isActive
                                  ? AppColors.dangerText(context)
                                  : AppColors.txtMutedAccessible(context),
                        ),
                      ),
                    ],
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

class _TabletCreditDetailPane extends StatelessWidget {
  final CustomerCreditEntity account;
  final String initials;
  final VoidCallback onPayTap;
  final VoidCallback onHistoryTap;
  final VoidCallback? onReportTap;
  final VoidCallback onEditTap;
  final VoidCallback onToggleStatusTap;

  const _TabletCreditDetailPane({
    super.key,
    required this.account,
    required this.initials,
    required this.onPayTap,
    required this.onHistoryTap,
    this.onReportTap,
    required this.onEditTap,
    required this.onToggleStatusTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final isUnlimited = account.isUnlimited;
    final pct = isUnlimited ? 0.0 : account.usagePercent.clamp(0.0, 1.0);
    final isRisk = !isUnlimited && pct >= 0.8 && !account.isMaxedOut;
    final canPay = account.isActive && account.currentDebt > 0;

    final Color barColor =
        !account.isActive || account.isMaxedOut
            ? AppColors.danger
            : (isRisk
                ? AppColors.warning
                : (account.currentDebt > 0
                    ? AppColors.teal
                    : AppColors.success));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabecera de cuenta
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary(
                    context,
                  ).withValues(alpha: isDark ? 0.22 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandPrimarySoft(context),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.customerName ?? 'Cliente Desconocido',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.txtPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (account.customerDocument?.isNotEmpty == true)
                          'Doc: ${account.customerDocument}',
                        if (account.customerPhone?.isNotEmpty == true)
                          'Tel: ${account.customerPhone}',
                        if ((account.customerDocument?.isEmpty ?? true) &&
                            (account.customerPhone?.isEmpty ?? true))
                          'Línea de Crédito',
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.txtSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              _TabletStatusPill(account: account, isRisk: isRisk),
            ],
          ),
          const SizedBox(height: 18),

          // Tarjeta de resumen financiero
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surfSubtle(context),
              borderRadius: BorderRadius.circular(AppColors.radius),
              border: Border.all(color: AppColors.brd(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DEUDA ACTUAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: AppColors.txtMutedAccessible(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'S/ ${account.currentDebt.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                    fontFeatures: AppColors.tabularFigures,
                    color:
                        account.currentDebt > 0
                            ? (account.isMaxedOut || isRisk
                                ? AppColors.dangerText(context)
                                : AppColors.txtPrimary(context))
                            : AppColors.successText(context),
                  ),
                ),
                const SizedBox(height: 14),
                if (!isUnlimited) ...[
                  TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(begin: 0, end: pct),
                    builder:
                        (context, value, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 7,
                            backgroundColor: AppColors.brd(context),
                            valueColor: AlwaysStoppedAnimation<Color>(barColor),
                          ),
                        ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _DetailMiniMetric(
                        label: 'Disponible',
                        value:
                            isUnlimited
                                ? 'Ilimitado'
                                : 'S/ ${account.availableCredit.toStringAsFixed(2)}',
                        valueColor:
                            account.isActive
                                ? AppColors.tealText(context)
                                : AppColors.txtMutedAccessible(context),
                      ),
                    ),
                    Expanded(
                      child: _DetailMiniMetric(
                        label: 'Límite autorizado',
                        value:
                            isUnlimited
                                ? 'Sin límite (∞)'
                                : 'S/ ${account.creditLimit.toStringAsFixed(2)}',
                      ),
                    ),
                    if (!isUnlimited)
                      Expanded(
                        child: _DetailMiniMetric(
                          label: 'Consumo',
                          value: '${(pct * 100).toStringAsFixed(0)}%',
                          valueColor: barColor,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Acciones
          Row(
            children: [
              if (canPay) ...[
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onPayTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.successDark,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.payments_rounded, size: 18),
                    label: const Text(
                      'Registrar Abono',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton.icon(
                  onPressed: onHistoryTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandPrimary(context),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.history_rounded, size: 18),
                  label: const Text(
                    'Ver Historial',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (onReportTap != null) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onReportTap,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  foregroundColor: AppColors.txtPrimary(context),
                  side: BorderSide(color: AppColors.brd(context)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                label: const Text('Generar Reporte Detallado'),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEditTap,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    foregroundColor: AppColors.txtPrimary(context),
                    side: BorderSide(color: AppColors.brd(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Editar Límite'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onToggleStatusTap,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    foregroundColor:
                        account.isActive
                            ? AppColors.dangerText(context)
                            : AppColors.successText(context),
                    side: BorderSide(
                      color:
                          account.isActive
                              ? AppColors.dangerBorder(context)
                              : AppColors.successBorder(context),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    account.isActive
                        ? Icons.block_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 17,
                  ),
                  label: Text(account.isActive ? 'Suspender' : 'Reactivar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailMiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailMiniMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.txtMutedAccessible(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            fontFeatures: AppColors.tabularFigures,
            color: valueColor ?? AppColors.txtPrimary(context),
          ),
        ),
      ],
    );
  }
}

class _TabletStatusPill extends StatelessWidget {
  final CustomerCreditEntity account;
  final bool isRisk;

  const _TabletStatusPill({required this.account, required this.isRisk});

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color bg;
    final Color fg;
    final Color border;

    if (!account.isActive) {
      label = 'Suspendida';
      bg = AppColors.dangerBg(context);
      fg = AppColors.dangerText(context);
      border = AppColors.dangerBorder(context);
    } else if (account.isMaxedOut) {
      label = 'Al límite';
      bg = AppColors.dangerBg(context);
      fg = AppColors.dangerText(context);
      border = AppColors.dangerBorder(context);
    } else if (isRisk) {
      label = 'Riesgo alto';
      bg = AppColors.warningBg(context);
      fg = AppColors.warningText(context);
      border = AppColors.warningBorder(context);
    } else if (account.currentDebt > 0) {
      label = 'Con saldo';
      bg = AppColors.infoBg(context);
      fg = AppColors.infoText(context);
      border = AppColors.infoBorder(context);
    } else {
      label = 'Al día';
      bg = AppColors.successBg(context);
      fg = AppColors.successText(context);
      border = AppColors.successBorder(context);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
