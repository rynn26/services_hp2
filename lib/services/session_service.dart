import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Menyimpan session login user ke SharedPreferences
class SessionService {
  static const _keyRole  = 'user_role';
  static const _keyName  = 'user_name';
  static const _keyId    = 'user_id';
  static const _keyPhone = 'user_phone';
  static const _keyEmail = 'user_email';

  // Role constants
  static const roleAdmin      = 'admin';
  static const roleTechnician = 'teknisi';

  /// Simpan session setelah login berhasil
  static Future<void> saveSession({
    required String role,
    required String name,
    String id    = '',
    String phone = '',
    String email = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRole,  role);
    await prefs.setString(_keyName,  name);
    await prefs.setString(_keyId,    id);
    await prefs.setString(_keyPhone, phone);
    await prefs.setString(_keyEmail, email);
  }

  /// Baca role yang sedang login
  static Future<String?> getRole() async {
    // Validasi: pastikan Supabase session masih aktif
    final supaUser = Supabase.instance.client.auth.currentUser;
    if (supaUser == null) {
      // Session Supabase sudah habis — hapus local session
      await clearSession();
      return null;
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRole);
  }

  /// Baca nama user yang login
  static Future<String> getName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyName) ?? 'User';
  }

  /// Baca ID user (untuk filter servis teknisi)
  static Future<String> getId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyId) ?? '';
  }

  /// Baca email user
  static Future<String> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyEmail) ?? '';
  }

  /// Baca nomor HP (untuk teknisi)
  static Future<String> getPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPhone) ?? '';
  }

  /// Cek apakah sudah login (SharedPrefs + Supabase session)
  static Future<bool> isLoggedIn() async {
    final supaUser = Supabase.instance.client.auth.currentUser;
    if (supaUser == null) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_keyRole);
  }

  /// Hapus session (logout dari Supabase + hapus local)
  static Future<void> clearSession() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
