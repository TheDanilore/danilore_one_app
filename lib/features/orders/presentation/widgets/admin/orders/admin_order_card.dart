import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/config/performance_config.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/app_date_formats.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_badges.dart';

/// Card de pedido para la vista de tarjetas (Grid Desktop / Lista Móvil).
/// Optimizada para dispositivos de baja gama: sin `DateFormat` por build,
/// sin `MouseRegion`/`AnimatedContainer` en vista móvil táctil y soporte Dark Mode.
class AdminOrderCard extends StatefulWidget {
  final OrderEntity order;
  final bool isProcessing;
  final bool isGeneratingPDF;
  final bool isSelected;
  final bool isLoyaltyEnabled;
  final bool enableHoverAnimation;
  final VoidCallback onTap;
  final Function(OrderEntity, String) onUpdateStatus;
  final VoidCallback onPrint;

  const AdminOrderCard({
    super.key,
    required this.order,
    required this.isProcessing,
    this.isGeneratingPDF = false,
    this.isSelected = false,
    required this.isLoyaltyEnabled,
    this.enableHoverAnimation = true,
    required this.onTap,
    required this.onUpdateStatus,
    required this.onPrint,
  });

  @override
  State<AdminOrderCard> createState() => _AdminOrderCardState();
}

class _AdminOrderCardState extends State<AdminOrderCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isProcessing = widget.isProcessing;
    final isSelected = widget.isSelected;
    final hovered = widget.enableHoverAnimation && _isHovered && !isProcessing;

    final status = order.status.toUpperCase();
    final isDraft = isDraftStatus(status);
    final payment = OrderPaymentInfo.from(order);
    final isCredit = isCreditPayment(order.paymentMethod);
    final paid = payment?.paid ?? 0.0;
    final remaining = payment?.remaining ?? 0.0;
    final total = order.totalAmount;

    final showCreditProgress =
        payment != null && isCredit && status == 'COMPLETED';
    final showPoints =
        widget.isLoyaltyEnabled &&
        showCreditProgress &&
        remaining > 0 &&
        order.pointsEarned > 0;

    final dateString = AppDateFormats.formatShortDateTime(
      order.createdAt ?? DateTime.now(),
    );

    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final baseSurface = isDark ? AppColors.darkSurface : Colors.white;
    final surface =
        isSelected
            ? Color.alphaBlend(
              AppColors.teal.withValues(alpha: 0.06),
              baseSurface,
            )
            : baseSurface;
    final borderColor =
        isSelected
            ? AppColors.teal
            : hovered
            ? AppColors.teal.withValues(alpha: 0.35)
            : (isDark ? AppColors.darkBorder : AppColors.border);

    final method = order.paymentMethod.trim();
    final hasMethod =
        method.isNotEmpty && method.toUpperCase() != 'POR ACORDAR';
    final warehouse = (order.warehouseName ?? '').trim();
    final ref = (order.paymentReference ?? '').trim();
    final metaParts = <String>[
      if (hasMethod) (isCredit ? 'Crédito' : method),
      if (ref.isNotEmpty) 'Op: $ref',
      if (warehouse.isNotEmpty) warehouse,
    ];

    final decoration = BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: borderColor,
        width: (isSelected || hovered) ? 1.5 : 1.0,
      ),
      boxShadow:
          (isDark || PerformanceConfig.isLowPowerWeb)
              ? const []
              : [
                BoxShadow(
                  color:
                      isSelected
                          ? AppColors.teal.withValues(alpha: 0.12)
                          : Colors.black.withValues(
                            alpha: hovered ? 0.07 : 0.03,
                          ),
                  blurRadius: 6,
                  offset: Offset(0, hovered ? 4 : 2),
                ),
              ],
    );

    final cardInner = ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isProcessing ? null : widget.onTap,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final bounded = c.hasBoundedHeight;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize:
                          bounded ? MainAxisSize.max : MainAxisSize.min,
                      children: [
                        // 1. ID + fecha ................ total
                        Row(
                          children: [
                            _IdChip(
                              shortId: orderShortId(order.id),
                              isDark: isDark,
                            ),
                            if (order.documentNumber != null &&
                                order.documentNumber!.trim().isNotEmpty) ...[
                              const SizedBox(width: 6),
                              _DocChip(
                                docType: order.documentType,
                                docNumber: order.documentNumber!.trim(),
                                isDark: isDark,
                              ),
                            ],
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                dateString,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: secondaryText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${order.currencySymbol} ',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.teal,
                                    ),
                                  ),
                                  TextSpan(
                                    text: total.toStringAsFixed(2),
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: primaryText,
                                      letterSpacing: -0.4,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // 2. Cliente
                        Row(
                          children: [
                            _CustomerAvatar(name: order.displayCustomerName),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                order.displayCustomerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: primaryText,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // 3. Badges (estado + cobro)
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            OrderStatusBadge(status: order.status),
                            if (payment != null)
                              OrderPaymentBadge(info: payment),
                          ],
                        ),

                        // 4. Meta
                        if (metaParts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                isCredit
                                    ? Icons.credit_card_rounded
                                    : (hasMethod
                                        ? Icons.payments_outlined
                                        : Icons.storefront_outlined),
                                size: 13,
                                color:
                                    isCredit
                                        ? Colors.deepOrange.shade400
                                        : (isDark
                                            ? AppColors.darkTextMuted
                                            : AppColors.textMuted),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  metaParts.join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight:
                                        isCredit
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                    color:
                                        isCredit
                                            ? Colors.deepOrange.shade400
                                            : secondaryText,
                                  ),
                                ),
                              ),
                              if (showPoints)
                                Tooltip(
                                  message:
                                      '${order.pointsEarned} monedas pendientes',
                                  child: Container(
                                    margin: const EdgeInsets.only(left: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          isDark
                                              ? const Color(
                                                0xFF78350F,
                                              ).withValues(alpha: 0.35)
                                              : Colors.amber.shade50,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color:
                                            isDark
                                                ? const Color(0xFFD97706)
                                                : Colors.amber.shade300,
                                      ),
                                    ),
                                    child: Text(
                                      '🪙 ${order.pointsEarned}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color:
                                            isDark
                                                ? const Color(0xFFFBBF24)
                                                : Colors.amber.shade800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],

                        // Progreso de pago (crédito completado)
                        if (showCreditProgress) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Pagado: ${order.currencySymbol} ${paid.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: secondaryText,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                'Resta: ${order.currencySymbol} ${remaining.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color:
                                      remaining > 0
                                          ? AppColors.error
                                          : AppColors.success,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value:
                                  total > 0
                                      ? (paid / total)
                                          .clamp(0.0, 1.0)
                                          .toDouble()
                                      : 0.0,
                              minHeight: 5,
                              backgroundColor:
                                  isDark
                                      ? AppColors.darkBorder
                                      : const Color(0xFFE2E8F0),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                remaining <= 0
                                    ? AppColors.success
                                    : AppColors.teal,
                              ),
                            ),
                          ),
                        ],

                        if (bounded)
                          const Spacer()
                        else
                          const SizedBox(height: 12),

                        // 5. Acciones
                        Row(
                          children: [
                            _TicketButton(
                              isLoading: widget.isGeneratingPDF,
                              isDark: isDark,
                              onPressed:
                                  isProcessing || widget.isGeneratingPDF
                                      ? null
                                      : widget.onPrint,
                            ),
                            const Spacer(),
                            if (isDraft) ...[
                              TextButton.icon(
                                onPressed:
                                    isProcessing
                                        ? null
                                        : () => widget.onUpdateStatus(
                                          order,
                                          'CANCELLED',
                                        ),
                                icon: const Icon(Icons.close_rounded, size: 16),
                                label: const Text('Cancelar'),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red.shade600,
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              FilledButton.icon(
                                onPressed:
                                    isProcessing
                                        ? null
                                        : () => widget.onUpdateStatus(
                                          order,
                                          'COMPLETED',
                                        ),
                                icon: const Icon(
                                  Icons.payments_rounded,
                                  size: 16,
                                ),
                                label: const Text('Cobrar'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.teal,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ] else
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Ver detalle',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: secondaryText,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color:
                                        isDark
                                            ? AppColors.darkTextMuted
                                            : AppColors.textMuted,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (isSelected)
                const Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: AppColors.teal),
                ),
              if (isProcessing)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: LinearProgressIndicator(
                    color: AppColors.teal,
                    minHeight: 2,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (!widget.enableHoverAnimation) {
      return DecoratedBox(decoration: decoration, child: cardInner);
    }

    return MouseRegion(
      cursor:
          isProcessing ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: PerformanceConfig.animDuration(
          const Duration(milliseconds: 160),
        ),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, hovered ? -2 : 0, 0),
        decoration: decoration,
        child: cardInner,
      ),
    );
  }
}

