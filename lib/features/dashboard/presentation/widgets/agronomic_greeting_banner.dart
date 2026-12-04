import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/localization/app_localizations.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';

/// Indicador estático de estado activo (0% CPU/GPU en reposo — sin Ticker infinito).
class _LiveBeaconDot extends StatelessWidget {
  final Color color;
  const _LiveBeaconDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 12,
      height: 12,
      child: Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: color.withValues(alpha: 0.45), width: 2),
          ),
        ),
      ),
    );
  }
}

/// Banner Ejecutivo de Bienvenida con saludo horario inteligente, avatar
/// optimizado con caché acotada en RAM, fecha en tiempo real y modo cumpleaños.
class AgronomicGreetingBanner extends StatelessWidget {
  final VoidCallback? onAvatarTap;

  const AgronomicGreetingBanner({super.key, this.onAvatarTap});

  static final Map<String, DateFormat> _dateFormatCache =
      <String, DateFormat>{};

  static DateFormat _formatForLocale(String dateLocale) =>
      _dateFormatCache.putIfAbsent(
        dateLocale,
        () => DateFormat('EEEE, d \'de\' MMMM · yyyy', dateLocale),
      );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 850;
        final isMobile = constraints.maxWidth < 600;

        final now = DateTime.now();
        final periodInfo = _getTimePeriodInfo(context, now.hour);

        String formattedDate;
        try {
          final localeCode = Localizations.localeOf(context).languageCode;
          final dateLocale = localeCode == 'qu' ? 'es' : localeCode;
          formattedDate = _formatForLocale(dateLocale).format(now);
          if (formattedDate.isNotEmpty) {
            formattedDate =
                formattedDate[0].toUpperCase() + formattedDate.substring(1);
          }
        } catch (_) {
          formattedDate = '${now.day}/${now.month}/${now.year}';
        }

