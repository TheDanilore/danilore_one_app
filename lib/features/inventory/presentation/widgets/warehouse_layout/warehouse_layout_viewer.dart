import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_layout_config.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/warehouse_layout/procedural/warehouse_spatial_index.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/warehouse_layout/warehouse_procedural_painter.dart';

part 'warehouse_layout_viewer_hud.dart';

/// Visor Interactivo y Editor Drag & Drop del Gemelo Digital con soporte completo Desktop (Mouse) y Móvil (Touch).
class WarehouseLayoutViewer extends StatefulWidget {
  final WarehouseLayoutConfig layout;
  final WarehouseZone? selectedZone;
  final ValueChanged<WarehouseZone?>? onZoneSelected;
  final ValueChanged<WarehouseLayoutConfig>? onLayoutChanged;
  final VoidCallback? onOpenEditor;
  final bool showControls;

  const WarehouseLayoutViewer({
    super.key,
    required this.layout,
    this.selectedZone,
    this.onZoneSelected,
    this.onLayoutChanged,
    this.onOpenEditor,
    this.showControls = true,
  });

  @override
  State<WarehouseLayoutViewer> createState() => _WarehouseLayoutViewerState();
}

class _WarehouseLayoutViewerState extends State<WarehouseLayoutViewer> {
  final TransformationController _transformController =
      TransformationController();
  WarehouseViewMode _viewMode = WarehouseViewMode.isometric25D;
  WarehouseZone? _selectedZone;
  WarehouseZone? _hoveredZone;

  // Estado de Arrastre Desktop (Mouse) y Móvil (Touch)
  bool _isEditDragMode = true;
  bool _isDraggingZone = false;
  WarehouseZone? _draggingZone;
  Offset? _dragStartMeterPos;
  Offset? _initialZonePos;
  Offset? _pointerDownPosition;
  bool _hasDragged = false;

  static const double _meterScale = 28.0;
  static const double _gridSnapStep = 0.5; // Ajuste magnético cada medio metro

  void _applyHudState(VoidCallback fn) => setState(fn);

  @override
  void initState() {
    super.initState();
    _selectedZone = widget.selectedZone;
  }

  @override
  void didUpdateWidget(covariant WarehouseLayoutViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedZone != oldWidget.selectedZone) {
      _selectedZone = widget.selectedZone;
    }
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _resetTransform() {
    _transformController.value = Matrix4.identity();
  }

  void _zoomIn() {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    if (currentScale < 3.0) {
      final matrix = _transformController.value.clone();
      matrix.scaleByDouble(1.25, 1.25, 1.0, 1.0);
      _transformController.value = matrix;
    }
  }

  void _zoomOut() {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    if (currentScale > 0.4) {
      final matrix = _transformController.value.clone();
      matrix.scaleByDouble(0.8, 0.8, 1.0, 1.0);
      _transformController.value = matrix;
    }
  }

  // ===========================================================================
  // CONVERSIÓN DE COORDENADAS PANTALLA <-> METROS DEL LOCAL
  // ===========================================================================
  Offset _screenToMeter(Offset localPos, Size canvasSize) {
    final dim = widget.layout.dimensions;

    if (_viewMode == WarehouseViewMode.topDown2D) {
      final totalW = dim.widthMeters * _meterScale;
      final totalL = dim.lengthMeters * _meterScale;
      final originX = (canvasSize.width - totalW) / 2;
      final originY = (canvasSize.height - totalL) / 2;
      final mx = (localPos.dx - originX) / _meterScale;
      final my = (localPos.dy - originY) / _meterScale;
      return Offset(mx, my);
    } else {
      const scale = _meterScale * 0.88;
      final origin = Offset(canvasSize.width / 2, canvasSize.height / 3.4);
      final relPos = localPos - origin;

      final u = relPos.dx / (WarehouseProceduralPainter.cos30 * scale);
      final v = relPos.dy / (WarehouseProceduralPainter.sin30 * scale);
      final mx = (u + v) / 2;
      final my = (v - u) / 2;
      return Offset(mx, my);
    }
  }

