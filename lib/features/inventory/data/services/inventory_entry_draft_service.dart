import 'dart:convert';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Servicio local para persistencia segura de borradores del formulario de entrada.
@lazySingleton
class InventoryEntryDraftService {
  static const String _draftKey = 'inventory_entry_draft';
  static const String _tag = 'InventoryEntryDraftService';

  Future<bool> hasDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw == null || raw.isEmpty) return false;

      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final items = decoded['items'];
        return items is List && items.isNotEmpty;
      }
      if (decoded is List) {
        return decoded.isNotEmpty;
      }
      return false;
    } catch (e, st) {
      LoggerService.w(
        'Borrador corrupto detectado en hasDraft; limpiando.',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      await clearDraft();
      return false;
    }
  }

  Future<Map<String, dynamic>?> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (e, st) {
      LoggerService.w(
        'Error decodificando borrador en loadDraft; limpiando.',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      await clearDraft();
      return null;
    }
  }

  Future<void> saveDraft(Map<String, dynamic> data) async {
    final items = data['items'];
    if (items is! List || items.isEmpty) {
      await clearDraft();
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftKey, jsonEncode(data));
    } catch (e, st) {
      LoggerService.e(
        'Error guardando borrador de entrada',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
    }
  }

  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
    } catch (e, st) {
      LoggerService.w(
        'Error limpiando borrador de entrada',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
    }
  }
}
