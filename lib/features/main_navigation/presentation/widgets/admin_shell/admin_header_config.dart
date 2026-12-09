import 'package:flutter/material.dart';

/// Configuración reactiva de la cabecera del ERP.
/// Permite a las pantallas hijas comunicar su título, acciones y botones de navegación
/// al [AdminShellLayout] persistente sin reconstruir la barra lateral ni la cabecera.
class AdminHeaderConfig {
  final String title;
  final String? breadcrumb;
  final List<Widget>? actions;
  final bool showBackButton;
  final VoidCallback? onBack;
  final bool showSettingsButton;
  final List<PopupMenuEntry<String>>? settingsActions;
  final ValueChanged<String>? onSettingsSelected;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool showAppBar;
  final bool showProfileButton;
  final bool showDrawerButton;

  const AdminHeaderConfig({
    required this.title,
    this.breadcrumb,
    this.actions,
    this.showBackButton = false,
    this.onBack,
    this.showSettingsButton = false,
    this.settingsActions,
    this.onSettingsSelected,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.showAppBar = true,
    this.showProfileButton = true,
    this.showDrawerButton = true,
  });

  AdminHeaderConfig copyWith({
    String? title,
    String? breadcrumb,
    List<Widget>? actions,
    bool? showBackButton,
    VoidCallback? onBack,
    bool? showSettingsButton,
    List<PopupMenuEntry<String>>? settingsActions,
    ValueChanged<String>? onSettingsSelected,
    Widget? floatingActionButton,
    Widget? bottomNavigationBar,
    bool? showAppBar,
    bool? showProfileButton,
    bool? showDrawerButton,
  }) {
    return AdminHeaderConfig(
      title: title ?? this.title,
      breadcrumb: breadcrumb ?? this.breadcrumb,
      actions: actions ?? this.actions,
      showBackButton: showBackButton ?? this.showBackButton,
      onBack: onBack ?? this.onBack,
      showSettingsButton: showSettingsButton ?? this.showSettingsButton,
      settingsActions: settingsActions ?? this.settingsActions,
      onSettingsSelected: onSettingsSelected ?? this.onSettingsSelected,
      floatingActionButton: floatingActionButton ?? this.floatingActionButton,
      bottomNavigationBar: bottomNavigationBar ?? this.bottomNavigationBar,
      showAppBar: showAppBar ?? this.showAppBar,
      showProfileButton: showProfileButton ?? this.showProfileButton,
      showDrawerButton: showDrawerButton ?? this.showDrawerButton,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AdminHeaderConfig) return false;
    return title == other.title &&
        breadcrumb == other.breadcrumb &&
        showBackButton == other.showBackButton &&
        showSettingsButton == other.showSettingsButton &&
        showAppBar == other.showAppBar &&
        showProfileButton == other.showProfileButton &&
        showDrawerButton == other.showDrawerButton &&
        (actions?.length ?? 0) == (other.actions?.length ?? 0) &&
        (settingsActions?.length ?? 0) ==
            (other.settingsActions?.length ?? 0) &&
        floatingActionButton?.key == other.floatingActionButton?.key &&
        floatingActionButton?.runtimeType ==
            other.floatingActionButton?.runtimeType &&
        bottomNavigationBar?.key == other.bottomNavigationBar?.key &&
        bottomNavigationBar?.runtimeType ==
            other.bottomNavigationBar?.runtimeType;
  }

  @override
  int get hashCode => Object.hash(
    title,
    breadcrumb,
    showBackButton,
    showSettingsButton,
    showAppBar,
    showProfileButton,
    showDrawerButton,
    actions?.length ?? 0,
    settingsActions?.length ?? 0,
    floatingActionButton?.key,
    floatingActionButton?.runtimeType,
    bottomNavigationBar?.key,
    bottomNavigationBar?.runtimeType,
  );
}

/// Scope que declara la presencia del Persistent Shell en el árbol de widgets.
class AdminShellScope extends InheritedWidget {
  final ValueNotifier<AdminHeaderConfig> headerNotifier;
  final bool isDesktop;
  final void Function(AdminHeaderConfig config) updateHeader;

  const AdminShellScope({
    super.key,
    required this.headerNotifier,
    required this.isDesktop,
    required this.updateHeader,
    required super.child,
  });

  static AdminShellScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AdminShellScope>();
  }

  static AdminShellScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(
      scope != null,
      'AdminShellScope no fue encontrado en el árbol de widgets.',
    );
    return scope!;
  }

  @override
  bool updateShouldNotify(AdminShellScope oldWidget) {
    return isDesktop != oldWidget.isDesktop ||
        headerNotifier != oldWidget.headerNotifier;
  }
}