  // ===========================================================================
  // GESTIÓN DE POINTER DIRECTO (SOLUCIÓN NATIVA PARA MOUSE EN DESKTOP)
  // ===========================================================================
  void _handlePointerDown(PointerDownEvent event, Size canvasSize) {
    // Solo botón izquierdo del ratón (buttons == 1) o touch primario
    if (event.buttons != 1 && event.buttons != 0) return;

    final localPos = MatrixUtils.transformPoint(
      Matrix4.inverted(_transformController.value),
      event.localPosition,
    );

    final hit = WarehouseSpatialIndex.findZoneAt(
      localPosition: localPos,
      size: canvasSize,
      layout: widget.layout,
      viewMode: _viewMode,
      meterScale: _meterScale,
    );
    _pointerDownPosition = event.localPosition;
    _hasDragged = false;

    if (hit != null && _isEditDragMode) {
      setState(() {
        _isDraggingZone = true;
        _selectedZone = hit;
        _draggingZone = hit;
        _dragStartMeterPos = _screenToMeter(localPos, canvasSize);
        _initialZonePos = Offset(hit.x, hit.y);
      });
      widget.onZoneSelected?.call(hit);
      HapticFeedback.selectionClick();
    } else {
      if (hit != _selectedZone) {
        setState(() {
          _selectedZone = hit;
        });
        widget.onZoneSelected?.call(hit);
      }
    }
  }

  void _handlePointerMove(PointerMoveEvent event, Size canvasSize) {
    if (!_isDraggingZone ||
        _draggingZone == null ||
        _dragStartMeterPos == null ||
        _initialZonePos == null) {
      return;
    }

    if (_pointerDownPosition != null &&
        (event.localPosition - _pointerDownPosition!).distance > 4) {
      _hasDragged = true;
    }

    final localPos = MatrixUtils.transformPoint(
      Matrix4.inverted(_transformController.value),
      event.localPosition,
    );

    final currentMeter = _screenToMeter(localPos, canvasSize);
    final delta = currentMeter - _dragStartMeterPos!;

    double newX = _initialZonePos!.dx + delta.dx;
    double newY = _initialZonePos!.dy + delta.dy;

    // Snapping magnético a saltos de 0.5m
    newX = (newX / _gridSnapStep).round() * _gridSnapStep;
    newY = (newY / _gridSnapStep).round() * _gridSnapStep;

    final maxW = (widget.layout.dimensions.widthMeters - _draggingZone!.width)
        .clamp(0.0, widget.layout.dimensions.widthMeters);
    final maxL = (widget.layout.dimensions.lengthMeters - _draggingZone!.length)
        .clamp(0.0, widget.layout.dimensions.lengthMeters);

    newX = newX.clamp(0.0, maxW);
    newY = newY.clamp(0.0, maxL);

    if (newX != _draggingZone!.x || newY != _draggingZone!.y) {
      final updatedZone = _draggingZone!.copyWith(x: newX, y: newY);
      _updateZoneInLayout(updatedZone);
      _draggingZone = updatedZone;
    }
  }

  void _handlePointerUp(PointerEvent event) {
    if (_isDraggingZone) {
      setState(() {
        _isDraggingZone = false;
        _draggingZone = null;
        _dragStartMeterPos = null;
        _initialZonePos = null;
        _pointerDownPosition = null;
      });
      if (_hasDragged) {
        HapticFeedback.lightImpact();
      }
    }
  }

  void _updateZoneInLayout(WarehouseZone updatedZone) {
    final zones = List<WarehouseZone>.from(widget.layout.zones);
    final idx = zones.indexWhere((z) => z.id == updatedZone.id);
    if (idx != -1) {
      zones[idx] = updatedZone;
      final newConfig = widget.layout.copyWith(zones: zones);
      setState(() {
        _selectedZone = updatedZone;
      });
      widget.onLayoutChanged?.call(newConfig);
    }
  }

  // ===========================================================================
  // ACCIONES RÁPIDAS SOBRE MÓDULOS (ROTAR, DUPLICAR, ELIMINAR, NUDGE)
  // ===========================================================================
  void _nudgeZone(WarehouseZone zone, double dx, double dy) {
    final maxW = (widget.layout.dimensions.widthMeters - zone.width).clamp(
      0.0,
      widget.layout.dimensions.widthMeters,
    );
    final maxL = (widget.layout.dimensions.lengthMeters - zone.length).clamp(
      0.0,
      widget.layout.dimensions.lengthMeters,
    );

    final newX = (zone.x + dx).clamp(0.0, maxW);
    final newY = (zone.y + dy).clamp(0.0, maxL);

    final updated = zone.copyWith(x: newX, y: newY);
    _updateZoneInLayout(updated);
    HapticFeedback.selectionClick();
  }

