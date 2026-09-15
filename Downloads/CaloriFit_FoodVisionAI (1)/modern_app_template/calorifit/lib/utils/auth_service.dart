import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../models/user.dart';

class AuthService {
  static const _keyUserId = 'logged_user_id';

  static String hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  static Future<User?> login(String email, String senha) async {
    final user = await DatabaseHelper.instance.getUserByEmail(email);
    if (user == null) return null;
    if (user.passwordHash != hashPassword(senha)) return null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, user.id!);
    return user;
  }

  static Future<User?> register({
    required String email,
    required String senha,
    required String nome,
    required int idade,
    required double peso,
    required double altura,
    required String sexo,
    String? objetivo,
    String? anotacoes,
  }) async {
    final existing = await DatabaseHelper.instance.getUserByEmail(email);
    if (existing != null) return null;

    final user = User(
      email: email,
      passwordHash: hashPassword(senha),
      nome: nome,
      idade: idade,
      peso: peso,
      altura: altura,
      sexo: sexo,
      objetivo: objetivo,
      anotacoes: anotacoes,
    );
    final id = await DatabaseHelper.instance.insertUser(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, id);
    return await DatabaseHelper.instance.getUserById(id);
  }

  static Future<User?> loginAsGuest() async {
    const email = 'visitante@calorifit.com';
    final existing = await DatabaseHelper.instance.getUserByEmail(email);
    if (existing != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyUserId, existing.id!);
      return existing;
    }

    final user = User(
      email: email,
      passwordHash: hashPassword('visitante123'),
      nome: 'Visitante',
      idade: 25,
      peso: 70.0,
      altura: 175.0,
      sexo: 'M',
      objetivo: 'Manter Peso',
      anotacoes: 'Conta de visitante',
    );
    final id = await DatabaseHelper.instance.insertUser(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, id);
    return await DatabaseHelper.instance.getUserById(id);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
  }

  static Future<User?> getLoggedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_keyUserId);
    if (id == null) return null;
    return DatabaseHelper.instance.getUserById(id);
  }
}
