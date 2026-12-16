import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either;
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/account_statement/services/account_statement_pdf_service.dart'
    deferred as pdf;
import 'package:danilore_one_app/core/widgets/account_statement/services/account_statement_share_service.dart';
import 'package:danilore_one_app/core/widgets/account_statement/statement_item_model.dart';
import 'package:danilore_one_app/core/widgets/account_statement/widgets/account_statement_action_buttons.dart';
import 'package:danilore_one_app/core/widgets/account_statement/widgets/account_statement_document_preview.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_report_entity.dart';

export 'package:danilore_one_app/core/widgets/account_statement/statement_item_model.dart'
    show StatementItem;

typedef CustomerReportLoader =
    Future<Either<Failure, CustomerCreditReportEntity>> Function({
      String? dateFilter,
    });

/// Panel adaptativo de comprobación y exportación de Estado de Cuenta / Reporte Detallado.
class AccountStatementExportSheet extends StatefulWidget {
  final String titularName;
  final bool isSupplier;
  final double currentBalance;
  final double totalCharged;
  final double totalPaid;
  final List<StatementItem> items;
  final String? phone;
  final String? currencySymbol;
  final CustomerCreditReportEntity? customerReport;
  final CustomerReportLoader? loadCustomerReport;
  final String initialDateFilter;

  const AccountStatementExportSheet({
    super.key,
    required this.titularName,
    required this.isSupplier,
    required this.currentBalance,
    required this.totalCharged,
    required this.totalPaid,
    required this.items,
    this.phone,
    this.currencySymbol,
    this.customerReport,
    this.loadCustomerReport,
    this.initialDateFilter = 'all',
  });

  static Future<void> show(
    BuildContext context, {
    required String titularName,
    required bool isSupplier,
    required double currentBalance,
    required double totalCharged,
    required double totalPaid,
    required List<StatementItem> items,
    String? phone,
    String? currencySymbol,
    CustomerCreditReportEntity? customerReport,
    CustomerReportLoader? loadCustomerReport,
    String initialDateFilter = 'all',
  }) {
    final isDetailedReport =
        customerReport != null || loadCustomerReport != null;
    return AdaptiveDetailSheet.show<void>(
      context,
      desktopWidth: isDetailedReport ? 680 : 520,
      tabletMaxWidth: isDetailedReport ? 680 : 560,
      breakpoint: 900,
      barrierLabel: 'Cerrar estado de cuenta',
      builder:
          (_) => AccountStatementExportSheet(
            titularName: titularName,
            isSupplier: isSupplier,
            currentBalance: currentBalance,
            totalCharged: totalCharged,
            totalPaid: totalPaid,
            items: items,
            phone: phone,
            currencySymbol: currencySymbol,
            customerReport: customerReport,
            loadCustomerReport: loadCustomerReport,
            initialDateFilter: initialDateFilter,
          ),
    );
  }

  @override
  State<AccountStatementExportSheet> createState() =>
      _AccountStatementExportSheetState();
}

