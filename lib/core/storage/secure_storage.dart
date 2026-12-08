import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecureStorageService {
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
  );

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _fallbackAccessKey = 'fallback_access_token';
  static const _fallbackRefreshKey = 'fallback_refresh_token';

  Future<void> saveAccessToken(String token) async {
    try {
      await _storage.write(key: _accessTokenKey, value: token);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_fallbackAccessKey, token);
    }
  }

  Future<void> saveRefreshToken(String token) async {
    try {
      await _storage.write(key: _refreshTokenKey, value: token);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_fallbackRefreshKey, token);
    }
  }

  Future<String?> getAccessToken() async {
    try {
      final value = await _storage.read(key: _accessTokenKey);
      if (value != null) return value;
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_fallbackAccessKey);
  }

  Future<String?> getRefreshToken() async {
    try {
      final value = await _storage.read(key: _refreshTokenKey);
      if (value != null) return value;
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_fallbackRefreshKey);
  }

  Future<void> clearTokens() async {
    try {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_fallbackAccessKey);
    await prefs.remove(_fallbackRefreshKey);
  }
}
