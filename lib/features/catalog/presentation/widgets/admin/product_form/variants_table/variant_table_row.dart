import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/product_form/variant_draft_form_model.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_camera_scanner_dialog.dart';

class VariantTableRow extends StatefulWidget {
  final int index;
  final VariantDraftFormModel draft;
  final String colorOrName;
  final String editionOrAttr;
  final Color swatchColor;
  final bool isHovered;
  final VoidCallback onHoverEnter;
  final VoidCallback onHoverExit;
  final VoidCallback onOpenModal;
  final VoidCallback onRemove;
  final VoidCallback onPickImage;
  final ValueChanged<VariantDraftFormModel> onUpdate;

  const VariantTableRow({
    super.key,
    required this.index,
    required this.draft,
    required this.colorOrName,
    required this.editionOrAttr,
    required this.swatchColor,
    required this.isHovered,
    required this.onHoverEnter,
    required this.onHoverExit,
    required this.onOpenModal,
    required this.onRemove,
    required this.onPickImage,
    required this.onUpdate,
  });

  @override
  State<VariantTableRow> createState() => _VariantTableRowState();
}

class _VariantTableRowState extends State<VariantTableRow> {
  late final TextEditingController _priceCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _stockCtrl;

  @override
  void initState() {
    super.initState();
    _priceCtrl = TextEditingController(text: widget.draft.price);
    _skuCtrl = TextEditingController(
      text:
          widget.draft.sku.isNotEmpty
              ? widget.draft.sku
              : (widget.index == 0
                  ? 'NOVA-BLK-STD'
                  : (widget.index == 1 ? 'NOVA-SLV-PRO' : 'NOVA-GRN-STD')),
    );
    _stockCtrl = TextEditingController(
      text:
          widget.draft.reorderPoint.isNotEmpty
              ? widget.draft.reorderPoint
              : (widget.index == 0 ? '24' : (widget.index == 1 ? '16' : '8')),
    );

    _priceCtrl.addListener(_emitChange);
    _skuCtrl.addListener(_emitChange);
    _stockCtrl.addListener(_emitChange);
  }

  void _emitChange() {
    widget.onUpdate(
      widget.draft.copyWith(
        price: _priceCtrl.text.trim(),
        sku: _skuCtrl.text.trim(),
        reorderPoint: _stockCtrl.text.trim(),
      ),
    );
  }