  void _rotateZone(WarehouseZone zone) {
    final newW = zone.length;
    final newL = zone.width;

    final maxW = (widget.layout.dimensions.widthMeters - newW).clamp(
      0.0,
      widget.layout.dimensions.widthMeters,
    );
    final maxL = (widget.layout.dimensions.lengthMeters - newL).clamp(
      0.0,
      widget.layout.dimensions.lengthMeters,
    );

    final rotated = zone.copyWith(
      width: newW,
      length: newL,
      x: zone.x.clamp(0.0, maxW),
      y: zone.y.clamp(0.0, maxL),
    );

    _updateZoneInLayout(rotated);
    HapticFeedback.mediumImpact();
  }

  void _duplicateZone(WarehouseZone zone) {
    final nextX = (zone.x + zone.width + 0.5).clamp(
      0.0,
      (widget.layout.dimensions.widthMeters - zone.width).clamp(
        0.0,
        widget.layout.dimensions.widthMeters,
      ),
    );

    final clone = zone.copyWith(
      id: 'zone_${DateTime.now().microsecondsSinceEpoch}',
      name: '${zone.name} (Copia)',
      x: nextX,
      y: zone.y,
    );

    final zones = List<WarehouseZone>.from(widget.layout.zones)..add(clone);
    final newConfig = widget.layout.copyWith(zones: zones);
    setState(() {
      _selectedZone = clone;
    });
    widget.onLayoutChanged?.call(newConfig);
    HapticFeedback.mediumImpact();
  }

  void _deleteZone(WarehouseZone zone) {
    final zones = List<WarehouseZone>.from(widget.layout.zones)
      ..removeWhere((z) => z.id == zone.id);
    final newConfig = widget.layout.copyWith(zones: zones);
    setState(() {
      _selectedZone = null;
    });
    widget.onLayoutChanged?.call(newConfig);
    widget.onZoneSelected?.call(null);
    HapticFeedback.heavyImpact();
  }

