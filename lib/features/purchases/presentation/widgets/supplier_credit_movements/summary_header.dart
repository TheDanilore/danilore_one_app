import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

class SupplierCreditMovementsSummaryHeader extends StatelessWidget {
  final String supplierName;
  final String? supplierTaxId;
  final double currentDebt;
  final double creditLimit;
  final double debtPercent;
  final double totalCharged;
  final double totalPaid;
  final bool isAccountActive;
  final bool isLoading;

  const SupplierCreditMovementsSummaryHeader({
    super.key,
    required this.supplierName,
    this.supplierTaxId,
    required this.currentDebt,
    required this.creditLimit,
    required this.debtPercent,
    required this.totalCharged,
    required this.totalPaid,
    this.isAccountActive = true,
    this.isLoading = false,
  });

  String _getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'PR';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isUnlimited = creditLimit <= 0;
    final isMaxedOut = !isUnlimited && currentDebt >= creditLimit;
    final isAtRisk = !isUnlimited && debtPercent >= 0.8 && !isMaxedOut;
    final available =
        isUnlimited
            ? 0.0
            : (creditLimit - currentDebt).clamp(0.0, double.infinity);

    final Color progressColor =
        !isAccountActive
            ? AppColors.danger
            : isUnlimited
            ? const Color(0xFF2DD4BF)
            : (isMaxedOut
                ? AppColors.danger
                : (isAtRisk ? AppColors.warning : AppColors.success));

    final displayName =
        supplierName.trim().isNotEmpty
            ? supplierName.trim()
            : (isLoading ? 'Cargando proveedor...' : 'Proveedor');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF334155).withValues(alpha: 0.7),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  _getInitials(supplierName),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          supplierTaxId != null &&
                                  supplierTaxId!.trim().isNotEmpty
                              ? 'RUC ${supplierTaxId!.trim()}'
                              : 'Crédito de proveedor',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            fontFeatures: AppColors.tabularFigures,
                          ),
                        ),
                        _buildStatusBadge(isMaxedOut, isAtRisk),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Deuda por pagar',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'S/ ${currentDebt.toStringAsFixed(2)}',
            style: TextStyle(
              color:
                  currentDebt > 0
                      ? (isMaxedOut
                          ? const Color(0xFFF87171)
                          : const Color(0xFFF8FAFC))
                      : const Color(0xFF34D399),
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
              fontFeatures: AppColors.tabularFigures,
            ),
          ),
          const SizedBox(height: 16),
          if (isUnlimited) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF2DD4BF).withValues(alpha: 0.28),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.all_inclusive_rounded,
                    size: 14,
                    color: Color(0xFF5EEAD4),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sin límite (∞) · Disponible: Ilimitado',
                      style: TextStyle(
                        color: Color(0xFF99F6E4),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0.0,
                end: debtPercent.clamp(0.0, 1.0),
              ),
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value,
                    backgroundColor: const Color(0xFF334155),
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    minHeight: 6,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    '${(debtPercent * 100).toStringAsFixed(0)}% usado',
                    style: TextStyle(
                      color: progressColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                  Text(
                    'Disp: S/ ${available.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                  Text(
                    'Límite: S/ ${creditLimit.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Divider(height: 1, color: Color(0xFF334155)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Total Fiado',
                  value: 'S/ ${totalCharged.toStringAsFixed(2)}',
                  icon: Icons.arrow_upward_rounded,
                  bgColor: const Color(0xFFEA580C).withValues(alpha: 0.16),
                  iconColor: const Color(0xFFFB923C),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Total Amortizado',
                  value: 'S/ ${totalPaid.toStringAsFixed(2)}',
                  icon: Icons.arrow_downward_rounded,
                  bgColor: const Color(0xFF10B981).withValues(alpha: 0.16),
                  iconColor: const Color(0xFF34D399),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(bool isMaxedOut, bool isAtRisk) {
    final String label;
    final Color fg;
    final Color bg;

    if (!isAccountActive) {
      label = 'Suspendida';
      fg = const Color(0xFFFCA5A5);
      bg = AppColors.danger.withValues(alpha: 0.25);
    } else if (isMaxedOut) {
      label = 'Tope alcanzado';
      fg = const Color(0xFFFCA5A5);
      bg = AppColors.danger.withValues(alpha: 0.25);
    } else if (isAtRisk) {
      label = 'Cerca del límite';
      fg = const Color(0xFFFDE68A);
      bg = AppColors.warning.withValues(alpha: 0.25);
    } else if (currentDebt > 0) {
      label = 'Con saldo';
      fg = const Color(0xFF99F6E4);
      bg = const Color(0xFF0D9488).withValues(alpha: 0.25);
    } else {
      label = 'Al día';
      fg = const Color(0xFF6EE7B7);
      bg = AppColors.success.withValues(alpha: 0.22);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: fg.withValues(alpha: 0.32), width: 0.7),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color bgColor;
  final Color iconColor;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.bgColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: const Color(0xFF334155).withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, color: iconColor, size: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFFF8FAFC),
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    fontFeatures: AppColors.tabularFigures,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
