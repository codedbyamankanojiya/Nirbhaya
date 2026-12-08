import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirbhaya/core/services/firebase_sync_service.dart';
import 'package:nirbhaya/features/auth/data/auth_api.dart';
import 'package:nirbhaya/features/auth/domain/user_model.dart';
import 'package:nirbhaya/firebase_options.dart';
import 'package:nirbhaya/core/storage/secure_storage.dart';
import 'package:nirbhaya/core/errors/app_exception.dart';

class AuthRepository {
  final AuthApi api;
  final SecureStorageService storage;
  final FirebaseSyncService _firebaseSync = FirebaseSyncService();
  final Dio _identityDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
  static const String _cachedUserKey = 'cached_user_session';

  AuthRepository(this.api, this.storage);

  fb_auth.FirebaseAuth? get _firebaseAuth {
    try {
      if (Firebase.apps.isEmpty) return null;
      return fb_auth.FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveCachedUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cachedUserKey, jsonEncode(user.toJson()));
  }

  Future<UserModel?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_cachedUserKey);
    if (data != null) {
      try {
        return UserModel.fromJson(jsonDecode(data) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<void> _clearCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachedUserKey);
    await prefs.remove('cached_profile');
  }

  String _mapFirebaseError(fb_auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password. New here? Tap "Register Now" below to create an account first.';
      case 'email-already-in-use':
        return 'An account already exists with this email. Try Sign In instead.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return 'Enable Email/Password Sign-in in Firebase Console (Authentication > Sign-in method).';
      case 'network-request-failed':
        return 'Network unavailable. Check your internet connection or use Offline Guest Mode.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'internal-error':
      case 'unknown':
        return e.message?.isNotEmpty == true
            ? e.message!
            : 'Authentication service encountered a temporary error (${e.code}).';
      default:
        return e.message?.isNotEmpty == true
            ? e.message!
            : 'Authentication failed (${e.code}).';
    }
  }

  String _mapIdentityRestError(String rawMessage) {
    final code = rawMessage.toUpperCase();
    if (code.contains('EMAIL_NOT_FOUND') ||
        code.contains('INVALID_PASSWORD') ||
        code.contains('INVALID_LOGIN_CREDENTIALS')) {
      return 'Invalid email or password. New here? Tap "Register Now" below to create an account first.';
    }
    if (code.contains('INVALID_EMAIL')) {
      return 'Please enter a valid email address.';
    }
    if (code.contains('EMAIL_EXISTS')) {
      return 'An account already exists with this email. Try Sign In instead.';
    }
    if (code.contains('WEAK_PASSWORD')) {
      return 'Password is too weak. Use at least 6 characters.';
    }
    if (code.contains('USER_DISABLED')) {
      return 'This account has been disabled.';
    }
    if (code.contains('OPERATION_NOT_ALLOWED') || code.contains('CONFIGURATION_NOT_FOUND')) {
      return 'Enable Email/Password Sign-in in Firebase Console (Authentication > Sign-in method).';
    }
    if (code.contains('TOO_MANY_ATTEMPTS_TRY_LATER')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    return rawMessage;
  }

  bool _shouldTryFirebaseRestFallback(String code) {
    return const {
      'internal-error',
      'unknown',
      'captcha-check-failed',
      'missing-client-identifier',
      'app-not-authorized',
      'invalid-app-credential',
    }.contains(code);
  }

  Future<UserModel> _hydrateFromFirebaseUser(fb_auth.User fbUser) async {
    try {
      final token = await fbUser.getIdToken();
      if (token != null) {
        await storage.saveAccessToken(token);
      }
    } catch (_) {
      // Never block login if secure keystore storage is unavailable
    }

    ProfileModel? profile;
    try {
      profile = await _firebaseSync.fetchProfile(fbUser.uid);
    } catch (_) {}

    profile ??= ProfileModel(
      id: 'profile_${fbUser.uid}',
      userId: fbUser.uid,
      name: (fbUser.displayName != null && fbUser.displayName!.isNotEmpty)
          ? fbUser.displayName!
          : (fbUser.email?.split('@').first ?? 'Protector'),
      emergencyEmail: fbUser.email,
    );

    final user = UserModel(
      id: fbUser.uid,
      email: fbUser.email ?? '',
      role: 'USER',
      profile: profile,
    );
    await _saveCachedUser(user);
    return user;
  }

  Future<UserModel> _signInViaFirebaseRest(String email, String password) async {
    try {
      final apiKey = DefaultFirebaseOptions.android.apiKey;
      final res = await _identityDio.post(
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey',
        data: {
          'email': email,
          'password': password,
          'returnSecureToken': true,
        },
      );
      final data = res.data as Map<String, dynamic>;
      final uid = data['localId'] as String;
      final idToken = data['idToken'] as String?;
      final refreshToken = data['refreshToken'] as String?;
      if (idToken != null) await storage.saveAccessToken(idToken);
      if (refreshToken != null) await storage.saveRefreshToken(refreshToken);

      ProfileModel? profile;
      try {
        profile = await _firebaseSync.fetchProfile(uid);
      } catch (_) {}

      profile ??= ProfileModel(
        id: 'profile_$uid',
        userId: uid,
        name: email.split('@').first,
        emergencyEmail: email,
      );

      final user = UserModel(
        id: uid,
        email: data['email'] as String? ?? email,
        role: 'USER',
        profile: profile,
      );
      await _saveCachedUser(user);
      return user;
    } on DioException catch (e) {
      final errMsg = e.response?.data?['error']?['message']?.toString();
      if (errMsg != null && errMsg.isNotEmpty) {
        throw AppException(_mapIdentityRestError(errMsg));
      }
      throw AppException(
        'Network unavailable. Check your internet connection or use Offline Guest Mode.',
      );
    }
  }

  Future<UserModel> _registerViaFirebaseRest(String email, String password) async {
    try {
      final apiKey = DefaultFirebaseOptions.android.apiKey;
      final res = await _identityDio.post(
        'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey',
        data: {
          'email': email,
          'password': password,
          'returnSecureToken': true,
        },
      );
      final data = res.data as Map<String, dynamic>;
      final uid = data['localId'] as String;
      final idToken = data['idToken'] as String?;
      final refreshToken = data['refreshToken'] as String?;
      if (idToken != null) await storage.saveAccessToken(idToken);
      if (refreshToken != null) await storage.saveRefreshToken(refreshToken);

      final initialProfile = ProfileModel(
        id: 'profile_$uid',
        userId: uid,
        name: email.split('@').first,
        emergencyEmail: email,
      );
      await _firebaseSync.syncProfile(initialProfile);

      final user = UserModel(
        id: uid,
        email: data['email'] as String? ?? email,
        role: 'USER',
        profile: initialProfile,
      );
      await _saveCachedUser(user);
      return user;
    } on DioException catch (e) {
      final errMsg = e.response?.data?['error']?['message']?.toString();
      if (errMsg != null && errMsg.isNotEmpty) {
        throw AppException(_mapIdentityRestError(errMsg));
      }
      throw AppException(
        'Network unavailable. Check your internet connection or try again.',
      );
    }
  }

  Future<UserModel> login(String email, String password) async {
    // 1. Primary authentication via native Firebase Auth SDK
    final fbAuth = _firebaseAuth;
    if (fbAuth != null) {
      try {
        final credential = await fbAuth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (credential.user != null) {
          return await _hydrateFromFirebaseUser(credential.user!);
        }
      } on fb_auth.FirebaseAuthException catch (e) {
        if (e.code == 'operation-not-allowed' || e.code == 'configuration-not-found') {
          try {
            return await _loginViaRestApi(email, password);
          } catch (_) {
            throw AppException(_mapFirebaseError(e));
          }
        }
        if (_shouldTryFirebaseRestFallback(e.code)) {
          return await _signInViaFirebaseRest(email, password);
        }
        throw AppException(_mapFirebaseError(e));
      } on PlatformException {
        return await _signInViaFirebaseRest(email, password);
      } catch (_) {
        // Handle plugin/Pigeon platform exceptions seamlessly via Identity Toolkit REST
        return await _signInViaFirebaseRest(email, password);
      }
    }

    // 2. Firebase Identity Toolkit REST fallback (works when native SDK is unavailable)
    try {
      return await _signInViaFirebaseRest(email, password);
    } on AppException {
      rethrow;
    } catch (_) {
      return await _loginViaRestApi(email, password);
    }
  }

  Future<UserModel> _loginViaRestApi(String email, String password) async {
    try {
      final response = await api.login(email, password);
      if (response.success) {
        final data = response.data as Map<String, dynamic>;
        await storage.saveAccessToken(data['accessToken'] as String);
        await storage.saveRefreshToken(data['refreshToken'] as String);
        final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        await _saveCachedUser(user);
        return user;
      } else {
        throw AppException(response.message);
      }
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException('An error occurred during login');
    }
  }

  Future<UserModel> register(String email, String password) async {
    final fbAuth = _firebaseAuth;
    if (fbAuth != null) {
      try {
        final credential = await fbAuth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (credential.user != null) {
          final initialProfile = ProfileModel(
            id: 'profile_${credential.user!.uid}',
            userId: credential.user!.uid,
            name: email.split('@').first,
            emergencyEmail: email,
          );
          await _firebaseSync.syncProfile(initialProfile);
          return await _hydrateFromFirebaseUser(credential.user!);
        }
      } on fb_auth.FirebaseAuthException catch (e) {
        if (e.code == 'operation-not-allowed' || e.code == 'configuration-not-found') {
          try {
            await _registerViaRestApi(email, password);
            return await _loginViaRestApi(email, password);
          } catch (_) {
            throw AppException(_mapFirebaseError(e));
          }
        }
        if (_shouldTryFirebaseRestFallback(e.code)) {
          return await _registerViaFirebaseRest(email, password);
        }
        throw AppException(_mapFirebaseError(e));
      } on PlatformException {
        return await _registerViaFirebaseRest(email, password);
      } catch (_) {
        return await _registerViaFirebaseRest(email, password);
      }
    }

    try {
      return await _registerViaFirebaseRest(email, password);
    } on AppException {
      rethrow;
    } catch (_) {
      await _registerViaRestApi(email, password);
      return await _loginViaRestApi(email, password);
    }
  }

  Future<void> _registerViaRestApi(String email, String password) async {
    try {
      final response = await api.register(email, password);
      if (!response.success) {
        throw AppException(response.message);
      }
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException('An error occurred during registration');
    }
  }

  Future<void> logout() async {
    try {
      await _firebaseAuth?.signOut();
    } catch (_) {}

    try {
      final refreshToken = await storage.getRefreshToken();
      if (refreshToken != null) {
        await api.logout(refreshToken);
      }
    } catch (_) {
    } finally {
      await storage.clearTokens();
      await _clearCachedUser();
    }
  }

  Future<UserModel?> tryAutoLogin() async {
    try {
      // Check active Firebase Auth session first
      final fbUser = _firebaseAuth?.currentUser;
      if (fbUser != null) {
        return await _hydrateFromFirebaseUser(fbUser);
      }

      final accessToken = await storage.getAccessToken();
      final refreshToken = await storage.getRefreshToken();
      if (refreshToken == null && accessToken == null) {
        return null;
      }

      final cached = await getCachedUser();

      if (refreshToken != null) {
        try {
          final refreshResponse = await api.refreshToken(refreshToken);
          if (refreshResponse.success) {
            final data = refreshResponse.data as Map<String, dynamic>;
            await storage.saveAccessToken(data['accessToken'] as String);
            await storage.saveRefreshToken(data['refreshToken'] as String);
            final liveUser = await loadProfile();
            await _saveCachedUser(liveUser);
            return liveUser;
          }
        } catch (_) {
          if (cached != null) return cached;
        }
      }

      return cached;
    } catch (_) {
      return await getCachedUser();
    }
  }

  Future<UserModel> loadProfile() async {
    final fbUser = _firebaseAuth?.currentUser;
    if (fbUser != null) {
      return await _hydrateFromFirebaseUser(fbUser);
    }

    try {
      final response = await api.getProfile();
      if (response.success) {
        final user = UserModel.fromJson(response.data as Map<String, dynamic>);
        await _saveCachedUser(user);
        return user;
      } else {
        throw AppException(response.message);
      }
    } catch (e) {
      final cached = await getCachedUser();
      if (cached != null) return cached;
      if (e is AppException) rethrow;
      throw AppException('An error occurred while loading profile');
    }
  }

  Future<void> forgotPassword(String email) async {
    final fbAuth = _firebaseAuth;
    if (fbAuth != null) {
      try {
        await fbAuth.sendPasswordResetEmail(email: email);
        return;
      } on fb_auth.FirebaseAuthException catch (e) {
        if (e.code != 'operation-not-allowed' && e.code != 'configuration-not-found') {
          throw AppException(_mapFirebaseError(e));
        }
      } catch (_) {}
    }

    try {
      final apiKey = DefaultFirebaseOptions.android.apiKey;
      await _identityDio.post(
        'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$apiKey',
        data: {
          'requestType': 'PASSWORD_RESET',
          'email': email,
        },
      );
      return;
    } on DioException catch (e) {
      final errMsg = e.response?.data?['error']?['message']?.toString();
      if (errMsg != null && errMsg.isNotEmpty) {
        throw AppException(_mapIdentityRestError(errMsg));
      }
    } catch (_) {}

    try {
      final response = await api.forgotPassword(email);
      if (!response.success) {
        throw AppException(response.message);
      }
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException('Could not send password reset email.');
    }
  }

  Future<void> resetPassword(String email, String token, String newPassword) async {
    try {
      final response = await api.resetPassword(email, token, newPassword);
      if (!response.success) {
        throw AppException(response.message);
      }
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException('Could not reset password');
    }
  }
}
