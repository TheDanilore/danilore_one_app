import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/theme/widgets/theme_circular_wave.dart';
import 'package:danilore_one_app/core/theme/widgets/theme_eclipse_button.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_pos_button.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell_layout.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/notifications/notification_bell.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/top_bar/top_bar_action_utils.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/top_bar/top_bar_back_section.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/top_bar/top_bar_profile_menu.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/top_bar/top_bar_search_trigger.dart';

/// Barra superior persistente para escritorio del ERP Danilore One.
///
/// Orquesta subcomponentes aislados con [RepaintBoundary], layout flexible sin
/// desbordamientos a 1024px y filtrado único de acciones redundantes.
class AdminDesktopTopBar extends StatelessWidget {
  final bool isSidebarCollapsed;
  final VoidCallback onToggleSidebar;
  final bool showBackButton;
  final VoidCallback? onBack;
  final String title;
  final String? breadcrumbText;
  final List<Widget>? actions;
  final bool showSettingsButton;
  final List<PopupMenuEntry<String>>? settingsActions;
  final ValueChanged<String>? onSettingsSelected;

  const AdminDesktopTopBar({
    super.key,
    required this.isSidebarCollapsed,
    required this.onToggleSidebar,
    required this.showBackButton,
    this.onBack,
    required this.title,
    this.breadcrumbText = '',
    this.actions,
    required this.showSettingsButton,
    this.settingsActions,
    this.onSettingsSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visibleActions = TopBarActionUtils.filterVisibleActions(actions);
    final hasSettingsMenu =
        showSettingsButton &&
        settingsActions != null &&
        settingsActions!.isNotEmpty;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0);

    Widget buildDivider() => Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: borderColor,
    );

    Widget buildUtilitySlot(Widget child) =>
        SizedBox(width: 38, height: 38, child: Center(child: child));

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        children: [
          // 1. Contexto de pantalla (Back o Título + Breadcrumb)
          if (showBackButton)
            TopBarBackSection(title: title, onBack: onBack)
          else
            _TopBarTitleSection(
              title: title,
              breadcrumbText: breadcrumbText,
              isDark: isDark,
            ),

          const SizedBox(width: 20),

          // 2. Buscador global acotado (un solo Expanded absorbe todo el espacio sobrante)
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: const TopBarSearchTrigger(),
              ),
            ),
          ),

          const SizedBox(width: 16),

          // 3. Acciones de pantalla + CTA principal (POS)
          if (visibleActions.isNotEmpty) ...[
            for (int i = 0; i < visibleActions.length; i++) ...[
              SizedBox(height: 38, child: visibleActions[i]),
              if (i < visibleActions.length - 1) const SizedBox(width: 8),
            ],
            const SizedBox(width: 12),
          ],
          const AdminPosButton(),

          buildDivider(),

          // 4. Utilidades con geometría uniforme (38x38)
          RepaintBoundary(
            child: ThemeEclipseButton(
              isDark: isDark,
              size: 38,
              tooltip: isDark ? 'Modo Claro' : 'Modo Oscuro',
              onTapWithOrigin: (origin) {
                ThemeCircularWave.switchTheme(context, origin: origin);
              },
            ),
          ),
          const SizedBox(width: 6),

          RepaintBoundary(child: buildUtilitySlot(const NotificationBell())),

          if (hasSettingsMenu) ...[
            const SizedBox(width: 6),
            buildUtilitySlot(
              AdminSettingsMenuButton(
                items: settingsActions!,
                onSelected: onSettingsSelected,
              ),
            ),
          ],

          buildDivider(),

          // 5. Perfil aislado a la derecha
          const TopBarProfileMenu(),
        ],
      ),
    );
  }
}

class _TopBarTitleSection extends StatelessWidget {
  final String title;
  final String? breadcrumbText;
  final bool isDark;

  const _TopBarTitleSection({
    required this.title,
    required this.breadcrumbText,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final cleanBreadcrumb = breadcrumbText?.trim() ?? '';
    final showBreadcrumb =
        cleanBreadcrumb.isNotEmpty &&
        cleanBreadcrumb.toLowerCase() != title.trim().toLowerCase();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color:
                  isDark ? AppColors.darkTextPrimary : const Color(0xFF0F172A),
            ),
          ),
          if (showBreadcrumb)
            Text(
              cleanBreadcrumb,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color:
                    isDark
                        ? AppColors.darkTextSecondary
                        : const Color(0xFF64748B),
              ),
            ),
        ],
      ),
    );
  }
}
