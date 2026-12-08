import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';

/// Botón circular para la AppBar móvil.
class AdminAppBarIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const AdminAppBarIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final button = Material(
      color: isDark ? const Color(0xFF1E293B) : AppColors.background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            icon,
            size: 18,
            color:
                isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Botón de opciones para la AppBar móvil.
class AdminSettingsMenuButton extends StatelessWidget {
  final List<PopupMenuEntry<String>> items;
  final PopupMenuItemSelected<String>? onSelected;

  const AdminSettingsMenuButton({
    super.key,
    required this.items,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<String>(
      tooltip: 'Opciones',
      offset: const Offset(0, 45),
      onSelected: onSelected,
      itemBuilder: (_) => items,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          Icons.more_vert_rounded,
          size: 18,
          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// Avatar / botón de perfil con CachedNetworkImage.
class AdminProfileAvatar extends StatelessWidget {
  final VoidCallback? onTap;
  const AdminProfileAvatar({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final avatarBody = ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: BlocSelector<
        AuthCubit,
        AuthState,
        ({ViewState viewState, String? avatarUrl, String? fullName})
      >(
        selector:
            (state) => (
              viewState: state.viewState,
              avatarUrl: state.currentUser?.avatarUrl,
              fullName: state.currentUser?.fullName,
            ),
        builder: (context, data) {
          if (data.viewState == ViewState.loading &&
              data.avatarUrl == null &&
              (data.fullName ?? '').isEmpty) {
            return const Center(
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white70,
                ),
              ),
            );
          }

          if (data.avatarUrl != null && data.avatarUrl!.isNotEmpty) {
            return CachedNetworkImage(
              imageUrl: data.avatarUrl!,
              memCacheWidth: 96,
              memCacheHeight: 96,
              fit: BoxFit.cover,
              width: 38,
              height: 38,
              placeholder: (ctx, url) => _initialsWidget(data.fullName),
              errorWidget: (ctx, url, error) => _initialsWidget(data.fullName),
            );
          }
          return _initialsWidget(data.fullName);
        },
      ),
    );

    return Tooltip(
      message: 'Perfil',
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.accent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: AppColors.cardShadow(opacity: 0.2),
        ),
        child: Material(
          color: Colors.transparent,
          child:
              onTap != null
                  ? InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(10),
                    child: avatarBody,
                  )
                  : avatarBody,
        ),
      ),
    );
  }

  Widget _initialsWidget(String? fullName) {
    String initials = '?';
    final name = (fullName ?? '').trim();
    if (name.isNotEmpty) {
      final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
      initials =
          parts.length >= 2
              ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
              : name[0].toUpperCase();
    }

    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}
