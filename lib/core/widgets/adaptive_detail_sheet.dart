import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_sheet_drag_handle.dart';

/// Modos de presentación adaptativos de [AdaptiveDetailSheet].
enum AdaptiveDetailPresentation {
  mobileBottomSheet,
  tabletDialog,
  desktopSideSheet,
  embedded,
}

/// Contenedor marco/contorno camaleónico reutilizable para vistas de detalle:
///  - Desktop (>= 1080px): Slide-over panel lateral flotante con desenfoque sutil y ESC.
///  - Tablet (680px - 1079px): Diálogo flotante centrado (ConstrainedBox maxWidth: 600) estilo iPadOS.
///  - Móvil (< 680px): Bottom Sheet arrastrable con drag handle táctil y SafeArea.
class AdaptiveDetailSheet {
  static const double tabletBreakpoint = 680;
  static const double desktopBreakpoint = 1080;

  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    double desktopWidth = 540,
    double? breakpoint,
    double tabletMaxWidth = 600,
    String barrierLabel = 'Cerrar detalle',
    double mobileMaxHeightFactor = 0.92,
    bool enableGlassmorphism = true,
    Widget Function(Widget child)? wrap,
  }) {
    Widget wrapped(Widget child) => wrap != null ? wrap(child) : child;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final effectiveDesktopBreakpoint = breakpoint ?? desktopBreakpoint;
    final AdaptiveDetailPresentation presentation;

    if (screenWidth >= effectiveDesktopBreakpoint) {
      presentation = AdaptiveDetailPresentation.desktopSideSheet;
    } else if (breakpoint == null && screenWidth >= tabletBreakpoint) {
      presentation = AdaptiveDetailPresentation.tabletDialog;
    } else {
      presentation = AdaptiveDetailPresentation.mobileBottomSheet;
    }

    if (presentation == AdaptiveDetailPresentation.desktopSideSheet) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: true,
        barrierLabel: barrierLabel,
        barrierColor: Colors.black.withValues(alpha: 0.28),
        transitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (dialogContext, anim1, _) {
          final curved = CurvedAnimation(
            parent: anim1,
            curve: Curves.easeOutCubic,
          );

          return wrapped(
            _DetailSheetScope(
              presentation: presentation,
              child: _DetailSheetKeyboardScope(
                onDismiss: () => Navigator.of(dialogContext).maybePop(),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => Navigator.of(dialogContext).maybePop(),
                        child:
                            enableGlassmorphism
                                ? BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 6,
                                    sigmaY: 6,
                                  ),
                                  child: Container(color: Colors.transparent),
                                )
                                : Container(color: Colors.transparent),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(1, 0),
                          end: Offset.zero,
                        ).animate(curved),
                        child: Builder(
                          builder: (dialogCtx) {
                            final isDarkDialog =
                                Theme.of(dialogCtx).brightness ==
                                Brightness.dark;
                            return Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Material(
                                color: AppColors.surf(dialogCtx),
                                elevation: isDarkDialog ? 12 : 6,
                                shadowColor:
                                    isDarkDialog
                                        ? Colors.black54
                                        : Colors.black12,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  side: BorderSide(
                                    color: AppColors.brd(dialogCtx),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: SizedBox(
                                  width: desktopWidth.clamp(
                                    360.0,
                                    MediaQuery.sizeOf(dialogCtx).width - 32,
                                  ),
                                  height: double.infinity,
                                  child: Builder(builder: builder),
                                ),
                              ),
                            );
                          },
                        ),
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

    if (presentation == AdaptiveDetailPresentation.tabletDialog) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: true,
        barrierLabel: barrierLabel,
        barrierColor: Colors.black.withValues(alpha: 0.28),
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (dialogContext, anim1, _) {
          final curved = CurvedAnimation(
            parent: anim1,
            curve: Curves.easeOutCubic,
          );
          return wrapped(
            _DetailSheetScope(
              presentation: presentation,
              child: _DetailSheetKeyboardScope(
                onDismiss: () => Navigator.of(dialogContext).maybePop(),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => Navigator.of(dialogContext).maybePop(),
                        child:
                            enableGlassmorphism
                                ? BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 6,
                                    sigmaY: 6,
                                  ),
                                  child: Container(color: Colors.transparent),
                                )
                                : Container(color: Colors.transparent),
                      ),
                    ),
                    Center(
                      child: FadeTransition(
                        opacity: curved,
                        child: ScaleTransition(
                          scale: Tween<double>(
                            begin: 0.96,
                            end: 1.0,
                          ).animate(curved),
                          child: Builder(
                            builder: (dialogCtx) {
                              final size = MediaQuery.sizeOf(dialogCtx);
                              final isDarkDialog =
                                  Theme.of(dialogCtx).brightness ==
                                  Brightness.dark;
                              return Padding(
                                padding: const EdgeInsets.all(24),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: tabletMaxWidth.clamp(560, 640),
                                    maxHeight: size.height * 0.86,
                                  ),
                                  child: Material(
                                    color: AppColors.surf(dialogCtx),
                                    elevation: isDarkDialog ? 12 : 6,
                                    shadowColor:
                                        isDarkDialog
                                            ? Colors.black54
                                            : Colors.black12,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(
                                        color: AppColors.brd(dialogCtx),
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Builder(builder: builder),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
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

    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final sheetContent = Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * mobileMaxHeightFactor,
          ),
          decoration: BoxDecoration(
            color:
                enableGlassmorphism
                    ? AppColors.glassSurface(ctx)
                    : AppColors.surf(ctx),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: AppColors.glassBorder(ctx)),
              left: BorderSide(color: AppColors.glassBorder(ctx)),
              right: BorderSide(color: AppColors.glassBorder(ctx)),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(top: false, child: Builder(builder: builder)),
        );

        return wrapped(
          _DetailSheetScope(
            presentation: presentation,
            child:
                enableGlassmorphism
                    ? ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: sheetContent,
                      ),
                    )
                    : sheetContent,
          ),
        );
      },
    );
  }

  /// Indica si el contexto actual se renderiza en panel lateral, diálogo o embebido.
  static bool isSideSheet(BuildContext context) =>
      _DetailSheetScope.isSide(context);

  static AdaptiveDetailPresentation presentationOf(BuildContext context) =>
      _DetailSheetScope.presentationOf(context);
}

class _DetailSheetKeyboardScope extends StatelessWidget {
  final Widget child;
  final VoidCallback onDismiss;

  const _DetailSheetKeyboardScope({
    required this.child,
    required this.onDismiss,
  });

  bool _isInputFieldFocused() {
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus == null) return false;
    final context = primaryFocus.context;
    if (context == null) return false;
    return context.widget is EditableText ||
        context.findAncestorWidgetOfExactType<EditableText>() != null ||
        context.findAncestorStateOfType<EditableTextState>() != null;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          if (_isInputFieldFocused()) {
            FocusManager.instance.primaryFocus?.unfocus();
            return KeyEventResult.handled;
          }
          onDismiss();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: child,
    );
  }
}

