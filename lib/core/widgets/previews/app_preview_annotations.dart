import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/theme/app_theme.dart';

/// Implementación de [PreviewThemeData] que inyecta [AppTheme.light] o
/// [AppTheme.dark] y el fondo adaptativo correspondiente.
final class AppPreviewThemeData extends PreviewThemeData {
  final bool isDark;

  const AppPreviewThemeData({required this.isDark});

  @override
  Widget apply(BuildContext context, Widget child) {
    final theme = isDark ? AppTheme.dark() : AppTheme.light();
    final bg = isDark ? AppColors.darkBackground : AppColors.background;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;

    return Theme(
      data: theme,
      child: ColoredBox(
        color: bg,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: fg, fontFamily: 'Inter'),
          child: child,
        ),
      ),
    );
  }
}

/// Callback público de tema claro para `@Preview(theme: appLightPreviewTheme)`.
PreviewThemeData appLightPreviewTheme() =>
    const AppPreviewThemeData(isDark: false);

/// Callback público de tema oscuro para `@Preview(theme: appDarkPreviewTheme)`.
PreviewThemeData appDarkPreviewTheme() =>
    const AppPreviewThemeData(isDark: true);

/// Wrapper público que inicializa formato de fechas `'es'` y añade padding.
Widget appPreviewCardWrapper(Widget child) => _AppPreviewHost(child: child);

/// Anotación multi-preview reutilizable que genera variantes Light y Dark.
final class LightDarkPreview extends MultiPreview {
  final String group;
  final String name;
  final Size? size;

  const LightDarkPreview({
    this.group = 'Default',
    required this.name,
    this.size,
  });

  @override
  List<Preview> get previews => <Preview>[
    Preview(
      group: group,
      name: '$name · Light',
      size: size,
      brightness: Brightness.light,
      theme: appLightPreviewTheme,
      wrapper: appPreviewCardWrapper,
    ),
    Preview(
      group: group,
      name: '$name · Dark',
      size: size,
      brightness: Brightness.dark,
      theme: appDarkPreviewTheme,
      wrapper: appPreviewCardWrapper,
    ),
  ];
}

class _AppPreviewHost extends StatefulWidget {
  final Widget child;

  const _AppPreviewHost({required this.child});

  @override
  State<_AppPreviewHost> createState() => _AppPreviewHostState();
}

class _AppPreviewHostState extends State<_AppPreviewHost> {
  static final Future<void> _intlFuture = initializeDateFormatting('es');

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _intlFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        return Material(
          color: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: widget.child,
          ),
        );
      },
    );
  }
}