  void _showAddModuleSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.add_circle_outline_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Añadir Módulo a la Tienda',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildAddOption(
                  icon: Icons.storefront_rounded,
                  color: const Color(0xFFF59E0B),
                  title: 'Mostrador de Vidrio / Vitrina',
                  subtitle:
                      'Vitrinas de atención con tapa de madera y exhibición',
                  onTap:
                      () => _createZone(
                        'glass_counter',
                        'Mostrador',
                        'MOSTRADOR',
                        4.0,
                        1.2,
                        1.1,
                        0xFFF59E0B,
                      ),
                ),
                _buildAddOption(
                  icon: Icons.inventory_2_rounded,
                  color: const Color(0xFF059669),
                  title: 'Estante de Insumos (Pared)',
                  subtitle:
                      'Estantería para frascos de pomo, sobres y foliares',
                  onTap:
                      () => _createZone(
                        'wall_shelf',
                        'Estante Pomos',
                        'EST-P',
                        3.0,
                        0.9,
                        2.6,
                        0xFF059669,
                        levels: 4,
                      ),
                ),
                _buildAddOption(
                  icon: Icons.grass_rounded,
                  color: const Color(0xFFB45309),
                  title: 'Palet de Fertilizantes en Suelo',
                  subtitle: 'Tarima con sacos apilados (UREA, NPK) y bidones',
                  onTap:
                      () => _createZone(
                        'floor_fertilizer',
                        'Abonos en Suelo',
                        'ABONOS',
                        3.0,
                        2.5,
                        0.65,
                        0xFFB45309,
                      ),
                ),
                _buildAddOption(
                  icon: Icons.computer_rounded,
                  color: const Color(0xFF2563EB),
                  title: 'Caja / Computadora Vendedor',
                  subtitle: 'Escritorio POS con monitor y terminal de cobro',
                  onTap:
                      () => _createZone(
                        'checkout',
                        'Caja POS',
                        'CAJA-PC',
                        2.6,
                        1.4,
                        1.0,
                        0xFF2563EB,
                      ),
                ),
                _buildAddOption(
                  icon: Icons.door_front_door_rounded,
                  color: const Color(0xFFEF4444),
                  title: 'Puerta Principal de Acceso',
                  subtitle:
                      'Acceso de clientes con puerta entreabierta y felpudo',
                  onTap:
                      () => _createZone(
                        'door',
                        'Puerta Entrada',
                        'ENTRADA',
                        2.4,
                        0.6,
                        2.4,
                        0xFFEF4444,
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAddOption({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
      ),
      onTap: () {
        Navigator.of(context).pop();
        onTap();
      },
    );
  }

  void _createZone(
    String type,
    String name,
    String codePrefix,
    double w,
    double l,
    double h,
    int colorValue, {
    int levels = 1,
  }) {
    final count = widget.layout.zones.where((z) => z.type == type).length + 1;
    final newZone = WarehouseZone(
      id: 'zone_${DateTime.now().microsecondsSinceEpoch}',
      name: '$name $count',
      type: type,
      code: '$codePrefix-$count',
      x: 2.0,
      y: 2.0,
      width: w,
      length: l,
      height: h,
      levels: levels,
      colorValue: colorValue,
    );

    final zones = List<WarehouseZone>.from(widget.layout.zones)..add(newZone);
    final newConfig = widget.layout.copyWith(zones: zones);
    setState(() {
      _selectedZone = newZone;
    });
    widget.onLayoutChanged?.call(newConfig);
    widget.onZoneSelected?.call(newZone);
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasW =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 1000.0;
        final canvasH =
            constraints.maxHeight.isFinite ? constraints.maxHeight : 700.0;
        final canvasSize = Size(canvasW, canvasH);

        return Stack(
          children: [
            // 1. LIENZO INTERACTIVO CON MOUSE REGION Y LISTENER
            MouseRegion(
              cursor:
                  _isDraggingZone
                      ? SystemMouseCursors.grabbing
                      : (_hoveredZone != null
                          ? SystemMouseCursors.grab
                          : SystemMouseCursors.basic),
              onHover: (event) {
                final localPos = MatrixUtils.transformPoint(
                  Matrix4.inverted(_transformController.value),
                  event.localPosition,
                );
                final hit = WarehouseSpatialIndex.findZoneAt(
                  localPosition: localPos,
                  size: canvasSize,
                  layout: widget.layout,
                  viewMode: _viewMode,
                  meterScale: _meterScale,
                );
                if (hit?.id != _hoveredZone?.id) {
                  setState(() => _hoveredZone = hit);
                }
              },
              child: Listener(
                onPointerDown: (event) => _handlePointerDown(event, canvasSize),
                onPointerMove: (event) => _handlePointerMove(event, canvasSize),
                onPointerUp: _handlePointerUp,
                onPointerCancel: _handlePointerUp,
                child: InteractiveViewer(
                  transformationController: _transformController,
                  minScale: 0.35,
                  maxScale: 3.5,
                  boundaryMargin: const EdgeInsets.all(400),
                  constrained: true,
                  panEnabled: !_isDraggingZone,
                  child: CustomPaint(
                    size: canvasSize,
                    painter: WarehouseProceduralPainter(
                      layout: widget.layout,
                      viewMode: _viewMode,
                      selectedZone: _selectedZone,
                      isDarkMode: isDark,
                      meterScale: _meterScale,
                    ),
                  ),
                ),
              ),
            ),

            // 2. BARRA DE HERRAMIENTAS FLOTANTE SUPERIOR
            if (widget.showControls)
              Positioned(
                top: 16,
                right: 16,
                child: _buildTopControlBar(isDark),
              ),

            // 3. LEYENDA TÉCNICA FLOTANTE INFERIOR IZQUIERDA
            if (widget.showControls)
              Positioned(bottom: 16, left: 16, child: _buildLegendCard(isDark)),

            // 4. BOTÓN FLOTANTE: "+ AÑADIR MÓDULO" (CENTRO INFERIOR)
            if (widget.showControls)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: FloatingActionButton.extended(
                    onPressed: _showAddModuleSheet,
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    elevation: 4,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Añadir Módulo',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),

            // 5. TARJETA INSPECTORA Y CINTA DE ACCIONES (INFERIOR DERECHA)
            if (_selectedZone != null)
              Positioned(
                bottom: 16,
                right: 16,
                child: _buildZoneInspectorCard(_selectedZone!, isDark),
              ),
          ],
        );
      },
    );
  }
}
