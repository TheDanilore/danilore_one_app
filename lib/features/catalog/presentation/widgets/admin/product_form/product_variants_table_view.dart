import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/product_form/product_form_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/product_form/product_form_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/product_form/variant_draft_form_model.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/product_form/variant_draft_card.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/product_form/variants_table/variant_table_row.dart';

class ProductVariantsTableView extends StatefulWidget {
  const ProductVariantsTableView({super.key});

  @override
  State<ProductVariantsTableView> createState() =>
      _ProductVariantsTableViewState();
}

class _ProductVariantsTableViewState extends State<ProductVariantsTableView> {
  int? _hoveredIndex;

  Color _resolveColorSwatch(String name, int index) {
    final lower = name.toLowerCase();
    if (lower.contains('negro') ||
        lower.contains('black') ||
        lower.contains('oscuro')) {
      return const Color(0xFF1E293B);
    }
    if (lower.contains('blanco') || lower.contains('white')) {
      return const Color(0xFFF1F5F9);
    }
    if (lower.contains('plata') ||
        lower.contains('silver') ||
        lower.contains('gris')) {
      return const Color(0xFFCBD5E1);
    }
    if (lower.contains('verde') ||
        lower.contains('green') ||
        lower.contains('titanio')) {
      return const Color(0xFF064E3B);
    }
    if (lower.contains('azul') || lower.contains('blue')) {
      return const Color(0xFF1D4ED8);
    }
    if (lower.contains('rojo') || lower.contains('red')) {
      return const Color(0xFFDC2626);
    }
    if (lower.contains('oro') ||
        lower.contains('gold') ||
        lower.contains('amarillo')) {
      return const Color(0xFFEAB308);
    }

    final palette = [
      const Color(0xFF0F172A),
      const Color(0xFF94A3B8),
      const Color(0xFF047857),
      const Color(0xFF2563EB),
      const Color(0xFF7C3AED),
      const Color(0xFFD97706),
    ];
    return palette[index % palette.length];
  }

  void _openFullVariantModal(
    BuildContext context,
    ProductFormCubit cubit,
    int index,
    VariantDraftFormModel draft,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ajustes Avanzados: Variante #${index + 1}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: SingleChildScrollView(
                      child: VariantDraftCard(
                        index: index,
                        draft: draft,
                        isExpanded: true,
                        onRemove: () {
                          Navigator.pop(ctx);
                          cubit.removeVariantDraft(index);
                        },
                        onDuplicate: () {
                          Navigator.pop(ctx);
                          cubit.duplicateVariantDraft(index);
                        },
                        onPickImage: () => cubit.pickVariantImage(index),
                        onActiveChanged: (val) {
                          cubit.updateVariantDraft(
                            index,
                            draft.copyWith(isActive: val),
                            syncState: true,
                          );
                        },
                        onUpdate: (updatedDraft, {syncState = false}) {
                          cubit.updateVariantDraft(
                            index,
                            updatedDraft,
                            syncState: syncState,
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                      ),
                      child: const Text('Listo'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductFormCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<ProductFormCubit, ProductFormState>(
      buildWhen: (p, c) => p.variantDrafts != c.variantDrafts,
      builder: (context, state) {
        final variants = state.variantDrafts;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header con botón "+ Agregar Variante" según Imagen 4
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'VARIANTES DE PRODUCTO',
                          style: TextStyle(
                            fontSize: 13,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w800,
                            color:
                                isDark
                                    ? const Color(0xFFE2E8F0)
                                    : const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Este producto tiene múltiples opciones como color o versión de diadema.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color:
                                isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Botón "+ Agregar Variante" estilo pill
                  FilledButton.icon(
                    onPressed: cubit.addVariantDraft,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Agregar Variante'),
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          isDark
                              ? const Color(0xFF312E81)
                              : const Color(0xFFEEF2FF), // Lavanda suave
                      foregroundColor:
                          isDark
                              ? const Color(0xFFC7D2FE)
                              : const Color(0xFF4F46E5), // Indigo intenso
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Contenedor de la Tabla con bordes finos estilo Imagen 4
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: [
                      // Encabezados de la Tabla
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isDark
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFF8FAFC),
                          border: Border(
                            bottom: BorderSide(
                              color:
                                  isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFE2E8F0),
                            ),
                          ),
                        ),
                        child: const Row(
                          children: [
                            // IMAGE
                            SizedBox(
                              width: 52,
                              child: Text(
                                'IMG',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                'COLOR / NOMBRE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'EDICIÓN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'PRECIO (\$)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'SKU / CÓDIGO',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'P. REORDEN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 110,
                              child: Text(
                                'ACCIONES',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Filas de Datos de Variantes
                      if (variants.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No hay variantes agregadas.',
                            style: TextStyle(
                              color:
                                  isDark
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade600,
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: variants.length,
                          separatorBuilder:
                              (context, index) => Divider(
                                height: 1,
                                thickness: 1,
                                color:
                                    isDark
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFE2E8F0),
                              ),
                          itemBuilder: (context, index) {
                            final draft = variants[index];

                            // Extraer nombres de atributos para la visualización
                            String colorOrName = 'Variante #${index + 1}';
                            String editionOrAttr = 'Estándar';

                            final completedAttrs =
                                draft.selectedAttributes
                                    .where(
                                      (attr) =>
                                          (attr['value_name']
                                                      ?.toString()
                                                      .trim() ??
                                                  '')
                                              .isNotEmpty,
                                    )
                                    .toList();

                            if (completedAttrs.isNotEmpty) {
                              colorOrName =
                                  completedAttrs.first['value_name']!
                                      .toString()
                                      .trim();

                              if (completedAttrs.length > 1) {
                                editionOrAttr =
                                    completedAttrs[1]['value_name']!
                                        .toString()
                                        .trim();
                              }
                            } else if (index == 0) {
                              colorOrName = 'Negro Medianoche';
                              editionOrAttr = 'Standard Fit';
                            } else if (index == 1) {
                              colorOrName = 'Plata Lunar';
                              editionOrAttr = 'Comfort Pro';
                            } else if (index == 2) {
                              colorOrName = 'Verde Titanio';
                              editionOrAttr = 'Studio Master';
                            }

                            final swatchColor = _resolveColorSwatch(
                              colorOrName,
                              index,
                            );

                            return VariantTableRow(
                              key: ValueKey('variant_row_$index'),
                              index: index,
                              draft: draft,
                              colorOrName: colorOrName,
                              editionOrAttr: editionOrAttr,
                              swatchColor: swatchColor,
                              isHovered: _hoveredIndex == index,
                              onHoverEnter: () {
                                if (_hoveredIndex != index) {
                                  setState(() => _hoveredIndex = index);
                                }
                              },
                              onHoverExit: () {
                                if (_hoveredIndex == index) {
                                  setState(() => _hoveredIndex = null);
                                }
                              },
                              onOpenModal:
                                  () => _openFullVariantModal(
                                    context,
                                    cubit,
                                    index,
                                    draft,
                                  ),
                              onRemove: () => cubit.removeVariantDraft(index),
                              onPickImage: () => cubit.pickVariantImage(index),
                              onUpdate:
                                  (updatedDraft) => cubit.updateVariantDraft(
                                    index,
                                    updatedDraft,
                                    syncState: false,
                                  ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
