import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Phone ki local storage (shared_preferences). Jo cheezen backend mein
/// abhi nahi hain (planner tasks, bookmarks, avatar, settings) wo yahan
/// save hoti hain. Koi bhi error aaye to app crash nahi hoti.
class LocalStore {
  LocalStore._();

  static SharedPreferences? _p;

  static Future<SharedPreferences?> _prefs() async {
    try {
      _p ??= await SharedPreferences.getInstance();
      return _p;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> getString(String key) async {
    final p = await _prefs();
    return p?.getString(key);
  }

  static Future<void> setString(String key, String value) async {
    final p = await _prefs();
    await p?.setString(key, value);
  }

  static Future<void> remove(String key) async {
    final p = await _prefs();
    await p?.remove(key);
  }

  /// JSON (Map ya List) padho; na ho ya kharab ho to null.
  static Future<dynamic> getJson(String key) async {
    final s = await getString(key);
    if (s == null || s.isEmpty) return null;
    try {
      return jsonDecode(s);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setJson(String key, Object value) =>
      setString(key, jsonEncode(value));
}