class _DetailSheetScope extends InheritedWidget {
  final AdaptiveDetailPresentation presentation;
  const _DetailSheetScope({required this.presentation, required super.child});

  static AdaptiveDetailPresentation presentationOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_DetailSheetScope>()
          ?.presentation ??
      AdaptiveDetailPresentation.mobileBottomSheet;

  static bool isSide(BuildContext context) {
    final p = presentationOf(context);
    return p == AdaptiveDetailPresentation.desktopSideSheet ||
        p == AdaptiveDetailPresentation.tabletDialog ||
        p == AdaptiveDetailPresentation.embedded;
  }

  @override
  bool updateShouldNotify(_DetailSheetScope old) =>
      old.presentation != presentation;
}

/// Marco general del detalle (Header + Body Desplazable + Footer opcional).
class DetailSheetFrame extends StatelessWidget {
  final String title;
  final Widget? subtitle;
  final Widget? leading;
  final List<Widget> headerActions;
  final Widget body;

  /// Franja fija opcional bajo la cabecera (p. ej. chips de variantes).
  final Widget? headerBottom;
  final Widget? footer;
  final EdgeInsetsGeometry bodyPadding;
  final Color? bodyBackgroundColor;
  final VoidCallback? onClose;

  /// En móvil el cuerpo ocupa solo lo necesario; con `true` llena la altura
  /// máxima del sheet (útil si el contenido cambia de tamaño al cargar).
  final bool fillMobileHeight;

  /// Cuando es `true`, renderiza el marco en modo embebido (ej. panel derecho Master-Detail),
  /// ocultando drag handle, badge ESC y botón de cierre.
  final bool isEmbedded;

  const DetailSheetFrame({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.leading,
    this.headerActions = const [],
    this.headerBottom,
    this.footer,
    this.bodyPadding = const EdgeInsets.all(16),
    this.bodyBackgroundColor,
    this.onClose,
    this.fillMobileHeight = false,
    this.isEmbedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final presentation = _DetailSheetScope.presentationOf(context);
    final isSide =
        isEmbedded ||
        presentation == AdaptiveDetailPresentation.desktopSideSheet ||
        presentation == AdaptiveDetailPresentation.tabletDialog;
    final showEscAndClose = !isEmbedded;
    final showEscBadge =
        !isEmbedded &&
        (presentation == AdaptiveDetailPresentation.desktopSideSheet ||
            presentation == AdaptiveDetailPresentation.tabletDialog);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      mainAxisSize: isSide ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isSide && !isEmbedded) const AppSheetDragHandle(),

        // Cabecera / Header
        Padding(
          padding: EdgeInsets.fromLTRB(20, isSide ? 16 : 8, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.txtPrimary(context),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      subtitle!,
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...headerActions,
                  if (headerActions.isNotEmpty && showEscAndClose)
                    const SizedBox(width: 6),
                  if (showEscBadge) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.topBarControlBg(context),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.topBarControlBorder(context),
                        ),
                      ),
                      child: Text(
                        'ESC',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.txtMutedAccessible(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (showEscAndClose)
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.txtPrimary(context),
                      ),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      splashRadius: 20,
                      tooltip: 'Cerrar',
                      onPressed:
                          onClose ?? () => Navigator.of(context).maybePop(),
                    ),
                ],
              ),
            ],
          ),
        ),

        Divider(height: 1, thickness: 1, color: AppColors.rowDivider(context)),

        if (headerBottom != null) headerBottom!,

        // Cuerpo Desplazable (Body)
        Flexible(
          fit: isSide || fillMobileHeight ? FlexFit.tight : FlexFit.loose,
          child: Container(
            color: bodyBackgroundColor ?? AppColors.bg(context),
            child: SingleChildScrollView(
              padding: bodyPadding,
              physics: const AlwaysScrollableScrollPhysics(),
              child: body,
            ),
          ),
        ),

        // Pie Fijo (Footer)
        if (footer != null) ...[
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.dividerColor(context),
          ),
          Container(
            color: AppColors.surf(context),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              12 + (isSide ? 0 : bottomInset),
            ),
            child: footer,
          ),
        ],
      ],
    );
  }
}

/// Tarjeta contenedor genérica para agrupar secciones dentro del body.
class DetailSectionCard extends StatelessWidget {
  final Widget child;
  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;

  const DetailSectionCard({
    super.key,
    required this.child,
    this.title,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(14),
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor ?? AppColors.brd(context)),
        boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.025),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color:
                        isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    title!,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color:
                          isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}
