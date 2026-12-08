import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

abstract class EnvConfig {
  static String _supabaseUrl = '';
  static String _supabaseKey = '';

  static String get supabaseUrl => _supabaseUrl;
  static String get supabaseKey => _supabaseKey;

  /// Carga las credenciales priorizando variables en tiempo de compilación:
  /// 1. `String.fromEnvironment` (Vercel / CI / `--dart-define`: 0 ms, sin I/O)
  /// 2. `rootBundle` asset `env.json` (solo en desarrollo local cuando falta `--dart-define`)
  /// 3. `SharedPreferences` (fallback si el usuario configuró credenciales en la app)
  static Future<void> load(
    SharedPreferences prefs, {
    @visibleForTesting String? compileTimeUrl,
    @visibleForTesting String? compileTimeKey,
    @visibleForTesting Future<String> Function(String path)? assetLoader,
  }) async {
    // 1. PRIORIDAD MÁXIMA Y RUTA RÁPIDA: Banderas de compilación (--dart-define).
    // En Vercel (--wasm), evita disparar un GET HTTP 404 innecesario por env.json.
    final envUrl =
        (compileTimeUrl ??
                const String.fromEnvironment('SUPABASE_URL', defaultValue: ''))
            .trim();
    final envKey =
        (compileTimeKey ??
                const String.fromEnvironment('SUPABASE_KEY', defaultValue: ''))
            .trim();

    if (envUrl.isNotEmpty && envKey.isNotEmpty) {
      _supabaseUrl = envUrl;
      _supabaseKey = envKey;
      return;
    }

    // 2. PRIORIDAD MEDIA: Caché persistente
    String url = (prefs.getString('SUPABASE_URL') ?? '').trim();
    String key = (prefs.getString('SUPABASE_KEY') ?? '').trim();

    // 3. PRIORIDAD DESARROLLO: Archivo local (env.json) solo si faltan credenciales completas
    try {
      final loader = assetLoader ?? rootBundle.loadString;
      final jsonString = await loader('env.json');
      final Map<String, dynamic> jsonMap = json.decode(jsonString);
      final jsonUrl = (jsonMap['SUPABASE_URL'] as String?)?.trim() ?? '';
      final jsonKey = (jsonMap['SUPABASE_KEY'] as String?)?.trim() ?? '';
      if (jsonUrl.isNotEmpty) url = jsonUrl;
      if (jsonKey.isNotEmpty) key = jsonKey;
    } catch (e) {
      developer.log(
        'No se pudo cargar env.json desde assets',
        error: e,
        name: 'EnvConfig',
      );
    }

    if (envUrl.isNotEmpty) url = envUrl;
    if (envKey.isNotEmpty) key = envKey;

    if (url.isEmpty || key.isEmpty) {
      throw Exception(
        'FALLO CRÍTICO: Las credenciales de Supabase no están configuradas. '
        'Asegúrate de tener el archivo env.json en la raíz o pasar las banderas --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...',
      );
    }

    _supabaseUrl = url;
    _supabaseKey = key;
  }
}
