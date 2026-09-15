import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/refeicao.dart';
import '../models/exercicio.dart';
import '../models/agua.dart';
import '../models/lembrete.dart';
import '../models/peso_log.dart';
import '../models/composicao_corporal.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  static const String _keyUsers = 'calorifit_db_users';
  static const String _keyRefeicoes = 'calorifit_db_refeicoes';
  static const String _keyExercicios = 'calorifit_db_exercicios';
  static const String _keyAguas = 'calorifit_db_aguas';
  static const String _keyLembretes = 'calorifit_db_lembretes';
  static const String _keyPesoLogs = 'calorifit_db_peso_logs';
  static const String _keyComposicoes = 'calorifit_db_composicoes';

  Future<List<Map<String, dynamic>>> _getList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(key);
    if (jsonStr == null || jsonStr.isEmpty) return [];
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _saveList(String key, List<Map<String, dynamic>> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(list));
  }

  String _generateId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${(DateTime.now().microsecond % 1000).toString().padLeft(3, '0')}';
  }

  // ── USERS ──────────────────────────────────────────────
  Future<String> insertUser(User user) async {
    final list = await _getList(_keyUsers);
    final id = user.id?.isNotEmpty == true ? user.id! : _generateId();
    final map = user.toMap();
    map['id'] = id;

    // Se já existir com esse ID, substitui; caso contrário, adiciona
    final idx = list.indexWhere((u) => u['id'] == id);
    if (idx >= 0) {
      list[idx] = map;
    } else {
      list.add(map);
    }

    await _saveList(_keyUsers, list);
    return id;
  }

  Future<User?> getUserByEmail(String email) async {
    final list = await _getList(_keyUsers);
    final normalized = email.trim().toLowerCase();
    for (final item in list) {
      final itemEmail = (item['email'] as String?)?.trim().toLowerCase();
      if (itemEmail == normalized) {
        return User.fromMap(item, id: item['id'] as String?);
      }
    }
    return null;
  }

  Future<User?> getUserById(String id) async {
    final list = await _getList(_keyUsers);
    for (final item in list) {
      if (item['id'] == id) {
        return User.fromMap(item, id: item['id'] as String?);
      }
    }
    return null;
  }

  Future<void> updateUser(User user) async {
    if (user.id == null) return;
    final list = await _getList(_keyUsers);
    final idx = list.indexWhere((u) => u['id'] == user.id);
    final map = user.toMap();
    map['id'] = user.id;
    if (idx >= 0) {
      list[idx] = map;
    } else {
      list.add(map);
    }
    await _saveList(_keyUsers, list);
  }

  // ── REFEIÇÕES ──────────────────────────────────────────
  Future<String> insertRefeicao(Refeicao r) async {
    final list = await _getList(_keyRefeicoes);
    final id = r.id?.isNotEmpty == true ? r.id! : _generateId();
    final map = r.toMap();
    map['id'] = id;
    list.add(map);
    await _saveList(_keyRefeicoes, list);
    return id;
  }

  Future<List<Refeicao>> getRefeicoesByUser(String userId) async {
    final list = await _getList(_keyRefeicoes);
    final filtered = list.where((item) => item['user_id'] == userId).toList();
    filtered.sort((a, b) {
      final da = (a['data'] as String?) ?? '';
      final db = (b['data'] as String?) ?? '';
      return db.compareTo(da); // descending
    });
    return filtered.map((m) => Refeicao.fromMap(m, id: m['id'] as String?)).toList();
  }

  Future<List<Refeicao>> getRefeicoesByDate(String userId, String date) async {
    final list = await _getList(_keyRefeicoes);
    final filtered = list.where((item) {
      final itemUserId = item['user_id'] as String?;
      final itemData = (item['data'] as String?) ?? '';
      return itemUserId == userId && itemData.startsWith(date);
    }).toList();

    filtered.sort((a, b) {
      final da = (a['data'] as String?) ?? '';
      final db = (b['data'] as String?) ?? '';
      return db.compareTo(da); // descending
    });

    return filtered.map((m) => Refeicao.fromMap(m, id: m['id'] as String?)).toList();
  }

  Future<void> deleteRefeicao(String id) async {
    final list = await _getList(_keyRefeicoes);
    list.removeWhere((item) => item['id'] == id);
    await _saveList(_keyRefeicoes, list);
  }

  // ── EXERCÍCIOS ─────────────────────────────────────────
  Future<String> insertExercicio(Exercicio e) async {
    final list = await _getList(_keyExercicios);
    final id = e.id?.isNotEmpty == true ? e.id! : _generateId();
    final map = e.toMap();
    map['id'] = id;
    list.add(map);
    await _saveList(_keyExercicios, list);
    return id;
  }

  Future<List<Exercicio>> getExerciciosByUser(String userId) async {
    final list = await _getList(_keyExercicios);
    final filtered = list.where((item) => item['user_id'] == userId).toList();
    filtered.sort((a, b) {
      final da = (a['data'] as String?) ?? '';
      final db = (b['data'] as String?) ?? '';
      return db.compareTo(da); // descending
    });
    return filtered.map((m) => Exercicio.fromMap(m, id: m['id'] as String?)).toList();
  }

  Future<List<Exercicio>> getExerciciosByDate(String userId, String date) async {
    final list = await _getList(_keyExercicios);
    final filtered = list.where((item) {
      final itemUserId = item['user_id'] as String?;
      final itemData = (item['data'] as String?) ?? '';
      return itemUserId == userId && itemData.startsWith(date);
    }).toList();

    filtered.sort((a, b) {
      final da = (a['data'] as String?) ?? '';
      final db = (b['data'] as String?) ?? '';
      return db.compareTo(da); // descending
    });

    return filtered.map((m) => Exercicio.fromMap(m, id: m['id'] as String?)).toList();
  }

  Future<void> deleteExercicio(String id) async {
    final list = await _getList(_keyExercicios);
    list.removeWhere((item) => item['id'] == id);
    await _saveList(_keyExercicios, list);
  }

  // ── ÁGUA ───────────────────────────────────────────────
  Future<String> insertAgua(Agua a) async {
    final list = await _getList(_keyAguas);
    final id = a.id?.isNotEmpty == true ? a.id! : _generateId();
    final map = a.toMap();
    map['id'] = id;
    list.add(map);
    await _saveList(_keyAguas, list);
    return id;
  }

  Future<List<Agua>> getAguaByDate(String userId, String date) async {
    final list = await _getList(_keyAguas);
    final filtered = list.where((item) {
      final itemUserId = item['user_id'] as String?;
      final itemData = (item['data'] as String?) ?? '';
      return itemUserId == userId && itemData.startsWith(date);
    }).toList();

    return filtered.map((m) => Agua.fromMap(m, id: m['id'] as String?)).toList();
  }

  Future<List<Agua>> getAguaByUser(String userId) async {
    final list = await _getList(_keyAguas);
    final filtered = list.where((item) => item['user_id'] == userId).toList();
    return filtered.map((m) => Agua.fromMap(m, id: m['id'] as String?)).toList();
  }

  // ── LEMBRETES ──────────────────────────────────────────
  Future<String> insertLembrete(Lembrete l) async {
    final list = await _getList(_keyLembretes);
    final id = l.id?.isNotEmpty == true ? l.id! : _generateId();
    final map = l.toMap();
    map['id'] = id;
    list.add(map);
    await _saveList(_keyLembretes, list);
    return id;
  }

  Future<List<Lembrete>> getLembretesByUser(String userId) async {
    final list = await _getList(_keyLembretes);
    final filtered = list.where((item) => item['user_id'] == userId).toList();
    return filtered.map((m) => Lembrete.fromMap(m, id: m['id'] as String?)).toList();
  }

  Future<void> updateLembrete(Lembrete l) async {
    if (l.id == null) return;
    final list = await _getList(_keyLembretes);
    final idx = list.indexWhere((item) => item['id'] == l.id);
    final map = l.toMap();
    map['id'] = l.id;
    if (idx >= 0) {
      list[idx] = map;
      await _saveList(_keyLembretes, list);
    }
  }

  Future<void> deleteLembrete(String id) async {
    final list = await _getList(_keyLembretes);
    list.removeWhere((item) => item['id'] == id);
    await _saveList(_keyLembretes, list);
  }

  // ── PESO LOG ───────────────────────────────────────────
  Future<String> insertPesoLog(PesoLog p) async {
    final list = await _getList(_keyPesoLogs);
    final id = p.id?.isNotEmpty == true ? p.id! : _generateId();
    final map = p.toMap();
    map['id'] = id;
    list.add(map);
    await _saveList(_keyPesoLogs, list);
    return id;
  }

  Future<List<PesoLog>> getPesoLogsByUser(String userId) async {
    final list = await _getList(_keyPesoLogs);
    final filtered = list.where((item) => item['user_id'] == userId).toList();
    filtered.sort((a, b) {
      final da = (a['data_crua'] as String?) ?? (a['data'] as String?) ?? '';
      final db = (b['data_crua'] as String?) ?? (b['data'] as String?) ?? '';
      return da.compareTo(db); // ascending
    });
    return filtered.map((m) => PesoLog.fromMap(m, id: m['id'] as String?)).toList();
  }

  // ── CHART DATA ─────────────────────────────────────────
  Future<Map<String, int>> getCaloriasPorDia(String userId, String tipo) async {
    final key = tipo == 'refeicoes' ? _keyRefeicoes : _keyExercicios;
    final list = await _getList(key);
    final filtered = list.where((item) => item['user_id'] == userId).toList();

    final Map<String, int> grouped = {};
    for (final item in filtered) {
      final dataStr = item['data'] as String?;
      final calorias = (item['calorias'] as num?)?.toInt();

      if (dataStr != null && dataStr.length >= 10 && calorias != null) {
        final dia = dataStr.substring(0, 10);
        grouped[dia] = (grouped[dia] ?? 0) + calorias;
      }
    }

    final sortedKeys = grouped.keys.toList()..sort();
    final Map<String, int> sortedGrouped = {};
    for (final k in sortedKeys) {
      sortedGrouped[k] = grouped[k]!;
    }

    return sortedGrouped;
  }

  // ── COMPOSIÇÃO CORPORAL ────────────────────────────────────────────

  Future<String> insertComposicao(ComposicaoCorporal c) async {
    final list = await _getList(_keyComposicoes);
    final id = c.id?.isNotEmpty == true ? c.id! : _generateId();
    final map = c.toMap();
    map['id'] = id;
    list.add(map);
    await _saveList(_keyComposicoes, list);
    return id;
  }

  Future<List<ComposicaoCorporal>> getComposicoesByUser(String userId) async {
    final list = await _getList(_keyComposicoes);
    final filtered =
        list.where((item) => item['user_id'] == userId).toList();
    filtered.sort((a, b) {
      final da = (a['data_crua'] as String?) ?? '';
      final db = (b['data_crua'] as String?) ?? '';
      return da.compareTo(db); // ascending (mais antigo primeiro)
    });
    return filtered
        .map((m) => ComposicaoCorporal.fromMap(m, id: m['id'] as String?))
        .toList();
  }

  Future<void> deleteComposicao(String id) async {
    final list = await _getList(_keyComposicoes);
    list.removeWhere((item) => item['id'] == id);
    await _saveList(_keyComposicoes, list);
  }
}
