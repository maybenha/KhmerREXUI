// import 'dart:io';
// import 'package:path_provider/path_provider.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// /// Simple persistent cookie jar backed by SharedPreferences.
// /// Spring session JSESSIONID survives app restarts.
// class CookieStorage {
//   static const _key = 'khmerrex_cookie';
//   static String? _cached;
//
//   Future<String?> load() async {
//     if (_cached != null) return _cached;
//     final prefs = await SharedPreferences.getInstance();
//     _cached = prefs.getString(_key);
//     return _cached;
//   }
//
//   Future<void> save(String? value) async {
//     _cached = value;
//     final prefs = await SharedPreferences.getInstance();
//     if (value == null || value.isEmpty) {
//       await prefs.remove(_key);
//     } else {
//       await prefs.setString(_key, value);
//     }
//   }
//
//   Future<Directory> cacheDir() async => getApplicationSupportDirectory();
// }

import 'package:shared_preferences/shared_preferences.dart';

/// Simple persistent cookie jar backed by SharedPreferences.
/// Spring session JSESSIONID survives app restarts.
class CookieStorage {
  static const _key = 'khmerrex_cookie';
  static String? _cached;

  Future<String?> load() async {
    if (_cached != null) return _cached;
    final prefs = await SharedPreferences.getInstance();
    _cached = prefs.getString(_key);
    return _cached;
  }

  Future<void> save(String? value) async {
    _cached = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == null || value.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, value);
    }
  }
}