import 'package:flutter/material.dart';

const Color _kBackdrop = Color(0xFF01091D);
const Color _kCyan = Color(0xFF22D3EE);

/// Fondo de marca adaptado para móvil con aislamiento de repintado.
class LoginMobileBackdrop extends StatelessWidget {
  final bool isKeyboardOpen;
  final bool isDark;
  final Animation<double> heroAnim;
  final AnimationController entranceCtrl;
  final AnimationController floatCtrl;
  final Animation<double> floatAnim;
  final Animation<double> blobAnim;

  const LoginMobileBackdrop({
    super.key,
    required this.isKeyboardOpen,
    required this.isDark,
    required this.heroAnim,
    required this.entranceCtrl,
    required this.floatCtrl,
    required this.floatAnim,
    required this.blobAnim,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? _kBackdrop : const Color(0xFF0F111E);
    return ColoredBox(
      color: bgColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              opacity: isKeyboardOpen ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 250),
              child: RepaintBoundary(
                child: FadeTransition(
                  opacity: heroAnim,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([entranceCtrl, floatCtrl]),
                    builder: (context, child) {
                      final h = heroAnim.value;
                      return Transform.scale(
                        alignment: Alignment.topCenter,
                        scale: 1.08 - 0.08 * h + 0.025 * floatAnim.value,
                        child: child,
                      );
                    },
                    child: Stack(
                      children: [
                        Image.asset(
                          'assets/images/login_bg.jpg',
                          width: double.infinity,
                          fit: BoxFit.fitWidth,
                          cacheHeight: 720,
                          errorBuilder:
                              (context, error, stackTrace) => const SizedBox(
                                height: 240,
                                child: Center(
                                  child: Icon(
                                    Icons.storefront_rounded,
                                    size: 84,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.transparent,
                                    bgColor,
                                  ],
                                  stops: const [0.0, 0.84, 1.0],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Orbe turquesa/azul que respira en la esquina superior derecha
          Positioned(
            top: -60,
            right: -50,
            child: RepaintBoundary(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: blobAnim,
                  builder:
                      (context, _) => Transform.scale(
                        scale: blobAnim.value,
                        child: Container(
                          width: 280,
                          height: 280,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                (isDark ? _kCyan : const Color(0xFF3B82F6))
                                    .withValues(alpha: 0.16),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
