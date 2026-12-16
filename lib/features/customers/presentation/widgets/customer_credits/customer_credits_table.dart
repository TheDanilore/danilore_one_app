import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_surface_card.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';

class CustomerCreditsTable extends StatefulWidget {
  final List<CustomerCreditEntity> accounts;
  final ValueChanged<CustomerCreditEntity> onPayTap;
  final ValueChanged<CustomerCreditEntity> onHistoryTap;
  final ValueChanged<CustomerCreditEntity>? onReportTap;
  final ValueChanged<CustomerCreditEntity> onEditTap;
  final ValueChanged<CustomerCreditEntity> onToggleStatusTap;
  final void Function(String text, String label) onCopy;
  final AdminTablePaginationConfig? paginationConfig;

  const CustomerCreditsTable({
    super.key,
    required this.accounts,
    required this.onPayTap,
    required this.onHistoryTap,
    this.onReportTap,
    required this.onEditTap,
    required this.onToggleStatusTap,
    required this.onCopy,
    this.paginationConfig,
  });

  @override
  State<CustomerCreditsTable> createState() => _CustomerCreditsTableState();
}

class _CustomerCreditsTableState extends State<CustomerCreditsTable> {
  final Set<Object> _selectedIds = {};
  String? _sortColumnId;
  bool _isSortAscending = true;
  late List<CustomerCreditEntity> _sortedAccounts;

  @override
  void initState() {
    super.initState();
    _rebuildSortedAccounts();
  }

