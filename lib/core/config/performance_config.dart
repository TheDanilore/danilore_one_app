import 'package:flutter/foundation.dart';

/// Configuración adaptativa global de rendimiento gráfico.
///
/// Prioriza 60 FPS fluidos, baja carga GPU/RAM y respuesta instantánea
/// en Flutter Web y dispositivos de gama baja o antiguos.
class PerformanceConfig {
  PerformanceConfig._();

  /// Desactiva desenfoques gaussianos (BackdropFilter) en tiempo real.
  static const bool enableBlur = false;

  /// Desactiva sombras difusas múltiples/pesadas; usa bordes definidos y sombras mínimas.
  static const bool enableHeavyShadows = false;

  /// Desactiva animaciones escalonadas por ítem en listas y grids densos.
  static const bool enableStaggerAnimations = false;

  /// Indica entorno Web donde CanvasKit/SkWasm es sensible a saveLayer y blurs.
  static const bool isLowPowerWeb = kIsWeb;

  /// En Web desactiva tweens continuos de [AnimatedContainer] para evitar
  /// re-rasterizaciones por frame sobre SkWasm/CanvasKit.
  static Duration animDuration(Duration mobileDuration) =>
      kIsWeb ? Duration.zero : mobileDuration;
}
