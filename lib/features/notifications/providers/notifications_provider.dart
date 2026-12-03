import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/notification_model.dart';
import '../data/notifications_api.dart';
import '../../../features/auth/providers/auth_providers.dart';

final notificationsApiProvider = Provider<NotificationsApi>((ref) {
  return NotificationsApi(ref.watch(apiClientProvider));
});

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, AsyncValue<List<NotificationItem>>>((ref) {
  return NotificationsNotifier(ref.watch(notificationsApiProvider));
});

final unreadCountProvider = Provider<int>((ref) {
  final state = ref.watch(notificationsProvider);
  return state.maybeWhen(
    data: (notifications) => notifications.where((n) => !n.isRead).length,
    orElse: () => 0,
  );
});

class NotificationsNotifier extends StateNotifier<AsyncValue<List<NotificationItem>>> {
  final NotificationsApi _api;
  static const String _cacheKey = 'cached_notifications';

  NotificationsNotifier(this._api) : super(const AsyncValue.loading()) {
    loadNotifications();
  }

  Future<List<NotificationItem>> _readLocalNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      // First-launch helpful safety onboarding alert
      final initial = [
        NotificationItem(
          id: 'notif_welcome_shield',
          type: 'SECURITY',
          title: 'Nirbhaya Safety Network Active',
          message:
              'Offline hardware SOS, 112 ERSS direct dispatch & Live OpenStreetMap are ready on this device.',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      ];
      await _writeLocalNotifications(initial);
      return initial;
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeLocalNotifications(List<NotificationItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode(items.map((n) => n.toJson()).toList()),
      );
    } catch (_) {}
  }

  int get unreadCount {
    return state.maybeWhen(
      data: (notifications) => notifications.where((n) => !n.isRead).length,
      orElse: () => 0,
    );
  }

  Future<void> loadNotifications() async {
    final local = await _readLocalNotifications();
    if (local.isNotEmpty) {
      state = AsyncValue.data(local);
    }

    try {
      final response = await _api.getNotifications().timeout(const Duration(seconds: 3));
      if (response.success && response.data is List) {
        final List<dynamic> data = response.data as List<dynamic>;
        final notifications =
            data.map((e) => NotificationItem.fromJson(e as Map<String, dynamic>)).toList();
        await _writeLocalNotifications(notifications);
        state = AsyncValue.data(notifications);
        return;
      }
    } catch (_) {
      // Offline-first fallback: serve local notifications cleanly
    }

    state = AsyncValue.data(local);
  }

  Future<void> markAsRead(String id) async {
    final current = state.valueOrNull ?? await _readLocalNotifications();
    final updated = current.map((n) {
      if (n.id == id) {
        return n.copyWith(isRead: true, readAt: DateTime.now());
      }
      return n;
    }).toList();
    state = AsyncValue.data(updated);
    await _writeLocalNotifications(updated);

    if (!id.startsWith('notif_')) {
      try {
        await _api.markAsRead(id).timeout(const Duration(seconds: 2));
      } catch (_) {}
    }
  }

  Future<void> markAllAsRead() async {
    final current = state.valueOrNull ?? await _readLocalNotifications();
    final now = DateTime.now();
    final updated = current
        .map((n) => n.copyWith(isRead: true, readAt: n.readAt ?? now))
        .toList();
    state = AsyncValue.data(updated);
    await _writeLocalNotifications(updated);

    try {
      await _api.markAllAsRead().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  Future<void> deleteNotification(String id) async {
    final current = state.valueOrNull ?? await _readLocalNotifications();
    final updated = current.where((n) => n.id != id).toList();
    state = AsyncValue.data(updated);
    await _writeLocalNotifications(updated);

    if (!id.startsWith('notif_')) {
      try {
        await _api.deleteNotification(id).timeout(const Duration(seconds: 2));
      } catch (_) {}
    }
  }
}
