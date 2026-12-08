part of 'warehouse_layout_viewer.dart';

extension _WarehouseLayoutViewerHud on _WarehouseLayoutViewerState {
  Widget _buildTopControlBar(bool isDark) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 600;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 6 : 8, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xE61E293B) : const Color(0xF2FFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0x3394A3B8) : const Color(0x1F000000),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<WarehouseViewMode>(
              segments: [
                ButtonSegment(
                  value: WarehouseViewMode.isometric25D,
                  icon: const Icon(Icons.view_in_ar_rounded, size: 15),
                  label: Text(
                    isCompact ? '3D' : '3D Maqueta',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ButtonSegment(
                  value: WarehouseViewMode.topDown2D,
                  icon: const Icon(Icons.grid_on_rounded, size: 15),
                  label: Text(
                    isCompact ? '2D' : '2D Plano',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              selected: {_viewMode},
              onSelectionChanged: (newSelection) {
                _applyHudState(() {
                  _viewMode = newSelection.first;
                });
              },
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: AppColors.primary,
                selectedForegroundColor: Colors.white,
                foregroundColor:
                    isDark ? const Color(0xFFE2E8F0) : AppColors.textPrimary,
                backgroundColor:
                    isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(width: 6),
            const SizedBox(height: 20, child: VerticalDivider(width: 1)),
            const SizedBox(width: 2),

            // Toggle de Modo Arrastre
            IconButton(
              icon: Icon(
                _isEditDragMode
                    ? Icons.pan_tool_rounded
                    : Icons.lock_outline_rounded,
                size: 18,
                color: _isEditDragMode ? const Color(0xFF059669) : Colors.grey,
              ),
              tooltip:
                  _isEditDragMode
                      ? 'Arrastre Activo (Toca y mueve)'
                      : 'Arrastre Bloqueado',
              onPressed: () {
                _applyHudState(() {
                  _isEditDragMode = !_isEditDragMode;
                });
                HapticFeedback.selectionClick();
              },
              visualDensity: VisualDensity.compact,
            ),

            // Zoom In
            IconButton(
              icon: const Icon(Icons.zoom_in_rounded, size: 19),
              tooltip: 'Acercar',
              color: isDark ? Colors.white : AppColors.textPrimary,
              onPressed: _zoomIn,
              visualDensity: VisualDensity.compact,
            ),
            // Zoom Out
            IconButton(
              icon: const Icon(Icons.zoom_out_rounded, size: 19),
              tooltip: 'Alejar',
              color: isDark ? Colors.white : AppColors.textPrimary,
              onPressed: _zoomOut,
              visualDensity: VisualDensity.compact,
            ),
            // Centrar
            IconButton(
              icon: const Icon(Icons.center_focus_strong_rounded, size: 19),
              tooltip: 'Centrar Vista',
              color: isDark ? Colors.white : AppColors.textPrimary,
              onPressed: _resetTransform,
              visualDensity: VisualDensity.compact,
            ),

            // Botón Generador Procedural
            if (widget.onOpenEditor != null) ...[
              const SizedBox(width: 2),
              const SizedBox(height: 20, child: VerticalDivider(width: 1)),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: widget.onOpenEditor,
                icon: const Icon(
                  Icons.tune_rounded,
                  size: 15,
                  color: Colors.white,
                ),
                label: Text(
                  isCompact ? 'Generador' : 'Generador Layout',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLegendCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xE61E293B) : const Color(0xF2FFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0x3394A3B8) : const Color(0x1F000000),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.architecture_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                '${widget.layout.dimensions.widthMeters.toStringAsFixed(1)}m × ${widget.layout.dimensions.lengthMeters.toStringAsFixed(1)}m (${widget.layout.dimensions.areaSquareMeters.toStringAsFixed(0)} m²)',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _buildLegendDot(const Color(0xFF059669), 'Pomos / Sobres'),
              _buildLegendDot(const Color(0xFFF59E0B), 'Mostrador Vidrio'),
              _buildLegendDot(const Color(0xFFB45309), 'Abonos Suelo'),
              _buildLegendDot(const Color(0xFF2563EB), 'Caja / PC'),
              _buildLegendDot(const Color(0xFFEF4444), 'Acceso'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }

  Widget _buildZoneInspectorCard(WarehouseZone zone, bool isDark) {
    final color = Color(zone.colorValue ?? 0xFF3B82F6);

    return Container(
      width: 320,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xF01E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 6,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(_getZoneIcon(zone.type), color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      zone.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${zone.code ?? zone.type.toUpperCase()} • (${zone.x.toStringAsFixed(1)}m, ${zone.y.toStringAsFixed(1)}m)',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 16),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  _applyHudState(() => _selectedZone = null);
                  widget.onZoneSelected?.call(null);
                },
              ),
            ],
          ),
          const Divider(height: 12),

          // Pad direccional de movimiento fino (+-0.5m)
          Row(
            children: [
              const Text(
                'Mover:',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                tooltip: 'Mover Izquierda (-0.5m)',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                onPressed: () => _nudgeZone(zone, -0.5, 0),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                tooltip: 'Mover Arriba (-0.5m)',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                onPressed: () => _nudgeZone(zone, 0, -0.5),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_downward_rounded, size: 16),
                tooltip: 'Mover Abajo (+0.5m)',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                onPressed: () => _nudgeZone(zone, 0, 0.5),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                tooltip: 'Mover Derecha (+0.5m)',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                onPressed: () => _nudgeZone(zone, 0.5, 0),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Botones de acción rápida: Rotar 90°, Duplicar, Eliminar
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _rotateZone(zone),
                  icon: const Icon(Icons.rotate_right_rounded, size: 15),
                  label: const Text(
                    'Girar 90°',
                    style: TextStyle(fontSize: 11),
                  ),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              OutlinedButton(
                onPressed: () => _duplicateZone(zone),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                ),
                child: const Icon(Icons.content_copy_rounded, size: 15),
              ),
              const SizedBox(width: 6),
              OutlinedButton(
                onPressed: () => _deleteZone(zone),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                ),
                child: const Icon(Icons.delete_outline_rounded, size: 15),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInspectorMetric(
                'Dimensiones',
                '${zone.width.toStringAsFixed(1)}m × ${zone.length.toStringAsFixed(1)}m',
              ),
              _buildInspectorMetric(
                'Altura',
                '${zone.height.toStringAsFixed(1)}m',
              ),
              if (zone.isRack || zone.isGondola)
                _buildInspectorMetric('Niveles', '${zone.levels}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInspectorMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        Text(
          value,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  IconData _getZoneIcon(String type) {
    switch (type) {
      case 'checkout':
        return Icons.point_of_sale_rounded;
      case 'glass_counter':
      case 'counter':
        return Icons.storefront_rounded;
      case 'wall_shelf':
        return Icons.shelves;
      case 'floor_fertilizer':
      case 'pallet_area':
        return Icons.grass_rounded;
      case 'door':
        return Icons.door_front_door_rounded;
      case 'gondola':
        return Icons.store_rounded;
      case 'industrial_rack':
        return Icons.inventory_2_rounded;
      default:
        return Icons.layers_rounded;
    }
  }
}