class _IdChip extends StatelessWidget {
  final String shortId;
  final bool isDark;
  const _IdChip({required this.shortId, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFCBD5E1),
        ),
      ),
      child: Text(
        '#$shortId',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: isDark ? AppColors.darkTextPrimary : const Color(0xFF0F172A),
          fontFamily: 'monospace',
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _DocChip extends StatelessWidget {
  final String docType;
  final String docNumber;
  final bool isDark;

  const _DocChip({
    required this.docType,
    required this.docNumber,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final upper = docType.toUpperCase();
    final Color bg;
    final Color border;
    final Color text;
    if (upper == 'FACTURA') {
      bg =
          isDark
              ? const Color(0xFF4C1D95).withValues(alpha: 0.35)
              : const Color(0xFFF3E8FF);
      border = isDark ? const Color(0xFF7C3AED) : const Color(0xFFD8B4FE);
      text = isDark ? const Color(0xFFA78BFA) : const Color(0xFF7E22CE);
    } else if (upper == 'BOLETA') {
      bg =
          isDark
              ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
              : const Color(0xFFEFF6FF);
      border = isDark ? const Color(0xFF2563EB) : const Color(0xFFBFDBFE);
      text = isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
    } else {
      bg =
          isDark
              ? const Color(0xFF064E3B).withValues(alpha: 0.35)
              : const Color(0xFFECFDF5);
      border = isDark ? const Color(0xFF059669) : const Color(0xFFA7F3D0);
      text = isDark ? const Color(0xFF34D399) : const Color(0xFF047857);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Text(
        docNumber,
        style: TextStyle(
          fontSize: 9.5,
          fontFamily: 'monospace',
          fontWeight: FontWeight.w800,
          color: text,
        ),
      ),
    );
  }
}

class _CustomerAvatar extends StatelessWidget {
  final String name;
  const _CustomerAvatar({required this.name});

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial =
        trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.teal.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: AppColors.teal,
        ),
      ),
    );
  }
}

class _TicketButton extends StatelessWidget {
  final bool isLoading;
  final bool isDark;
  final VoidCallback? onPressed;

  const _TicketButton({
    required this.isLoading,
    required this.isDark,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Imprimir ticket',
      onPressed: onPressed,
      icon:
          isLoading
              ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
              : const Icon(Icons.print_rounded, size: 18),
      style: IconButton.styleFrom(
        foregroundColor:
            isDark ? AppColors.darkTextSecondary : const Color(0xFF475569),
        backgroundColor:
            isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9),
        minimumSize: const Size(36, 36),
        fixedSize: const Size(36, 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
