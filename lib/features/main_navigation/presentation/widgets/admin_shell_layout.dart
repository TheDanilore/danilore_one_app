import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_sidebar.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_desktop_top_bar.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_command_palette.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/notifications/notification_bell.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_offline_banner.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/app_drawer.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/utils/app_back_handler.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell/admin_header_config.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell/admin_shell_controls.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell/admin_shell_helper.dart';

export 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell/admin_header_config.dart';
export 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell/admin_shell_controls.dart';
export 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell/admin_shell_helper.dart';

/// Contenedor de Shell Persistente para el ERP.
/// Se ubica en [ShellRoute] en `app_router.dart`.
///
/// En Desktop (>= 1024px):
/// - Monta [AdminSidebar] una sola vez; nunca se destruye ni parpadea al navegar.
/// - Mantiene [AdminDesktopTopBar] reactiva al contenido del hijo.
/// - Ofrece cero parpadeos blancos (cero `SizedBox.shrink()`).
///
/// En Rutas Terminales de POS (`/pos`, `/pos-checkout`):
/// - Retorna directamente el contenido hijo para otorgarle pantalla completa al POS.
///
/// En Móvil/Tablet (< 1024px):
/// - Delega la AppBar y Drawer a las pantallas hijas a través de [AdminLayout].
class AdminShellLayout extends StatefulWidget {
  final Widget child;

  const AdminShellLayout({super.key, required this.child});

  /// Cache en memoria sincrónico para evitar parpadeos blancos en arranque
  static bool cachedSidebarCollapsed = false;
  static bool hasLoadedFromPrefs = false;

  @override
  State<AdminShellLayout> createState() => _AdminShellLayoutState();
}

class _AdminShellLayoutState extends State<AdminShellLayout> {
  static const _sidebarCollapsedKey = 'admin_sidebar_collapsed';

  bool _isSidebarCollapsed = AdminShellLayout.cachedSidebarCollapsed;
  late final ValueNotifier<AdminHeaderConfig> _headerNotifier;
  String _currentPath = '';
  GoRouterDelegate? _routerDelegate;

  @override
  void initState() {
    super.initState();
    _headerNotifier = ValueNotifier<AdminHeaderConfig>(
      const AdminHeaderConfig(title: ''),
    );
    if (!AdminShellLayout.hasLoadedFromPrefs) {
      if (sl.isRegistered<SharedPreferences>()) {
        final collapsed =
            sl<SharedPreferences>().getBool(_sidebarCollapsedKey) ?? false;
        AdminShellLayout.cachedSidebarCollapsed = collapsed;
        AdminShellLayout.hasLoadedFromPrefs = true;
        _isSidebarCollapsed = collapsed;
      } else {
        _loadSidebarState();
      }
    }
  }

  void _syncPath(String path) {
    if (_currentPath == path) return;
    _currentPath = path;
    AppBackHandler.recordRoute(path);
    final isRoot = path.isEmpty || path == '/' || path == '/dashboard';
    // Reiniciar configuración base de cabecera con valores automáticos de la ruta
    // para prevenir títulos residuales de la pantalla anterior.
    _headerNotifier.value = AdminHeaderConfig(
      title: AdminShellHelper.resolveTitle(path),
      breadcrumb: AdminShellHelper.resolveBreadcrumb(path),
      actions: const [],
      showBackButton: !isRoot,
      showDrawerButton: true,
      showProfileButton: true,
      showAppBar: true,
    );
  }

