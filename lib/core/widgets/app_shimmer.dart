import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Controlador único compartido por todas las instancias activas de [AppShimmer].
///
/// Evita crear decenas de [AnimationController]s y shaders de gradiente en paralelo:
/// arranca 1 solo [Ticker] cuando aparece el primer shimmer y lo detiene/libera
/// automáticamente en cuanto el último shimmer sale de pantalla.
class _SharedShimmerTicker {
  _SharedShimmerTicker._();

  static final ValueNotifier<double> pulse = ValueNotifier<double>(0.0);
  static Ticker? _ticker;
  static int _activeSubscribers = 0;

  static const Duration _period = Duration(milliseconds: 1400);

  @visibleForTesting
  static int get debugSubscriberCount => _activeSubscribers;

  @visibleForTesting
  static bool get debugIsTickerActive => _ticker?.isActive ?? false;

  static void retain() {
    _activeSubscribers++;
    if (_activeSubscribers == 1) {
      _ticker ??= Ticker(_onTick);
      if (!_ticker!.isActive) {
        _ticker!.start();
      }
    }
  }

  static void release() {
    if (_activeSubscribers > 0) {
      _activeSubscribers--;
    }
    if (_activeSubscribers == 0) {
      _ticker?.stop();
      _ticker?.dispose();
      _ticker = null;
      pulse.value = 0.0;
    }
  }

  static void _onTick(Duration elapsed) {
    final phase =
        (elapsed.inMilliseconds % _period.inMilliseconds) /
        _period.inMilliseconds;
    // Onda senoidal suave [0.0 .. 1.0]
    pulse.value = 0.5 - 0.5 * math.cos(phase * 2.0 * math.pi);
  }
}

class AppShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final bool isCircular;

  @visibleForTesting
  static int get debugActiveSubscribers =>
      _SharedShimmerTicker.debugSubscriberCount;

  @visibleForTesting
  static bool get debugIsTickerActive =>
      _SharedShimmerTicker.debugIsTickerActive;

  const AppShimmer({
    super.key,
    this.width = double.infinity,
    this.height = 20,
    this.borderRadius = 8.0,
    this.isCircular = false,
  });

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer> {
  bool _subscribed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!disableAnimations && !_subscribed) {
      _SharedShimmerTicker.retain();
      _subscribed = true;
    } else if (disableAnimations && _subscribed) {
      _SharedShimmerTicker.release();
      _subscribed = false;
    }
  }

  @override
  void dispose() {
    if (_subscribed) {
      _SharedShimmerTicker.release();
      _subscribed = false;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final highlightColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    final borderRadius =
        widget.isCircular ? null : BorderRadius.circular(widget.borderRadius);
    final shape = widget.isCircular ? BoxShape.circle : BoxShape.rectangle;

    if (!_subscribed) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: baseColor,
            shape: shape,
            borderRadius: borderRadius,
          ),
        ),
      );
    }

    return ValueListenableBuilder<double>(
      valueListenable: _SharedShimmerTicker.pulse,
      builder: (context, t, _) {
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(baseColor, highlightColor, t),
              shape: shape,
              borderRadius: borderRadius,
            ),
          ),
        );
      },
    );
  }
}
