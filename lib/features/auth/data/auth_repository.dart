import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirbhaya/core/services/firebase_sync_service.dart';
import 'package:nirbhaya/features/auth/data/auth_api.dart';
import 'package:nirbhaya/features/auth/domain/user_model.dart';
import 'package:nirbhaya/core/storage/secure_storage.dart';
import 'package:nirbhaya/core/errors/app_exception.dart';

class AuthRepository {
  final AuthApi api;
  final SecureStorageService storage;
  final FirebaseSyncService _firebaseSync = FirebaseSyncService();
  static const String _cachedUserKey = 'cached_user_session';

  AuthRepository(this.api, this.storage);

  fb_auth.FirebaseAuth? get _firebaseAuth {
    try {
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
        return 'Invalid email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return 'Enable Email/Password Sign-in in Firebase Console (Authentication > Sign-in method).';
      case 'network-request-failed':
        return 'Network unavailable. Check your internet connection or use Offline Guest Mode.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }

  Future<UserModel> _hydrateFromFirebaseUser(fb_auth.User fbUser) async {
    final token = await fbUser.getIdToken();
    if (token != null) {
      await storage.saveAccessToken(token);
    }

    ProfileModel? profile = await _firebaseSync.fetchProfile(fbUser.uid);
    profile ??= ProfileModel(
      id: 'profile_${fbUser.uid}',
      userId: fbUser.uid,
      name: fbUser.displayName ?? (fbUser.email?.split('@').first ?? 'Protector'),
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

  Future<UserModel> login(String email, String password) async {
    // 1. Primary authentication via Firebase Auth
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
        // Fallback to REST API only if Firebase Email auth is not enabled yet
        if (e.code != 'operation-not-allowed' && e.code != 'configuration-not-found') {
          throw AppException(_mapFirebaseError(e));
        }
        try {
          return await _loginViaRestApi(email, password);
        } catch (_) {
          throw AppException(_mapFirebaseError(e));
        }
      }
    }

    return await _loginViaRestApi(email, password);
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

  Future<void> register(String email, String password) async {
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
          await _hydrateFromFirebaseUser(credential.user!);
          return;
        }
      } on fb_auth.FirebaseAuthException catch (e) {
        if (e.code != 'operation-not-allowed' && e.code != 'configuration-not-found') {
          throw AppException(_mapFirebaseError(e));
        }
        try {
          await _registerViaRestApi(email, password);
          return;
        } catch (_) {
          throw AppException(_mapFirebaseError(e));
        }
      }
    }

    await _registerViaRestApi(email, password);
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
      }
    }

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
