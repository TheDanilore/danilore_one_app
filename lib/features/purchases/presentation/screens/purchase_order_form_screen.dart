import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/app_back_handler.dart';
import 'package:danilore_one_app/core/utils/hardware_barcode_gun_detector.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/add_entry_product_sheet.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';
import 'package:danilore_one_app/features/pos/presentation/services/pos_barcode_scanner_service.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_camera_scanner_dialog.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_order_form/purchase_order_form_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_order_form/purchase_order_form_state.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/form_components/po_form_document_section.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/form_components/po_form_header_section.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/form_components/po_form_payment_section.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/form_components/po_form_products_section.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/form_components/po_form_sticky_save_bar.dart';

class PurchaseOrderFormScreen extends StatefulWidget {
  final String? editOrderId;

  const PurchaseOrderFormScreen({super.key, this.editOrderId});

  @override
  State<PurchaseOrderFormScreen> createState() =>
      _PurchaseOrderFormScreenState();
}

class _PurchaseOrderFormScreenState extends State<PurchaseOrderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _documentNumberCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _gunDetector = HardwareBarcodeGunDetector();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PurchaseOrderFormCubit>().initForm(
        editOrderId: widget.editOrderId,
      );
    });
  }

  @override
  void dispose() {
    _documentNumberCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate(
    BuildContext context,
    DateTime? currentDueDate,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          currentDueDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      helpText: 'Fecha de Entrega o Vencimiento',
    );
    if (picked != null && context.mounted) {
      context.read<PurchaseOrderFormCubit>().updateField(dueDate: picked);
    }
  }

  Future<void> _pickDocumentDate(
    BuildContext context,
    DateTime? currentDocDate,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: currentDocDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Fecha del Documento Físico',
    );
    if (picked != null && context.mounted) {
      context.read<PurchaseOrderFormCubit>().updateField(documentDate: picked);
    }
  }

  Future<void> _showAddProductSheet(BuildContext context) async {
    final cubit = context.read<PurchaseOrderFormCubit>();
    final state = cubit.state;
    if (state is! PurchaseOrderFormLoaded) return;

    if (state.selectedSupplierId == null ||
        state.selectedSupplierId!.trim().isEmpty) {
      AppSnackbar.show(
        context,
        message: 'Selecciona un proveedor antes de agregar productos.',
        type: SnackbarType.warning,
      );
      return;
    }

    if (state.selectedWarehouseId == null ||
        state.selectedWarehouseId!.trim().isEmpty) {
      AppSnackbar.show(
        context,
        message: 'Selecciona un almacén de destino antes de agregar productos.',
        type: SnackbarType.warning,
      );
      return;
    }

    final newItem = await AddEntryProductSheet.show(
      context,
      warehouseId: state.selectedWarehouseId,
      isBatchRequired: false,
      onAddAndContinue: (item) => cubit.addItem(item),
    );

    if (newItem != null && context.mounted) {
      cubit.addItem(newItem);
    }
  }

  Future<void> _scanAndAddProduct(BuildContext context) async {
    final state = context.read<PurchaseOrderFormCubit>().state;
    if (state is! PurchaseOrderFormLoaded) return;

    if (state.selectedWarehouseId == null ||
        state.selectedWarehouseId!.trim().isEmpty) {
      AppSnackbar.show(
        context,
        message:
            'Selecciona un almacén de destino antes de escanear productos.',
        type: SnackbarType.warning,
      );
      return;
    }

    await PosCameraScannerDialog.show(
      context,
      warehouseId: state.selectedWarehouseId,
      title: 'Escanear Productos para Orden',
      continuousMode: true,
      onContinuousScan: (res) async {
        if (!mounted) return;
        _processProductScan(res.product, res.variant);
      },
    );
  }

  void _handleGunBarcode(String rawBarcode) {
    final state = context.read<PurchaseOrderFormCubit>().state;
    if (state is PurchaseOrderFormLoaded) {
      _processBarcode(rawBarcode, state);
    }
  }

  Future<void> _processBarcode(
    String rawBarcode,
    PurchaseOrderFormLoaded state,
  ) async {
    if (state.selectedWarehouseId == null) {
      AppSnackbar.show(
        context,
        message:
            'Selecciona un almacén de destino antes de escanear productos.',
        type: SnackbarType.warning,
      );
      return;
    }

    final res = await PosBarcodeScannerService.resolveCode(
      rawBarcode,
      warehouseId: state.selectedWarehouseId,
    );
    if (!mounted) return;
    if (res == null) {
      AppSnackbar.show(
        context,
        message: 'Código "$rawBarcode" no encontrado en catálogo',
        type: SnackbarType.error,
      );
      return;
    }

    _processProductScan(res.product, res.variant);
  }

  void _processProductScan(
    ProductEntity product,
    ProductVariantEntity? targetVariant,
  ) {
    final state = context.read<PurchaseOrderFormCubit>().state;
    if (state is! PurchaseOrderFormLoaded) return;

    final resolvedVariant = targetVariant ?? product.defaultVariant;
    final existingIndex = state.items.indexWhere(
      (item) =>
          item.productId == product.id &&
          (resolvedVariant == null || item.variantId == resolvedVariant.id),
    );

    final cubit = context.read<PurchaseOrderFormCubit>();
    AppFeedbackService.mediumImpact();

    if (existingIndex != -1) {
      final currentItem = state.items[existingIndex];
      cubit.updateItemQuantity(
        currentItem.productId,
        currentItem.variantId,
        currentItem.quantity + 1,
      );
      AppSnackbar.show(
        context,
        message: '+1 a "${product.name}"',
        type: SnackbarType.info,
      );
    } else {
      final entryItem = InventoryEntryItemEntity(
        productId: product.id,
        productName: product.name,
        variantId: resolvedVariant?.id ?? product.id,
        variantLabel:
            resolvedVariant?.label ?? resolvedVariant?.sku ?? 'Estándar',
        usesBatches: product.usesBatches,
        quantity: 1.0,
        unitCost: resolvedVariant?.unitCost ?? 0.0,
        batchNumber: '',
        expiryDate: null,
        imageUrl: product.primaryImageUrl,
      );
      cubit.addItem(entryItem);
      AppSnackbar.show(
        context,
        message: 'Agregado a la orden: "${product.name}"',
        type: SnackbarType.success,
      );
    }
  }

  Future<void> _handleSave() async {
    final cubit = context.read<PurchaseOrderFormCubit>();
    final state = cubit.state;
    if (state is! PurchaseOrderFormLoaded) return;

    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      AppSnackbar.show(
        context,
        message:
            'Por favor, corrige los campos del formulario antes de continuar.',
        type: SnackbarType.warning,
      );
      return;
    }

    if (state.creditWarningMessage != null) {
      AppSnackbar.show(
        context,
        message: state.creditWarningMessage!,
        type: SnackbarType.error,
      );
      return;
    }

    cubit.updateField(
      documentNumber: _documentNumberCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
    );
    await cubit.submitOrder();

    if (!mounted) return;
    final newState = cubit.state;
    if (newState is PurchaseOrderFormSuccess) {
      AppSnackbar.show(
        context,
        message:
            state.isEditing
                ? 'Orden de compra actualizada con éxito'
                : 'Orden generada con éxito',
        type: SnackbarType.success,
      );
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go('/purchase-orders');
      }
    } else if (newState is PurchaseOrderFormLoaded &&
        newState.errorMessage != null &&
        newState.errorMessage!.isNotEmpty) {
      AppSnackbar.show(
        context,
        message: newState.errorMessage!,
        type: SnackbarType.error,
      );
    }
  }

  Future<void> _handleClearDraft() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Descartar Borrador'),
            content: const Text(
              '¿Estás seguro de que quieres limpiar la orden actual? Perderás todos los ítems agregados.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Descartar',
                  style: TextStyle(color: AppColors.danger),
                ),
              ),
            ],
          ),
    );

    if (confirm == true && mounted) {
      await context.read<PurchaseOrderFormCubit>().clearDraft();
      _documentNumberCtrl.clear();
      _notesCtrl.clear();
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Borrador descartado',
          type: SnackbarType.info,
        );
      }
    }
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      AppBackHandler.handleBack(context);
    }
  }

  Future<void> _handleBackButton() async {
    final cubit = context.read<PurchaseOrderFormCubit>();
    final s = cubit.state;
    if (s is! PurchaseOrderFormLoaded) {
      _leave();
      return;
    }
    if (s.isSaving) return;

    if (s.isEditing) {
      final confirm = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: const Text('Salir de la edición'),
              content: const Text(
                '¿Deseas salir sin guardar los cambios de la orden de compra?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Continuar editando'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Salir sin guardar'),
                ),
              ],
            ),
      );
      if (confirm == true && mounted) _leave();
      return;
    }

    if (s.items.isEmpty) {
      await cubit.clearDraft();
      if (mounted) _leave();
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Orden en progreso'),
            content: const Text(
              'Tienes productos en la orden actual. ¿Qué deseas hacer al salir?',
            ),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            actions: [
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, 'cancel'),
                    child: const Text('Cancelar'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, 'discard'),
                    child: const Text(
                      'Descartar',
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, 'draft'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: const Text('Borrador'),
                  ),
                ],
              ),
            ],
          ),
    );

    if (!mounted) return;
    if (action == 'discard') {
      await cubit.clearDraft();
      if (mounted) _leave();
    } else if (action == 'draft') {
      _leave();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PurchaseOrderFormCubit>();

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        final barcode = _gunDetector.onKeyEvent(event);
        if (barcode != null) {
          _handleGunBarcode(barcode);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: BlocListener<PurchaseOrderFormCubit, PurchaseOrderFormState>(
        listener: (context, state) {
          if (state is PurchaseOrderFormLoaded && state.isEditing) {
            if (_documentNumberCtrl.text.isEmpty &&
                state.documentNumber.isNotEmpty) {
              _documentNumberCtrl.text = state.documentNumber;
            }
            if (_notesCtrl.text.isEmpty && state.notes.isNotEmpty) {
              _notesCtrl.text = state.notes;
            }
          }
        },
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            await _handleBackButton();
          },
          child: BlocSelector<
            PurchaseOrderFormCubit,
            PurchaseOrderFormState,
            ({
              bool isLoading,
              String? fatalError,
              bool missingCatalogs,
              bool isEditing,
            })
          >(
            selector: (s) {
              if (s is PurchaseOrderFormInitial ||
                  s is PurchaseOrderFormLoading) {
                return (
                  isLoading: true,
                  fatalError: null,
                  missingCatalogs: false,
                  isEditing: widget.editOrderId != null,
                );
              }
              if (s is PurchaseOrderFormLoaded) {
                final hasFatal =
                    s.errorMessage != null &&
                    s.errorMessage!.isNotEmpty &&
                    s.suppliers.isEmpty;
                final noCatalogs =
                    !s.isBackgroundLoading &&
                    (s.suppliers.isEmpty || s.warehouses.isEmpty);
                return (
                  isLoading: false,
                  fatalError: hasFatal ? s.errorMessage : null,
                  missingCatalogs: !hasFatal && noCatalogs,
                  isEditing: s.isEditing,
                );
              }
              return (
                isLoading: false,
                fatalError: null,
                missingCatalogs: false,
                isEditing: widget.editOrderId != null,
              );
            },
            builder: (context, shell) {
              final title =
                  shell.isEditing
                      ? 'Editar Orden de Compra'
                      : 'Nueva Orden de Compra';

              if (shell.isLoading) {
                return AdminLayout(
                  title:
                      widget.editOrderId != null
                          ? 'Editar Orden'
                          : 'Nueva Orden',
                  showBackButton: true,
                  onBack: _handleBackButton,
                  showProfileButton: false,
                  showDrawerButton: false,
                  body: const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                );
              }

              if (shell.fatalError != null) {
                return AdminLayout(
                  title: title,
                  showBackButton: true,
                  onBack: _handleBackButton,
                  showProfileButton: false,
                  showDrawerButton: false,
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 64,
                            color: AppColors.danger,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            shell.fatalError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed:
                                () => cubit.initForm(
                                  forceReload: true,
                                  editOrderId: widget.editOrderId,
                                ),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Reintentar'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              if (shell.missingCatalogs) {
                return AdminLayout(
                  title: title,
                  showBackButton: true,
                  onBack: _handleBackButton,
                  showProfileButton: false,
                  showDrawerButton: false,
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 64,
                            color: AppColors.warning,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No se puede crear una orden de compra sin almacenes activos ni proveedores configurados.\nPor favor regístralos primero en las secciones correspondientes.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: _leave,
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('Volver al listado'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return AdminLayout(
                title: title,
                showBackButton: true,
                onBack: _handleBackButton,
                showProfileButton: false,
                showDrawerButton: false,
                body: BlocSelector<
                  PurchaseOrderFormCubit,
                  PurchaseOrderFormState,
                  bool
                >(
                  selector: (s) => s is PurchaseOrderFormLoaded && s.isSaving,
                  builder: (context, isSaving) {
                    return Stack(
                      children: [
                        AbsorbPointer(
                          absorbing: isSaving,
                          child: Column(
                            children: [
                              BlocSelector<
                                PurchaseOrderFormCubit,
                                PurchaseOrderFormState,
                                bool
                              >(
                                selector:
                                    (s) =>
                                        s is PurchaseOrderFormLoaded &&
                                        s.isBackgroundLoading,
                                builder: (context, isBgLoading) {
                                  if (!isBgLoading) {
                                    return const SizedBox.shrink();
                                  }
                                  return const LinearProgressIndicator(
                                    minHeight: 2.5,
                                    color: AppColors.primary,
                                    backgroundColor: Colors.transparent,
                                  );
                                },
                              ),
                              Expanded(
                                child: Form(
                                  key: _formKey,
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final isWide =
                                          constraints.maxWidth >= 900;

                                      if (isWide) {
                                        return Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              flex: 4,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  border: Border(
                                                    right: BorderSide(
                                                      color:
                                                          Colors.grey.shade200,
                                                    ),
                                                  ),
                                                ),
                                                child: SingleChildScrollView(
                                                  padding: const EdgeInsets.all(
                                                    24.0,
                                                  ),
                                                  child: _buildLeftColumn(
                                                    cubit,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 6,
                                              child: Column(
                                                children: [
                                                  Expanded(
                                                    child: SingleChildScrollView(
                                                      padding:
                                                          const EdgeInsets.all(
                                                            24.0,
                                                          ),
                                                      child:
                                                          _buildProductsSelector(
                                                            cubit,
                                                            isDesktop: true,
                                                          ),
                                                    ),
                                                  ),
                                                  _buildStickyBarSelector(
                                                    cubit,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      }

                                      return Column(
                                        children: [
                                          Expanded(
                                            child: SingleChildScrollView(
                                              padding: const EdgeInsets.all(
                                                16.0,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  _buildLeftColumn(cubit),
                                                  const SizedBox(height: 16),
                                                  _buildProductsSelector(
                                                    cubit,
                                                    isDesktop: false,
                                                  ),
                                                  const SizedBox(height: 24),
                                                ],
                                              ),
                                            ),
                                          ),
                                          _buildStickyBarSelector(cubit),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSaving)
                          Positioned.fill(
                            child: ColoredBox(
                              color: AppColors.surface.withValues(alpha: 0.72),
                              child: const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Guardando orden de compra...',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLeftColumn(PurchaseOrderFormCubit cubit) {
    return Column(
      children: [
        BlocBuilder<PurchaseOrderFormCubit, PurchaseOrderFormState>(
          buildWhen: (prev, curr) {
            if (prev is! PurchaseOrderFormLoaded ||
                curr is! PurchaseOrderFormLoaded) {
              return true;
            }
            return prev.suppliers != curr.suppliers ||
                prev.warehouses != curr.warehouses ||
                prev.selectedSupplierId != curr.selectedSupplierId ||
                prev.selectedWarehouseId != curr.selectedWarehouseId ||
                prev.dueDate != curr.dueDate;
          },
          builder: (context, state) {
            if (state is! PurchaseOrderFormLoaded) {
              return const SizedBox.shrink();
            }
            return POFormHeaderSection(
              suppliers: state.suppliers,
              warehouses: state.warehouses,
              selectedSupplierId: state.selectedSupplierId,
              selectedWarehouseId: state.selectedWarehouseId,
              dueDate: state.dueDate,
              onSupplierChanged: (v) => cubit.updateField(supplierId: v),
              onWarehouseChanged: (v) => cubit.updateField(warehouseId: v),
              onPickDueDate: () => _pickDueDate(context, state.dueDate),
              onClearDueDate: cubit.clearDueDate,
            );
          },
        ),
        const SizedBox(height: 24),
        BlocBuilder<PurchaseOrderFormCubit, PurchaseOrderFormState>(
          buildWhen: (prev, curr) {
            if (prev is! PurchaseOrderFormLoaded ||
                curr is! PurchaseOrderFormLoaded) {
              return true;
            }
            return prev.isEditing != curr.isEditing ||
                prev.paymentMode != curr.paymentMode ||
                prev.paymentStatus != curr.paymentStatus ||
                prev.selectedAccountId != curr.selectedAccountId ||
                prev.accounts != curr.accounts ||
                prev.activeShiftsByAccount != curr.activeShiftsByAccount ||
                prev.totalAmount != curr.totalAmount ||
                prev.currencyCode != curr.currencyCode ||
                prev.exchangeRate != curr.exchangeRate ||
                prev.creditWarningMessage != curr.creditWarningMessage;
          },
          builder: (context, state) {
            if (state is! PurchaseOrderFormLoaded) {
              return const SizedBox.shrink();
            }
            return POFormPaymentSection(
              isEditing: state.isEditing,
              paymentMode: state.paymentMode,
              paymentStatus: state.paymentStatus,
              selectedAccountId: state.selectedAccountId,
              accounts: state.accounts,
              activeShiftsByAccount: state.activeShiftsByAccount,
              totalAmount: state.totalAmount,
              currencyCode: state.currencyCode,
              exchangeRate: state.exchangeRate,
              creditWarningMessage: state.creditWarningMessage,
              onCurrencyChanged: cubit.setCurrency,
              onPaymentModeChanged: (v) {
                cubit.updateField(paymentMode: v);
                if (v == 'CRÉDITO') {
                  cubit.updateField(paymentStatus: 'PENDING', accountId: null);
                }
              },
              onPaymentStatusChanged:
                  (v) => cubit.updateField(paymentStatus: v),
              onAccountChanged: (v) => cubit.updateField(accountId: v),
            );
          },
        ),
        const SizedBox(height: 24),
        BlocBuilder<PurchaseOrderFormCubit, PurchaseOrderFormState>(
          buildWhen: (prev, curr) {
            if (prev is! PurchaseOrderFormLoaded ||
                curr is! PurchaseOrderFormLoaded) {
              return true;
            }
            return prev.documentType != curr.documentType ||
                prev.documentDate != curr.documentDate;
          },
          builder: (context, state) {
            if (state is! PurchaseOrderFormLoaded) {
              return const SizedBox.shrink();
            }
            return POFormDocumentSection(
              documentType: state.documentType,
              documentNumberCtrl: _documentNumberCtrl,
              documentDate: state.documentDate,
              notesCtrl: _notesCtrl,
              onDocumentTypeChanged: (v) => cubit.updateField(documentType: v),
              onPickDocumentDate:
                  () => _pickDocumentDate(context, state.documentDate),
              onClearDocumentDate: cubit.clearDocumentDate,
            );
          },
        ),
      ],
    );
  }

  Widget _buildProductsSelector(
    PurchaseOrderFormCubit cubit, {
    required bool isDesktop,
  }) {
    return BlocBuilder<PurchaseOrderFormCubit, PurchaseOrderFormState>(
      buildWhen: (prev, curr) {
        if (prev is! PurchaseOrderFormLoaded ||
            curr is! PurchaseOrderFormLoaded) {
          return true;
        }
        return prev.items != curr.items ||
            prev.isEditing != curr.isEditing ||
            prev.currencyCode != curr.currencyCode ||
            prev.exchangeRate != curr.exchangeRate;
      },
      builder: (context, state) {
        if (state is! PurchaseOrderFormLoaded) {
          return const SizedBox.shrink();
        }
        return RepaintBoundary(
          child: POFormProductsSection(
            items: state.items,
            isDesktop: isDesktop,
            isEditing: state.isEditing,
            currencyCode: state.currencyCode,
            exchangeRate: state.exchangeRate,
            onRemoveItem: (index) {
              final item = state.items[index];
              cubit.removeItem(item.productId, item.variantId);
            },
            onUpdateQuantity: (index, quantity) {
              final item = state.items[index];
              cubit.updateItemQuantity(
                item.productId,
                item.variantId,
                quantity,
              );
            },
            onUpdateCost: (index, cost) {
              final item = state.items[index];
              cubit.updateItemCost(item.productId, item.variantId, cost);
            },
            onAddNewRow: () => _showAddProductSheet(context),
            onScanBarcode: () => _scanAndAddProduct(context),
            onClearDraft: _handleClearDraft,
          ),
        );
      },
    );
  }

  Widget _buildStickyBarSelector(PurchaseOrderFormCubit cubit) {
    return BlocBuilder<PurchaseOrderFormCubit, PurchaseOrderFormState>(
      buildWhen: (prev, curr) {
        if (prev is! PurchaseOrderFormLoaded ||
            curr is! PurchaseOrderFormLoaded) {
          return true;
        }
        return prev.isEditing != curr.isEditing ||
            prev.isSaving != curr.isSaving ||
            prev.isValid != curr.isValid;
      },
      builder: (context, state) {
        if (state is! PurchaseOrderFormLoaded) {
          return const SizedBox.shrink();
        }
        return POFormStickySaveBar(
          isEditing: state.isEditing,
          isSaving: state.isSaving,
          isValid: state.isValid,
          onSave: _handleSave,
        );
      },
    );
  }
}
