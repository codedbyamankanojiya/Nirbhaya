import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirbhaya/features/auth/providers/auth_providers.dart';
import 'package:nirbhaya/features/uploads/data/uploads_api.dart';
import 'package:nirbhaya/features/uploads/domain/upload_model.dart';

final uploadsApiProvider = Provider<UploadsApi>((ref) {
  return UploadsApi(ref.watch(apiClientProvider));
});

class UploadsNotifier extends StateNotifier<AsyncValue<List<UploadedMedia>>> {
  final UploadsApi _api;
  static const String cacheKey = 'cached_evidence_uploads';

  UploadsNotifier(this._api) : super(const AsyncValue.loading()) {
    loadUploads();
  }

  Future<List<UploadedMedia>> _readLocalVault() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .map((e) => UploadedMedia.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _writeLocalVault(List<UploadedMedia> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        cacheKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  String _inferType(String filePath) {
    final lower = filePath.toLowerCase();
    if (lower.endsWith('.mp4') || lower.endsWith('.mov') || lower.endsWith('.mkv')) {
      return 'video';
    }
    if (lower.endsWith('.m4a') || lower.endsWith('.mp3') || lower.endsWith('.wav') || lower.endsWith('.aac')) {
      return 'audio';
    }
    return 'image';
  }

  Future<void> loadUploads() async {
    final localItems = await _readLocalVault();
    if (localItems.isNotEmpty) {
      state = AsyncValue.data(localItems);
    }

    try {
      final response = await _api.getUploads().timeout(const Duration(seconds: 3));
      if (response.success && response.data is List) {
        final List<dynamic> data = response.data as List<dynamic>;
        final remote = data.map((e) => UploadedMedia.fromJson(e as Map<String, dynamic>)).toList();
        await _writeLocalVault(remote);
        state = AsyncValue.data(remote);
        return;
      }
    } catch (_) {
      // Offline vault fallback
    }

    state = AsyncValue.data(localItems);
  }

  Future<void> uploadFile(String filePath) async {
    final file = File(filePath);
    final size = await file.exists() ? await file.length() : 0;
    final mediaType = _inferType(filePath);

    UploadedMedia newEntry = UploadedMedia(
      id: 'ev_${DateTime.now().millisecondsSinceEpoch}',
      url: filePath,
      type: mediaType,
      size: size,
      publicId: filePath,
      createdAt: DateTime.now(),
    );

    try {
      final response = await _api.uploadFile(file).timeout(const Duration(seconds: 4));
      if (response.success && response.data is Map<String, dynamic>) {
        newEntry = UploadedMedia.fromJson(response.data as Map<String, dynamic>);
      }
    } catch (_) {
      // Preserve in local sandboxed vault when backend is absent/offline
    }

    final current = await _readLocalVault();
    final updated = [newEntry, ...current];
    await _writeLocalVault(updated);
    state = AsyncValue.data(updated);
  }

  Future<void> deleteUpload(String id) async {
    if (!id.startsWith('ev_')) {
      try {
        await _api.deleteUpload(id).timeout(const Duration(seconds: 3));
      } catch (_) {}
    }

    final current = await _readLocalVault();
    final updated = current.where((u) => u.id != id).toList();
    await _writeLocalVault(updated);
    state = AsyncValue.data(updated);
  }
}

final uploadsProvider =
    StateNotifierProvider<UploadsNotifier, AsyncValue<List<UploadedMedia>>>((ref) {
  return UploadsNotifier(ref.watch(uploadsApiProvider));
});