  @override
  void didUpdateWidget(covariant CustomerCreditsTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.accounts, widget.accounts)) {
      _rebuildSortedAccounts();
    }
  }

  String _getInitials(String? name) {
    if (name == null || name.trim().isEmpty) return 'CL';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  void _rebuildSortedAccounts() {
    if (_sortColumnId == null) {
      _sortedAccounts = widget.accounts;
      return;
    }
    final list = List<CustomerCreditEntity>.from(widget.accounts);
    list.sort((a, b) {
      int cmp = 0;
      switch (_sortColumnId) {
        case 'customer':
          cmp = (a.customerName ?? '').toLowerCase().compareTo(
            (b.customerName ?? '').toLowerCase(),
          );
          break;
        case 'status':
          cmp = (a.isActive ? 1 : 0).compareTo(b.isActive ? 1 : 0);
          break;
        case 'debt':
          cmp = a.currentDebt.compareTo(b.currentDebt);
          break;
        case 'limit':
          cmp = a.creditLimit.compareTo(b.creditLimit);
          break;
        case 'available':
          cmp = a.availableCredit.compareTo(b.availableCredit);
          break;
        case 'usage':
          final usageA =
              a.creditLimit > 0 ? (a.currentDebt / a.creditLimit) : 0.0;
          final usageB =
              b.creditLimit > 0 ? (b.currentDebt / b.creditLimit) : 0.0;
          cmp = usageA.compareTo(usageB);
          break;
      }
      return _isSortAscending ? cmp : -cmp;
    });
    _sortedAccounts = list;
  }

  Widget _buildStatusChip(
    BuildContext context,
    CustomerCreditEntity account,
    bool isMaxedOut,
    bool isRisk,
  ) {
    final isDark = AppColors.isDark(context);

    Widget pill({
      required Color color,
      required IconData icon,
      required String label,
    }) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.16 : 0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.35 : 0.28),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!account.isActive) {
      return pill(
        color: isDark ? AppColors.darkDangerText : AppColors.dangerDark,
        icon: Icons.block_rounded,
        label: 'Suspendida',
      );
    }
    if (isMaxedOut) {
      return pill(
        color: isDark ? AppColors.darkDangerText : AppColors.dangerDark,
        icon: Icons.error_outline_rounded,
        label: 'Al Límite',
      );
    }
    if (isRisk) {
      return pill(
        color: isDark ? AppColors.darkWarningText : AppColors.warningDark,
        icon: Icons.warning_amber_rounded,
        label: 'Riesgo Alto',
      );
    }
    if (account.currentDebt > 0) {
      return pill(
        color: isDark ? AppColors.darkWarningText : AppColors.warningDark,
        icon: Icons.pending_actions_rounded,
        label: 'Con Saldo',
      );
    }
    return pill(
      color: isDark ? AppColors.darkSuccessText : AppColors.successDark,
      icon: Icons.check_circle_rounded,
      label: 'Al Día',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminProTable<CustomerCreditEntity>(
      items: _sortedAccounts,
      itemId: (a) => a.id,
      selectedIds: _selectedIds,
      onSelectionChanged: (newSet) {
        setState(() {
          _selectedIds.clear();
          _selectedIds.addAll(newSet);
        });
      },
      sortColumnId: _sortColumnId,
      isSortAscending: _isSortAscending,
      onSort: (colId, isAsc) {
        setState(() {
          _sortColumnId = colId;
          _isSortAscending = isAsc;
          _rebuildSortedAccounts();
        });
      },
      paginationConfig: widget.paginationConfig,
      onRowTap: widget.onHistoryTap,
      minTableWidth: 1060.0,
      margin: EdgeInsets.zero,
      exportConfig: const AdminTableExportConfig<CustomerCreditEntity>(
        title: 'Cuentas por Cobrar (Clientes)',
        fileNamePrefix: 'creditos_clientes',
        sheetName: 'Créditos Clientes',
      ),
      bulkActions: [
        AdminBulkAction<CustomerCreditEntity>(
          label: 'Copiar Resumen Deudas',
          icon: Icons.summarize_rounded,
          customColor: AppColors.teal,
          onPressed: (selectedList) {
            final double totalDebt = selectedList.fold(
              0.0,
              (sum, a) => sum + a.currentDebt,
            );
            final summary = selectedList
                .map(
                  (a) =>
                      '- ${a.customerName ?? "Cliente"}: S/ ${a.currentDebt.toStringAsFixed(2)} de deuda [${a.isActive ? "Activo" : "Suspendido"}]',
                )
                .join('\n');
            final fullText =
                'RESUMEN LÍNEAS DE CRÉDITO CLIENTES (${selectedList.length})\n$summary\nDeuda total: S/ ${totalDebt.toStringAsFixed(2)}';
            widget.onCopy(fullText, 'Resumen de deudas');
          },
        ),
        AdminBulkAction<CustomerCreditEntity>(
          label: 'Copiar Contactos',
          icon: Icons.contact_phone_rounded,
          onPressed: (selectedList) {
            final contacts = selectedList
                .map(
                  (a) =>
                      '${a.customerName ?? "Cliente"}: Doc: ${a.customerDocument ?? "-"} | Tel: ${a.customerPhone ?? "-"}',
                )
                .join('\n');
            widget.onCopy(contacts, 'Contactos');
          },
        ),
      ],
      columns: [
        // 1. Cliente
        AdminTableColumn<CustomerCreditEntity>(
          id: 'customer',
          label: 'CLIENTE',
          flex: 3,
          isSortable: true,
          tooltip: 'Nombre del cliente y datos de contacto',
          exportValue: (account) {
            final name = account.customerName ?? 'Cliente Desconocido';
            final doc = account.customerDocument?.trim();
            if (doc != null && doc.isNotEmpty) return '$name (Doc: $doc)';
            return name;
          },
          cellBuilder: (context, account) {
            final brand = AppColors.brandPrimary(context);
            return Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: brand.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _getInitials(account.customerName),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: brand,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        account.customerName ?? 'Cliente Desconocido',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.txtPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        account.customerDocument != null &&
                                account.customerDocument!.isNotEmpty
                            ? 'Doc: ${account.customerDocument}'
                            : (account.customerPhone != null &&
                                    account.customerPhone!.isNotEmpty
                                ? 'Tel: ${account.customerPhone}'
                                : 'Sin documento'),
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
              ],
            );
          },
        ),

        // 2. Estado
        AdminTableColumn<CustomerCreditEntity>(
          id: 'status',
          label: 'ESTADO',
          fixedWidth: 145,
          isSortable: true,
          tooltip: 'Estado de la línea de crédito',
          exportValue: (account) {
            final pct =
                account.creditLimit > 0
                    ? (account.currentDebt / account.creditLimit)
                    : 0.0;
            final isRisk =
                pct >= 0.8 && !account.isMaxedOut && !account.isUnlimited;
            if (!account.isActive) return 'Suspendida';
            if (account.isMaxedOut) return 'Al Límite';
            if (isRisk) return 'Riesgo Alto';
            return account.currentDebt > 0 ? 'Con Saldo' : 'Al Día';
          },
          cellBuilder: (context, account) {
            final double pct =
                account.creditLimit > 0
                    ? (account.currentDebt / account.creditLimit)
                    : 0.0;
            final isMaxedOut = account.isMaxedOut;
            final isRisk = pct >= 0.8 && !isMaxedOut && !account.isUnlimited;
            return Align(
              alignment: Alignment.centerLeft,
              child: _buildStatusChip(context, account, isMaxedOut, isRisk),
            );
          },
        ),

        // 3. Deuda Actual
        AdminTableColumn<CustomerCreditEntity>(
          id: 'debt',
          label: 'DEUDA ACTUAL',
          fixedWidth: 135,
          alignment: Alignment.centerRight,
          isSortable: true,
          tooltip: 'Saldo deudor acumulado',
          exportValue: (a) => a.currentDebt.toStringAsFixed(2),
          cellBuilder: (context, account) {
            final double pct =
                account.creditLimit > 0
                    ? (account.currentDebt / account.creditLimit)
                    : 0.0;
            final isMaxedOut = account.isMaxedOut;
            final isRisk = pct >= 0.8 && !isMaxedOut && !account.isUnlimited;
            final isDark = AppColors.isDark(context);
            return RichText(
              textAlign: TextAlign.end,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'S/ ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.txtMuted(context),
                    ),
                  ),
                  TextSpan(
                    text: account.currentDebt.toStringAsFixed(2),
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color:
                          account.currentDebt > 0
                              ? (isMaxedOut || isRisk
                                  ? (isDark
                                      ? AppColors.darkDangerText
                                      : AppColors.dangerDark)
                                  : AppColors.txtPrimary(context))
                              : (isDark
                                  ? AppColors.darkSuccessText
                                  : AppColors.successDark),
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // 4. Límite Total
        AdminTableColumn<CustomerCreditEntity>(
          id: 'limit',
          label: 'LÍMITE TOTAL',
          fixedWidth: 135,
          alignment: Alignment.centerRight,
          isSortable: true,
          tooltip: 'Límite autorizado para crédito',
          exportValue:
              (a) =>
                  a.isUnlimited
                      ? 'Sin límite'
                      : a.creditLimit.toStringAsFixed(2),
          cellBuilder: (context, account) {
            final isDark = AppColors.isDark(context);
            if (account.isUnlimited) {
              final successColor =
                  isDark ? AppColors.darkSuccessText : AppColors.successDark;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: successColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: successColor.withValues(alpha: 0.28),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.all_inclusive_rounded,
                        size: 13,
                        color: successColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Sin límite',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: successColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return RichText(
              textAlign: TextAlign.end,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'S/ ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.txtMuted(context),
                    ),
                  ),
                  TextSpan(
                    text: account.creditLimit.toStringAsFixed(2),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.txtSecondary(context),
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // 5. Disponible
        AdminTableColumn<CustomerCreditEntity>(
          id: 'available',
          label: 'DISPONIBLE',
          fixedWidth: 135,
          alignment: Alignment.centerRight,
          isSortable: true,
          tooltip: 'Saldo de crédito disponible para compras',
          exportValue:
              (a) =>
                  a.isUnlimited
                      ? 'Ilimitado'
                      : a.availableCredit.toStringAsFixed(2),
          cellBuilder: (context, account) {
            final isDark = AppColors.isDark(context);
            final availColor =
                isDark ? AppColors.darkTealText : AppColors.tealDark;
            if (account.isUnlimited) {
              return Text(
                'Ilimitado',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: availColor,
                ),
              );
            }
            return RichText(
              textAlign: TextAlign.end,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'S/ ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.txtMuted(context),
                    ),
                  ),
                  TextSpan(
                    text: account.availableCredit.toStringAsFixed(2),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color:
                          account.isActive
                              ? availColor
                              : AppColors.txtMuted(context),
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // 6. Uso %
        AdminTableColumn<CustomerCreditEntity>(
          id: 'usage',
          label: 'USO %',
          flex: 2,
          isSortable: true,
          tooltip: 'Porcentaje de la línea de crédito consumido',
          exportValue: (a) {
            if (a.isUnlimited) return 'N/A';
            final pct =
                a.creditLimit > 0 ? (a.currentDebt / a.creditLimit) : 0.0;
            return '${(pct * 100).toStringAsFixed(0)}%';
          },
          cellBuilder: (context, account) {
            final isDark = AppColors.isDark(context);
            if (account.isUnlimited) {
              return Text(
                'N/A',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.txtMuted(context),
                ),
              );
            }
            final double pct =
                account.creditLimit > 0
                    ? (account.currentDebt / account.creditLimit)
                    : 0.0;
            final isMaxedOut = account.isMaxedOut;
            final isRisk = pct >= 0.8 && !isMaxedOut && !account.isUnlimited;
            final Color statusColor =
                !account.isActive || isMaxedOut
                    ? (isDark ? AppColors.darkDangerText : AppColors.dangerDark)
                    : (isRisk
                        ? (isDark
                            ? AppColors.darkWarningText
                            : AppColors.warningDark)
                        : (account.currentDebt > 0
                            ? (isDark
                                ? AppColors.darkWarningText
                                : AppColors.warningDark)
                            : (isDark
                                ? AppColors.darkTealText
                                : AppColors.tealDark)));

            return Row(
              children: [
                SizedBox(
                  width: 50,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: pct.clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: AppColors.brd(context),
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(pct * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
              ],
            );
          },
        ),

        // 7. Acciones Rápidas
        AdminTableColumn<CustomerCreditEntity>(
          id: 'actions',
          label: 'ACCIONES',
          flex: 3,
          alignment: Alignment.centerRight,
          isSortable: false,
          cellBuilder: (context, account) {
            final isDark = AppColors.isDark(context);
            final successTone =
                isDark ? AppColors.darkSuccessText : AppColors.successDark;
            final txtSecondary = AppColors.txtSecondary(context);
            final txtMuted = AppColors.txtMuted(context);
            final compactIconStyle = IconButton.styleFrom(
              minimumSize: const Size(32, 32),
              padding: const EdgeInsets.all(5),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            );
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (account.isActive && account.currentDebt > 0) ...[
                    HoverShortcutTooltip(
                      message: 'Registrar pago o abono',
                      child: FilledButton.tonalIcon(
                        onPressed: () => widget.onPayTap(account),
                        style: FilledButton.styleFrom(
                          backgroundColor: successTone.withValues(
                            alpha: isDark ? 0.16 : 0.1,
                          ),
                          foregroundColor: successTone,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: successTone.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.payments_rounded, size: 14),
                        label: const Text(
                          'Abonar',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (widget.onReportTap != null)
                    HoverShortcutTooltip(
                      message:
                          'Reporte detallado (pedidos, boletas y productos)',
                      child: IconButton(
                        icon: const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 17,
                        ),
                        style: compactIconStyle,
                        splashRadius: 16,
                        color: txtSecondary,
                        onPressed: () => widget.onReportTap!(account),
                      ),
                    ),
                  HoverShortcutTooltip(
                    message: 'Ver historial de movimientos',
                    child: IconButton(
                      icon: const Icon(Icons.history_rounded, size: 18),
                      style: compactIconStyle,
                      splashRadius: 16,
                      color: txtSecondary,
                      onPressed: () => widget.onHistoryTap(account),
                    ),
                  ),
                  HoverShortcutTooltip(
                    message: 'Editar límite de crédito',
                    child: IconButton(
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      style: compactIconStyle,
                      splashRadius: 16,
                      color: txtSecondary,
                      onPressed: () => widget.onEditTap(account),
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: const EdgeInsets.all(5),
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 18,
                      color: txtMuted,
                    ),
                    tooltip: 'Más opciones',
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (val) {
                      switch (val) {
                        case 'pay':
                          widget.onPayTap(account);
                          break;
                        case 'history':
                          widget.onHistoryTap(account);
                          break;
                        case 'report':
                          widget.onReportTap?.call(account);
                          break;
                        case 'edit':
                          widget.onEditTap(account);
                          break;
                        case 'toggle_status':
                          widget.onToggleStatusTap(account);
                          break;
                      }
                    },
                    itemBuilder:
                        (ctx) => [
                          if (account.isActive && account.currentDebt > 0)
                            PopupMenuItem(
                              value: 'pay',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.payments_rounded,
                                    size: 16,
                                    color: successTone,
                                  ),
                                  const SizedBox(width: 10),
                                  const Text('Abonar a cuenta'),
                                ],
                              ),
                            ),
                          PopupMenuItem(
                            value: 'history',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 16,
                                  color: txtSecondary,
                                ),
                                const SizedBox(width: 10),
                                const Text('Ver historial'),
                              ],
                            ),
                          ),
                          if (widget.onReportTap != null)
                            PopupMenuItem(
                              value: 'report',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.picture_as_pdf_rounded,
                                    size: 16,
                                    color: txtSecondary,
                                  ),
                                  const SizedBox(width: 10),
                                  const Text('Reporte detallado'),
                                ],
                              ),
                            ),
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_rounded,
                                  size: 16,
                                  color: txtSecondary,
                                ),
                                const SizedBox(width: 10),
                                const Text('Editar límite'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'toggle_status',
                            child: Row(
                              children: [
                                Icon(
                                  account.isActive
                                      ? Icons.block_rounded
                                      : Icons.check_circle_rounded,
                                  size: 16,
                                  color:
                                      account.isActive
                                          ? AppColors.danger
                                          : successTone,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  account.isActive ? 'Suspender' : 'Reactivar',
                                  style: TextStyle(
                                    color:
                                        account.isActive
                                            ? AppColors.danger
                                            : successTone,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
      mobileCardBuilder: (context, account, isSelected, onSelect) {
        final isDark = AppColors.isDark(context);
        final double pct =
            account.creditLimit > 0
                ? (account.currentDebt / account.creditLimit)
                : 0.0;
        final isMaxedOut = account.isMaxedOut;
        final isRisk = pct >= 0.8 && !isMaxedOut && !account.isUnlimited;
        final brand = AppColors.brandPrimary(context);
        final availColor = isDark ? AppColors.darkTealText : AppColors.tealDark;

        return AdaptiveSurfaceCard(
          isSelected: isSelected,
          accentColor: brand,
          borderRadius: 16,
          padding: const EdgeInsets.all(14),
          enableHaptics: true,
          onTap: () => widget.onHistoryTap(account),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: brand.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _getInitials(account.customerName),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: brand,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildStatusChip(context, account, isMaxedOut, isRisk),
                    ],
                  ),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Checkbox(
                      value: isSelected,
                      activeColor: brand,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        onSelect(val ?? false);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                account.customerName ?? 'Cliente Desconocido',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.txtPrimary(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                account.customerDocument != null &&
                        account.customerDocument!.isNotEmpty
                    ? 'Doc: ${account.customerDocument}'
                    : (account.customerPhone != null &&
                            account.customerPhone!.isNotEmpty
                        ? 'Tel: ${account.customerPhone}'
                        : 'Sin documento'),
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.txtMuted(context),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deuda Actual',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.txtMuted(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'S/ ${account.currentDebt.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color:
                              account.currentDebt > 0
                                  ? (isMaxedOut || isRisk
                                      ? (isDark
                                          ? AppColors.darkDangerText
                                          : AppColors.dangerDark)
                                      : AppColors.txtPrimary(context))
                                  : (isDark
                                      ? AppColors.darkSuccessText
                                      : AppColors.successDark),
                          fontFeatures: AppColors.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Disponible',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.txtMuted(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        account.isUnlimited
                            ? 'Ilimitado'
                            : 'S/ ${account.availableCredit.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color:
                              account.isActive
                                  ? availColor
                                  : AppColors.txtMuted(context),
                          fontFeatures: AppColors.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
