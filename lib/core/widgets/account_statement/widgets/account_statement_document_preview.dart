import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/account_statement/statement_item_model.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_report_entity.dart';

part 'account_statement_detailed_sections.dart';

enum _PreviewSectionFilter { all, orders, products, movements }

/// Previsualización gráfica en pantalla del Estado de Cuenta / Reporte Detallado.
class AccountStatementDocumentPreview extends StatefulWidget {
  final String titularName;
  final String currencySymbol;
  final double currentBalance;
  final double totalCharged;
  final double totalPaid;
  final List<StatementItem> items;
  final CustomerCreditReportEntity? customerReport;

  const AccountStatementDocumentPreview({
    super.key,
    required this.titularName,
    required this.currencySymbol,
    required this.currentBalance,
    required this.totalCharged,
    required this.totalPaid,
    required this.items,
    this.customerReport,
  });

  @override
  State<AccountStatementDocumentPreview> createState() =>
      _AccountStatementDocumentPreviewState();
}

class _AccountStatementDocumentPreviewState
    extends State<AccountStatementDocumentPreview> {
  _PreviewSectionFilter _sectionFilter = _PreviewSectionFilter.all;

  @override
  Widget build(BuildContext context) {
    final report = widget.customerReport;
    final account = report?.account;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabecera Documento
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report != null
                          ? 'REPORTE DETALLADO DE CRÉDITO'
                          : 'ESTADO DE CUENTA',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.titularName,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                    if (account != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (account.customerDocument != null &&
                              account.customerDocument!.trim().isNotEmpty)
                            'Doc: ${account.customerDocument!.trim()}',
                          if (account.customerPhone != null &&
                              account.customerPhone!.trim().isNotEmpty)
                            'Tel: ${account.customerPhone!.trim()}',
                          account.isUnlimited
                              ? 'Límite: Sin límite'
                              : 'Límite: ${widget.currencySymbol} ${account.creditLimit.toStringAsFixed(2)}',
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                DateFormat('dd/MM/yyyy', 'es').format(DateTime.now()),
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Resumen de Saldos
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _kpiCol(
                  'Saldo Actual',
                  '${widget.currencySymbol} ${widget.currentBalance.toStringAsFixed(2)}',
                  isDebt: widget.currentBalance > 0,
                ),
                Container(width: 1, height: 32, color: const Color(0xFFCBD5E1)),
                _kpiCol(
                  'Cargos',
                  '${widget.currencySymbol} ${widget.totalCharged.toStringAsFixed(2)}',
                ),
                Container(width: 1, height: 32, color: const Color(0xFFCBD5E1)),
                _kpiCol(
                  'Abonos',
                  '${widget.currencySymbol} ${widget.totalPaid.toStringAsFixed(2)}',
                ),
                if (report != null) ...[
                  Container(
                    width: 1,
                    height: 32,
                    color: const Color(0xFFCBD5E1),
                  ),
                  _kpiCol('Pedidos', '${report.orders.length}'),
                ],
              ],
            ),
          ),

          if (report != null) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _SectionPill(
                    label: 'Todo',
                    selected: _sectionFilter == _PreviewSectionFilter.all,
                    onTap:
                        () => setState(
                          () => _sectionFilter = _PreviewSectionFilter.all,
                        ),
                  ),
                  const SizedBox(width: 6),
                  _SectionPill(
                    label: 'Boletas/Pedidos (${report.orders.length})',
                    selected: _sectionFilter == _PreviewSectionFilter.orders,
                    onTap:
                        () => setState(
                          () => _sectionFilter = _PreviewSectionFilter.orders,
                        ),
                  ),
                  const SizedBox(width: 6),
                  _SectionPill(
                    label: 'Productos (${report.productSummary.length})',
                    selected: _sectionFilter == _PreviewSectionFilter.products,
                    onTap:
                        () => setState(
                          () => _sectionFilter = _PreviewSectionFilter.products,
                        ),
                  ),
                  const SizedBox(width: 6),
                  _SectionPill(
                    label: 'Movimientos (${widget.items.length})',
                    selected: _sectionFilter == _PreviewSectionFilter.movements,
                    onTap:
                        () => setState(
                          () =>
                              _sectionFilter = _PreviewSectionFilter.movements,
                        ),
                  ),
                ],
              ),
            ),
          ],

          if (report != null &&
              (_sectionFilter == _PreviewSectionFilter.all ||
                  _sectionFilter == _PreviewSectionFilter.orders)) ...[
            const SizedBox(height: 14),
            _DetailedOrdersSection(
              orders: report.orders,
              currencySymbol: widget.currencySymbol,
            ),
          ],

          if (report != null &&
              report.productSummary.isNotEmpty &&
              (_sectionFilter == _PreviewSectionFilter.all ||
                  _sectionFilter == _PreviewSectionFilter.products)) ...[
            const SizedBox(height: 14),
            _ConsolidatedProductsSection(
              products: report.productSummary,
              currencySymbol: widget.currencySymbol,
            ),
          ],

          if (report == null ||
              _sectionFilter == _PreviewSectionFilter.all ||
              _sectionFilter == _PreviewSectionFilter.movements) ...[
            const SizedBox(height: 16),
            _MovementsLedgerPreviewSection(
              items: widget.items,
              currencySymbol: widget.currencySymbol,
            ),
          ],
        ],
      ),
    );
  }

  Widget _kpiCol(String label, String value, {bool isDebt = false}) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: isDebt ? const Color(0xFFDC2626) : const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}

class _SectionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SectionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF334155),
          ),
        ),
      ),
    );
  }
}