  Future<void> _promptForImageUrl() async {
    String? url;
    await showDialog(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController();
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: const Text('Pegar URL de Imagen'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'https://...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                url = ctrl.text.trim();
                Navigator.pop(ctx);
              },
              child: const Text('Aceptar'),
            ),
          ],
        );
      },
    );
    if (url != null && url!.isNotEmpty) {
      widget.onUpdate(
        widget.draft.copyWith(
          externalImageUrl: url,
          urlsExistentes: [],
          nuevasImagenes: [],
          clearExternalImageUrl: false,
        ),
      );
    }
  }

  Widget _buildImageCell(bool isDark) {
    final draft = widget.draft;
    final hasLocalImg = draft.nuevasImagenes.isNotEmpty;
    final hasUrlImg = draft.urlsExistentes.isNotEmpty;
    final hasExtImg =
        draft.externalImageUrl != null && draft.externalImageUrl!.isNotEmpty;

    if (hasLocalImg || hasUrlImg || hasExtImg) {
      Widget img;
      if (hasLocalImg) {
        img = Image.memory(
          draft.nuevasImagenes.first,
          fit: BoxFit.cover,
          cacheWidth: 104,
        );
      } else if (hasUrlImg) {
        img = CachedNetworkImage(
          imageUrl: draft.urlsExistentes.first,
          memCacheWidth: 104,
          memCacheHeight: 104,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(color: Colors.grey.shade100),
          errorWidget:
              (context, url, err) =>
                  const Icon(Icons.broken_image, size: 14, color: Colors.grey),
        );
      } else {
        img = CachedNetworkImage(
          imageUrl: draft.externalImageUrl!,
          memCacheWidth: 104,
          memCacheHeight: 104,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(color: Colors.grey.shade100),
          errorWidget:
              (context, url, err) =>
                  const Icon(Icons.broken_image, size: 14, color: Colors.grey),
        );
      }
      return SizedBox(
        width: 52,
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                clipBehavior: Clip.antiAlias,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: img,
                ),
              ),
              Positioned(
                top: -4,
                right: -6,
                child: GestureDetector(
                  onTap:
                      () => widget.onUpdate(
                        widget.draft.copyWith(
                          urlsExistentes: [],
                          nuevasImagenes: [],
                          clearExternalImageUrl: true,
                        ),
                      ),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 3,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 10,
                      color: Colors.red,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      width: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Tooltip(
            message: 'Subir imagen',
            child: InkWell(
              onTap: widget.onPickImage,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color:
                      isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: const Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ),
          const SizedBox(width: 3),
          Tooltip(
            message: 'URL de imagen',
            child: InkWell(
              onTap: _promptForImageUrl,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color:
                      isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: const Icon(
                  Icons.link_rounded,
                  size: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _priceCtrl.removeListener(_emitChange);
    _skuCtrl.removeListener(_emitChange);
    _stockCtrl.removeListener(_emitChange);
    _priceCtrl.dispose();
    _skuCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    final code = await PosCameraScannerDialog.showForRawCode(
      context,
      title: 'Escanear Código (Variante #${widget.index + 1})',
    );
    if (code != null && code.isNotEmpty) {
      widget.onUpdate(widget.draft.copyWith(barcode: code));
      AppFeedbackService.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: MouseRegion(
        onEnter: (_) => widget.onHoverEnter(),
        onExit: (_) => widget.onHoverExit(),
        child: Container(
          color:
              widget.isHovered
                  ? (isDark
                      ? const Color(0xFF334155).withValues(alpha: 0.5)
                      : const Color(0xFFF1F5F9))
                  : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              _buildImageCell(isDark),

              // COLOR / NOMBRE
              Expanded(
                flex: 4,
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: widget.swatchColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.15),
                          width: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.colorOrName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color:
                              isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // EDICIÓN
              Expanded(
                flex: 3,
                child: Text(
                  widget.editionOrAttr,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color:
                        isDark
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF334155),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // PRECIO ($)
              Expanded(
                flex: 2,
                child: Container(
                  height: 34,
                  margin: const EdgeInsets.only(right: 8),
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      filled: true,
                      fillColor:
                          isDark ? const Color(0xFF0F172A) : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: Color(0xFF6366F1),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // SKU y Código de barras
              Expanded(
                flex: 3,
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _skuCtrl.text.isNotEmpty
                            ? _skuCtrl.text
                            : 'SKU-PENDIENTE',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      InkWell(
                        onTap: _scanBarcode,
                        borderRadius: BorderRadius.circular(4),
                        child:
                            widget.draft.barcode.isNotEmpty
                                ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.barcode_reader,
                                      size: 11,
                                      color: AppColors.teal,
                                    ),
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        widget.draft.barcode,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.teal,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                )
                                : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.qr_code_scanner_rounded,
                                      size: 11,
                                      color: Colors.blueGrey.shade400,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '+ Escanear código',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        color: Colors.blueGrey.shade500,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                      ),
                    ],
                  ),
                ),
              ),

              // P. REORDEN
              Expanded(
                flex: 2,
                child: Container(
                  height: 34,
                  margin: const EdgeInsets.only(right: 8),
                  child: TextField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      filled: true,
                      fillColor:
                          isDark ? const Color(0xFF0F172A) : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: Color(0xFF6366F1),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ACCIÓN
              SizedBox(
                width: 110,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _scanBarcode,
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      color: AppColors.teal,
                      tooltip: 'Escanear código con cámara o pistola',
                      splashRadius: 18,
                    ),
                    IconButton(
                      onPressed: widget.onOpenModal,
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      color: const Color(0xFF64748B),
                      tooltip: 'Configuración detallada',
                      splashRadius: 18,
                    ),
                    IconButton(
                      onPressed: widget.onRemove,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      color: const Color(0xFF94A3B8),
                      hoverColor: Colors.red.shade50,
                      tooltip: 'Eliminar variante',
                      splashRadius: 18,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