class _AccountStatementExportSheetState
    extends State<AccountStatementExportSheet> {
  bool _isProcessing = false;
  String? _processingLabel;

  CustomerCreditReportEntity? _loadedReport;
  bool _isLoadingReport = false;
  String? _reportError;
  late String _dateFilter;
  bool _onlyPendingOrders = false;

  @override
  void initState() {
    super.initState();
    _loadedReport = widget.customerReport;
    _dateFilter = widget.initialDateFilter;
    if (widget.loadCustomerReport != null && _loadedReport == null) {
      _fetchReport(dateFilter: _dateFilter);
    }
  }

  Future<void> _fetchReport({required String dateFilter}) async {
    final loader = widget.loadCustomerReport;
    if (loader == null) return;
    setState(() {
      _isLoadingReport = true;
      _reportError = null;
      _dateFilter = dateFilter;
    });

    final res = await loader(
      dateFilter: dateFilter == 'all' ? null : dateFilter,
    );
    if (!mounted) return;

    res.fold(
      (failure) => setState(() {
        _isLoadingReport = false;
        _reportError = failure.message;
      }),
      (report) => setState(() {
        _isLoadingReport = false;
        _reportError = null;
        _loadedReport = report;
      }),
    );
  }

  CustomerCreditReportEntity? get _effectiveReport {
    final r = _loadedReport;
    if (r == null) return null;
    return _onlyPendingOrders ? r.onlyPendingOrders() : r;
  }

  String get _effectiveTitularName {
    final name = _loadedReport?.account.customerName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return widget.titularName;
  }

  String? get _effectivePhone {
    final p = _loadedReport?.account.customerPhone?.trim();
    if (p != null && p.isNotEmpty) return p;
    return widget.phone;
  }

  double get _effectiveBalance =>
      _loadedReport?.account.currentDebt ?? widget.currentBalance;

  double get _effectiveCharged =>
      _loadedReport?.totalCharged ?? widget.totalCharged;

  double get _effectivePaid => _loadedReport?.totalPaid ?? widget.totalPaid;

  List<StatementItem> get _effectiveItems {
    final report = _effectiveReport;
    if (report != null) {
      return report.movements
          .map((m) => StatementItem.fromCustomer(m))
          .toList(growable: false);
    }
    return widget.items;
  }

  String get _currencySymbol {
    if (widget.currencySymbol != null &&
        widget.currencySymbol!.trim().isNotEmpty) {
      return widget.currencySymbol!.trim();
    }
    try {
      return context.read<AppConfigCubit>().state.baseCurrency.symbol;
    } catch (_) {
      return 'S/';
    }
  }

  String get _shareText => AccountStatementShareService.buildStatementShareText(
    titularName: _effectiveTitularName,
    isSupplier: widget.isSupplier,
    currencySymbol: _currencySymbol,
    currentBalance: _effectiveBalance,
    totalCharged: _effectiveCharged,
    totalPaid: _effectivePaid,
    items: _effectiveItems,
    customerReport: _effectiveReport,
  );

  Future<void> _handlePrint() async {
    if (_isProcessing || _isLoadingReport) return;
    setState(() {
      _isProcessing = true;
      _processingLabel = 'Preparando impresión...';
    });

    try {
      await pdf.loadLibrary();
      if (!mounted) return;
      final pdfService = pdf.AccountStatementPdfService();
      final config = context.read<AppConfigCubit>();
      final bytes = await pdfService.generatePdfBytes(
        businessName: config.businessName,
        businessTaxId: config.businessTaxId,
        businessAddress: config.businessAddress,
        titularName: _effectiveTitularName,
        isSupplier: widget.isSupplier,
        currencySymbol: _currencySymbol,
        currentBalance: _effectiveBalance,
        totalCharged: _effectiveCharged,
        totalPaid: _effectivePaid,
        items: _effectiveItems,
        customerReport: _effectiveReport,
      );

      await pdfService.printStatement(
        bytes: bytes,
        titularName: _effectiveTitularName,
      );
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Error al enviar a imprimir: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _processingLabel = null;
        });
      }
    }
  }

  Future<void> _handleWhatsApp() async {
    if (_isLoadingReport) return;
    final res = await AccountStatementShareService.shareViaWhatsApp(
      text: _shareText,
      phone: _effectivePhone,
    );
    if (!mounted) return;
    if (res == StatementShareResult.copiedToClipboard) {
      AppSnackbar.show(
        context,
        message: 'Reporte detallado copiado al portapapeles para WhatsApp.',
        type: SnackbarType.info,
      );
    }
  }

  Future<void> _handleEmail() async {
    if (_isLoadingReport) return;
    final config = context.read<AppConfigCubit>();
    final res = await AccountStatementShareService.shareViaEmail(
      text: _shareText,
      titularName: _effectiveTitularName,
      businessName: config.businessName,
    );
    if (!mounted) return;
    if (res == StatementShareResult.copiedToClipboard) {
      AppSnackbar.show(
        context,
        message: 'Resumen copiado al portapapeles.',
        type: SnackbarType.info,
      );
    }
  }

  Future<void> _handleSavePdf() async {
    if (_isProcessing || _isLoadingReport) return;
    setState(() {
      _isProcessing = true;
      _processingLabel = 'Descargando PDF...';
    });

    try {
      await pdf.loadLibrary();
      if (!mounted) return;
      final pdfService = pdf.AccountStatementPdfService();
      final config = context.read<AppConfigCubit>();
      final bytes = await pdfService.generatePdfBytes(
        businessName: config.businessName,
        businessTaxId: config.businessTaxId,
        businessAddress: config.businessAddress,
        titularName: _effectiveTitularName,
        isSupplier: widget.isSupplier,
        currencySymbol: _currencySymbol,
        currentBalance: _effectiveBalance,
        totalCharged: _effectiveCharged,
        totalPaid: _effectivePaid,
        items: _effectiveItems,
        customerReport: _effectiveReport,
      );

      await pdfService.savePdfFile(
        bytes: bytes,
        titularName: _effectiveTitularName,
      );

      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Estado de Cuenta PDF descargado con éxito.',
          type: SnackbarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Error al guardar PDF: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _processingLabel = null;
        });
      }
    }
  }

  Future<void> _handleCopy() async {
    if (_isLoadingReport) return;
    await AccountStatementShareService.copyToClipboard(_shareText);
    if (mounted) {
      AppSnackbar.show(
        context,
        message: 'Reporte detallado copiado al portapapeles.',
        type: SnackbarType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canFilterPeriod = widget.loadCustomerReport != null;
    final hasLoadedOrders = (_loadedReport?.orders.isNotEmpty ?? false);

    return DetailSheetFrame(
      title:
          _loadedReport != null || widget.loadCustomerReport != null
              ? 'Reporte de Crédito Detallado'
              : 'Estado de Cuenta',
      subtitle: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Text(
              widget.isSupplier ? 'PROVEEDOR' : 'CLIENTE',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1D4ED8),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _effectiveTitularName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.account_balance_wallet_rounded,
          color: Color(0xFF2563EB),
          size: 20,
        ),
      ),
      bodyPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountStatementActionButtons(
            isProcessing: _isProcessing || _isLoadingReport,
            processingLabel:
                _isLoadingReport
                    ? 'Cargando boletas y productos...'
                    : _processingLabel,
            onPrint: _handlePrint,
            onWhatsApp: _handleWhatsApp,
            onEmail: _handleEmail,
            onSavePdf: _handleSavePdf,
            onCopy: _handleCopy,
          ),

          if (canFilterPeriod || hasLoadedOrders) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (canFilterPeriod) ...[
                  _PeriodFilterChip(
                    label: 'Todo el historial',
                    selected: _dateFilter == 'all',
                    onTap:
                        _isLoadingReport
                            ? null
                            : () => _fetchReport(dateFilter: 'all'),
                  ),
                  _PeriodFilterChip(
                    label: 'Este mes',
                    selected: _dateFilter == 'this_month',
                    onTap:
                        _isLoadingReport
                            ? null
                            : () => _fetchReport(dateFilter: 'this_month'),
                  ),
                  _PeriodFilterChip(
                    label: 'Últimos 30 días',
                    selected: _dateFilter == '30_days',
                    onTap:
                        _isLoadingReport
                            ? null
                            : () => _fetchReport(dateFilter: '30_days'),
                  ),
                ],
                if (hasLoadedOrders)
                  FilterChip(
                    label: const Text(
                      'Solo con saldo pendiente',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: _onlyPendingOrders,
                    onSelected: (v) => setState(() => _onlyPendingOrders = v),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
              ],
            ),
          ],

          if (_isLoadingReport) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Cargando pedidos, boletas, productos y movimientos completos...',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E40AF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_reportError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFDC2626),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _reportError!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _fetchReport(dateFilter: _dateFilter),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Vista previa del documento
          AccountStatementDocumentPreview(
            titularName: _effectiveTitularName,
            currencySymbol: _currencySymbol,
            currentBalance: _effectiveBalance,
            totalCharged: _effectiveCharged,
            totalPaid: _effectivePaid,
            items: _effectiveItems,
            customerReport: _effectiveReport,
          ),
        ],
      ),
      footer: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              child: const Text(
                'Cerrar',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _PeriodFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : const Color(0xFF334155),
        ),
      ),
      selected: selected,
      onSelected: onTap == null ? null : (_) => onTap!(),
      selectedColor: const Color(0xFF1E293B),
      backgroundColor: const Color(0xFFF8FAFC),
      side: BorderSide(
        color: selected ? const Color(0xFF1E293B) : const Color(0xFFCBD5E1),
      ),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