        return BlocSelector<AuthCubit, AuthState, AuthUserEntity?>(
          selector: (state) => state.currentUser,
          builder: (context, user) {
            final isBirthday = user?.isBirthdayToday ?? false;
            final fullName = user?.fullName.trim();
            final firstName =
                (fullName != null && fullName.isNotEmpty)
                    ? fullName.split(' ').first
                    : 'Administrador';
            final role =
                user?.role.isNotEmpty == true
                    ? user!.role.toUpperCase()
                    : 'ADMINISTRACIÓN';
            final avatarUrl = user?.avatarUrl;

            return Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient:
                    isBirthday
                        ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF4F46E5),
                            Color(0xFF9333EA),
                            Color(0xFFDB2777),
                            Color(0xFFF59E0B),
                          ],
                          stops: [0.0, 0.35, 0.75, 1.0],
                        )
                        : const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF1E3A8A),
                            Color(0xFF1E40AF),
                            Color(0xFF0F766E),
                          ],
                          stops: [0.0, 0.55, 1.0],
                        ),
                boxShadow: [
                  BoxShadow(
                    color:
                        isBirthday
                            ? const Color(0xFF9333EA).withValues(alpha: 0.28)
                            : const Color(0xFF1E3A8A).withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Patrones vectoriales sin widget Opacity (evita saveLayer GPU)
                  Positioned(
                    right: isDesktop ? 140 : -20,
                    top: -30,
                    child: Icon(
                      isBirthday ? Icons.cake_rounded : Icons.insights_rounded,
                      size: isDesktop ? 210 : 150,
                      color: Colors.white.withValues(
                        alpha: isBirthday ? 0.12 : 0.08,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 40,
                    bottom: -40,
                    child: Icon(
                      isBirthday
                          ? Icons.celebration_rounded
                          : Icons.inventory_2_rounded,
                      size: isDesktop ? 170 : 115,
                      color: Colors.white.withValues(
                        alpha: isBirthday ? 0.10 : 0.06,
                      ),
                    ),
                  ),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 18 : 26,
                      vertical: isMobile ? 18 : 22,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (isBirthday)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF3C7),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: const Color(0xFFF59E0B),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.cake_rounded,
                                            size: 13,
                                            color: Color(0xFFB45309),
                                          ),
                                          SizedBox(width: 5),
                                          Text(
                                            '¡HOY ES TU CUMPLEAÑOS! 🎉',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFFB45309),
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.16,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.25,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.calendar_today_rounded,
                                          size: 13,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          formattedDate,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                            letterSpacing: -0.1,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!isMobile && !isBirthday)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(
                                          0xFF064E3B,
                                        ).withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: const Color(
                                            0xFF34D399,
                                          ).withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const _LiveBeaconDot(
                                            color: Color(0xFF34D399),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'En vivo · ${periodInfo.timeLabel}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFFD1FAE5),
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                isBirthday
                                    ? '¡Feliz Cumpleaños, $firstName! 🥳'
                                    : '¡${periodInfo.greeting}, $firstName!',
                                style: TextStyle(
                                  fontSize:
                                      isMobile ? 20 : (isDesktop ? 26 : 22),
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.6,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                isBirthday
                                    ? '¡Todo el equipo te desea un día extraordinario colmado de salud, bendiciones y grandes éxitos!'
                                    : 'Control operativo en tiempo real · Ventas, inventario y cobranzas.',
                                style: TextStyle(
                                  fontSize: isMobile ? 12 : 13,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withValues(alpha: 0.88),
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        _buildExecutiveAvatar(
                          context,
                          avatarUrl: avatarUrl,
                          firstName: firstName,
                          role: role,
                          isDesktop: isDesktop,
                          isMobile: isMobile,
                          isBirthday: isBirthday,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildExecutiveAvatar(
    BuildContext context, {
    required String? avatarUrl,
    required String firstName,
    required String role,
    required bool isDesktop,
    required bool isMobile,
    bool isBirthday = false,
  }) {
    final double avatarSize = isMobile ? 54 : (isDesktop ? 76 : 64);
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
    final cachePx = (avatarSize * dpr).round().clamp(64, 160);
    final hasAvatar = avatarUrl != null && avatarUrl.trim().isNotEmpty;

    Widget initialFallback() => Center(
      child: Text(
        firstName.isNotEmpty ? firstName[0].toUpperCase() : 'A',
        style: TextStyle(
          fontSize: avatarSize * 0.44,
          fontWeight: FontWeight.w800,
          color: isBirthday ? const Color(0xFF9333EA) : const Color(0xFF0F766E),
        ),
      ),
    );

    return InkWell(
      onTap: onAvatarTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: avatarSize + 8,
                height: avatarSize + 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color:
                        isBirthday
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.8)
                            : const Color(0xFF34D399).withValues(alpha: 0.6),
                    width: isBirthday ? 2.5 : 2.0,
                  ),
                ),
              ),
              Container(
                width: avatarSize,
                height: avatarSize,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child:
                    hasAvatar
                        ? CachedNetworkImage(
                          imageUrl: avatarUrl.trim(),
                          fit: BoxFit.cover,
                          memCacheWidth: cachePx,
                          memCacheHeight: cachePx,
                          placeholder: (_, _) => initialFallback(),
                          errorWidget: (_, _, _) => initialFallback(),
                        )
                        : initialFallback(),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color:
                        isBirthday
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF10B981),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(
                    isBirthday ? Icons.cake_rounded : Icons.verified_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (isDesktop) ...[
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 0.8,
                ),
              ),
              child: Text(
                isBirthday ? '🎉 ¡FESTEJADO!' : role,
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFD1FAE5),
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  ({String greeting, IconData icon, String timeLabel}) _getTimePeriodInfo(
    BuildContext context,
    int hour,
  ) {
    if (hour >= 5 && hour < 12) {
      return (
        greeting: context.tr('greeting_morning'),
        icon: Icons.wb_sunny_rounded,
        timeLabel: 'Jornada Matutina',
      );
    } else if (hour >= 12 && hour < 19) {
      return (
        greeting: context.tr('greeting_afternoon'),
        icon: Icons.wb_twilight_rounded,
        timeLabel: 'Jornada Vespertina',
      );
    } else {
      return (
        greeting: context.tr('greeting_evening'),
        icon: Icons.bedtime_rounded,
        timeLabel: 'Jornada Nocturna',
      );
    }
  }
}