  void _onRouterChanged() {
    if (!mounted) return;
    final path = AdminShellHelper.resolvePathFromConfiguration(
      _routerDelegate?.currentConfiguration,
    );
    if (path.isNotEmpty) {
      _syncPath(path);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final router = GoRouter.maybeOf(context);
      final delegate = router?.routerDelegate;
      if (_routerDelegate != delegate) {
        _routerDelegate?.removeListener(_onRouterChanged);
        _routerDelegate = delegate;
        _routerDelegate?.addListener(_onRouterChanged);
      }
      final delegatePath = AdminShellHelper.resolvePathFromConfiguration(
        delegate?.currentConfiguration,
      );
      final path =
          delegatePath.isNotEmpty
              ? delegatePath
              : GoRouterState.of(context).uri.path;
      _syncPath(path);
    } catch (e, st) {
      LoggerService.w(
        'Error resolviendo ruta en didChangeDependencies',
        error: e,
        stackTrace: st,
        tag: 'AdminShellLayout',
      );
    }
  }

  @override
  void dispose() {
    _routerDelegate?.removeListener(_onRouterChanged);
    _headerNotifier.dispose();
    super.dispose();
  }

  Future<void> _loadSidebarState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final collapsed = prefs.getBool(_sidebarCollapsedKey) ?? false;
      AdminShellLayout.cachedSidebarCollapsed = collapsed;
      AdminShellLayout.hasLoadedFromPrefs = true;
      if (mounted && _isSidebarCollapsed != collapsed) {
        setState(() {
          _isSidebarCollapsed = collapsed;
        });
      }
    } catch (e, st) {
      LoggerService.e(
        'Error loading sidebar state in AdminShellLayout',
        error: e,
        stackTrace: st,
        tag: 'AdminShellLayout',
      );
      AdminShellLayout.hasLoadedFromPrefs = true;
    }
  }

  Future<void> _toggleSidebar() async {
    final newValue = !_isSidebarCollapsed;
    AdminShellLayout.cachedSidebarCollapsed = newValue;
    setState(() => _isSidebarCollapsed = newValue);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_sidebarCollapsedKey, newValue);
    } catch (e, st) {
      LoggerService.e(
        'Error saving sidebar state in AdminShellLayout',
        error: e,
        stackTrace: st,
        tag: 'AdminShellLayout',
      );
    }
  }

  void _updateHeader(AdminHeaderConfig config) {
    if (_headerNotifier.value != config) {
      _headerNotifier.value = config;
    }
  }

  void _handleDefaultBack(BuildContext context) {
    AppBackHandler.handleBack(
      context,
      onCustomBack: _headerNotifier.value.onBack,
    );
  }

  void _openProfile(BuildContext context) {
    final user = context.read<AuthCubit>().state.currentUser;
    if (user == null) {
      context.go('/login');
    } else {
      context.go('/profile');
    }
  }

  static bool _isRefreshWidget(Widget w) {
    if (w is IconButton) {
      final icon = w.icon;
      if (icon is Icon &&
          (icon.icon == Icons.refresh_rounded || icon.icon == Icons.refresh)) {
        return true;
      }
      final tooltip = w.tooltip?.toLowerCase() ?? '';
      if (tooltip.contains('actualizar') ||
          tooltip.contains('refrescar') ||
          tooltip.contains('recargar')) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1024;

        if (!isDesktop) {
          // ── Mobile / Tablet: Persistent Shell con AppBar, Drawer y SafeArea ──
          return AdminShellScope(
            headerNotifier: _headerNotifier,
            isDesktop: false,
            updateHeader: _updateHeader,
            child: ValueListenableBuilder<AdminHeaderConfig>(
              valueListenable: _headerNotifier,
              child: RepaintBoundary(child: widget.child),
              builder: (context, header, bodyChild) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final isRoot =
                    _currentPath.isEmpty ||
                    _currentPath == '/' ||
                    _currentPath == '/dashboard';
                final showBack =
                    header.showBackButton && !isRoot ||
                    header.showBackButton && header.onBack != null;

                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness:
                        isDark ? Brightness.light : Brightness.dark,
                    statusBarBrightness:
                        isDark ? Brightness.dark : Brightness.light,
                  ),
                  child: AppPopScope(
                    onCustomBack: header.onBack,
                    child: Scaffold(
                      backgroundColor: AppColors.bg(context),
                      drawerScrimColor:
                          isDark
                              ? Colors.black.withValues(alpha: 0.65)
                              : Colors.black45,
                      endDrawer:
                          header.showDrawerButton
                              ? const AppDrawer(isAdmin: true)
                              : null,
                      appBar:
                          header.showAppBar
                              ? AppBar(
                                backgroundColor:
                                    isDark
                                        ? AppColors.darkSurface
                                        : AppColors.surface,
                                elevation: 0,
                                shadowColor: Colors.black.withValues(
                                  alpha: 0.06,
                                ),
                                surfaceTintColor: Colors.transparent,
                                titleSpacing: 0,
                                leadingWidth: showBack ? 52 : 46,
                                leading:
                                    showBack
                                        ? Align(
                                          alignment: Alignment.centerLeft,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              left: 12,
                                            ),
                                            child: AdminAppBarIconButton(
                                              icon:
                                                  Icons
                                                      .arrow_back_ios_new_rounded,
                                              tooltip: 'Volver',
                                              onTap:
                                                  header.onBack ??
                                                  () => _handleDefaultBack(
                                                    context,
                                                  ),
                                            ),
                                          ),
                                        )
                                        : Padding(
                                          padding: const EdgeInsets.only(
                                            left: 14,
                                          ),
                                          child: Center(
                                            child: Container(
                                              width: 32,
                                              height: 32,
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color:
                                                    isDark
                                                        ? const Color(
                                                          0xFF1E293B,
                                                        )
                                                        : const Color(
                                                          0xFFEFF6FF,
                                                        ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color:
                                                      isDark
                                                          ? const Color(
                                                            0xFF334155,
                                                          )
                                                          : const Color(
                                                            0xFFDBEAFE,
                                                          ),
                                                  width: 1,
                                                ),
                                              ),
                                              child: Image.asset(
                                                'assets/logo_icon.png',
                                                cacheWidth: 64,
                                                cacheHeight: 64,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ),
                                        ),
                                title:
                                    showBack
                                        ? Padding(
                                          padding: const EdgeInsets.only(
                                            left: 4,
                                          ),
                                          child: Text(
                                            header.title.isNotEmpty
                                                ? header.title
                                                : AdminShellHelper.resolveTitle(
                                                  _currentPath,
                                                ),
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  isDark
                                                      ? AppColors
                                                          .darkTextPrimary
                                                      : AppColors.textPrimary,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                        )
                                        : Padding(
                                          padding: const EdgeInsets.only(
                                            left: 4,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'DANILORE',
                                                style: TextStyle(
                                                  fontSize: 16.5,
                                                  fontWeight: FontWeight.w900,
                                                  color:
                                                      isDark
                                                          ? AppColors
                                                              .darkTextPrimary
                                                          : const Color(
                                                            0xFF0F172A,
                                                          ),
                                                  letterSpacing: -0.5,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Text(
                                                'ONE',
                                                style: TextStyle(
                                                  fontSize: 16.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF2563EB),
                                                  letterSpacing: -0.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                actions: [
                                  if (header.actions != null)
                                    ...header.actions!.where(
                                      (a) => !_isRefreshWidget(a),
                                    ),
                                  if (header.actions != null &&
                                      header.actions!
                                          .where((a) => !_isRefreshWidget(a))
                                          .isNotEmpty)
                                    const SizedBox(width: 6),

                                  if (header.showSettingsButton &&
                                      header.settingsActions != null &&
                                      header.settingsActions!.isNotEmpty) ...[
                                    AdminSettingsMenuButton(
                                      items: header.settingsActions!,
                                      onSelected: header.onSettingsSelected,
                                    ),
                                    const SizedBox(width: 6),
                                  ],

                                  const NotificationBell(),
                                  const SizedBox(width: 6),

                                  if (header.showDrawerButton)
                                    Builder(
                                      builder:
                                          (context) => AdminAppBarIconButton(
                                            icon: Icons.menu_rounded,
                                            tooltip: 'Menú principal',
                                            onTap:
                                                () =>
                                                    Scaffold.of(
                                                      context,
                                                    ).openEndDrawer(),
                                          ),
                                    ),

                                  if (header.showProfileButton) ...[
                                    const SizedBox(width: 6),
                                    AdminProfileAvatar(
                                      onTap: () => _openProfile(context),
                                    ),
                                  ],

                                  const SizedBox(width: 12),
                                ],
                              )
                              : null,
                      body: SafeArea(
                        top: !header.showAppBar,
                        bottom: false,
                        child: Column(
                          children: [
                            const RepaintBoundary(child: AdminOfflineBanner()),
                            Expanded(child: bodyChild!),
                          ],
                        ),
                      ),
                      floatingActionButton: header.floatingActionButton,
                      bottomNavigationBar: header.bottomNavigationBar,
                    ),
                  ),
                );
              },
            ),
          );
        }

        // ── Desktop: Shell Persistente con Sidebar y TopBar fijos ────────────
        return AdminShellScope(
          headerNotifier: _headerNotifier,
          isDesktop: true,
          updateHeader: _updateHeader,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.keyK, alt: true): () {
                AdminCommandPaletteDialog.show(context);
              },
            },
            child: AppPopScope(
              onCustomBack: _headerNotifier.value.onBack,
              child: Builder(
                builder: (context) {
                  final isDark =
                      Theme.of(context).brightness == Brightness.dark;
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    value: SystemUiOverlayStyle(
                      statusBarColor: Colors.transparent,
                      statusBarIconBrightness:
                          isDark ? Brightness.light : Brightness.dark,
                      statusBarBrightness:
                          isDark ? Brightness.dark : Brightness.light,
                    ),
                    child: Scaffold(
                      backgroundColor: AppColors.bg(context),
                      body: Row(
                        children: [
                          // ── Left Sidebar (Desktop, MONTADO UNA SOLA VEZ) ───
                          RepaintBoundary(
                            child: AdminSidebar(
                              isCollapsed: _isSidebarCollapsed,
                              onToggleCollapse: _toggleSidebar,
                            ),
                          ),

                          // ── Right Main Area (TopBar + Banner + Child) ─────
                          Expanded(
                            child: Column(
                              children: [
                                // ── Persistent TopBar Reactiva ───────────────
                                RepaintBoundary(
                                  child: ValueListenableBuilder<
                                    AdminHeaderConfig
                                  >(
                                    valueListenable: _headerNotifier,
                                    builder: (context, header, _) {
                                      final displayTitle =
                                          header.title.isNotEmpty
                                              ? header.title
                                              : AdminShellHelper.resolveTitle(
                                                _currentPath,
                                              );
                                      final displayBreadcrumb =
                                          (header.breadcrumb != null &&
                                                  header.breadcrumb!.isNotEmpty)
                                              ? header.breadcrumb!
                                              : AdminShellHelper.resolveBreadcrumb(
                                                _currentPath,
                                              );

                                      return AdminDesktopTopBar(
                                        isSidebarCollapsed: _isSidebarCollapsed,
                                        onToggleSidebar: _toggleSidebar,
                                        showBackButton: header.showBackButton,
                                        onBack:
                                            header.onBack ??
                                            () => _handleDefaultBack(context),
                                        title: displayTitle,
                                        breadcrumbText: displayBreadcrumb,
                                        actions: header.actions,
                                        showSettingsButton:
                                            header.showSettingsButton,
                                        settingsActions: header.settingsActions,
                                        onSettingsSelected:
                                            header.onSettingsSelected,
                                      );
                                    },
                                  ),
                                ),

                                // ── Persistent Offline Banner ────────────────
                                const RepaintBoundary(
                                  child: AdminOfflineBanner(),
                                ),

                                // ── Content View (Swapped reactively by GoRouter)
                                Expanded(
                                  child: RepaintBoundary(child: widget.child),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
