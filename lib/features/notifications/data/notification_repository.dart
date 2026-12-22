import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/notification_model.dart';
import '../services/notification_voice_service.dart';
import 'admin_messages_provider.dart';

final Set<String> _announcedAdminMessageIds = <String>{};
final Set<int> _handledServerNotificationIds = <int>{};
bool _initialNotifSnapshotLoaded = false;

Future<void> announceNewAdminMessages({
  required NotificationVoiceService voiceService,
  required VoiceSettings voiceSettings,
  required List<AdminDirectMessage> messages,
}) async {
  final unread = messages
      .where((m) => !m.isRead && !_announcedAdminMessageIds.contains(m.id))
      .toList();
  if (unread.isEmpty) return;

  for (final m in unread) {
    _announcedAdminMessageIds.add(m.id);
  }

  final latest = unread.first;
  await voiceService.announceIfEnabled(
    voiceSettings,
    title: latest.title,
    body: latest.body,
    type: 'MESSAGE',
  );
}

class NotificationRepository {
  final ApiClient api;
  NotificationRepository(this.api);

  Future<List<AppNotification>> list() async {
    final res = await api.get('/api/notifications');
    if (res.statusCode != 200) throw Exception('Failed ${res.statusCode}');
    return (res.data as List)
        .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<int> unreadCount() async {
    try {
      final res = await api.get('/api/notifications/unread-count');
      if (res.statusCode != 200) return 0;
      return ((res.data as Map<String, dynamic>)['count'] as num).toInt();
    } catch (_) {
      return 0;
    }
  }

  Future<void> markRead(int id) async {
    await api.patch('/api/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await api.patch('/api/notifications/read-all');
  }
}

final notificationRepositoryProvider =
FutureProvider<NotificationRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return NotificationRepository(api);
});

final notificationsProvider = FutureProvider<List<AppNotification>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) {
    _handledServerNotificationIds.clear();
    _initialNotifSnapshotLoaded = false;
    return const <AppNotification>[];
  }
  final repo = await ref.watch(notificationRepositoryProvider.future);
  return repo.list();
});

final unreadCountProvider = FutureProvider<int>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) {
    _announcedAdminMessageIds.clear();
    _handledServerNotificationIds.clear();
    _initialNotifSnapshotLoaded = false;
    return 0;
  }

  final timer = Timer(const Duration(seconds: 5), () {
    ref.invalidateSelf();
  });
  ref.onDispose(timer.cancel);

  final repo = await ref.watch(notificationRepositoryProvider.future);
  final notifUnread = await repo.unreadCount();

  // Keep notifications list fresh when new unread notifications arrive
  ref.invalidate(notificationsProvider);

  int adminMsgUnread = 0;
  try {
    final msgRepo = await ref.read(adminMessageRepositoryProvider.future);
    final msgs = await msgRepo.listForCurrentUser();
    adminMsgUnread = msgs.where((m) => !m.isRead).length;

    await announceNewAdminMessages(
      voiceService: ref.read(notificationVoiceServiceProvider),
      voiceSettings: ref.read(voiceSettingsProvider),
      messages: msgs,
    );
  } catch (_) {}

  return notifUnread + adminMsgUnread;
});

/// App-wide relay that speaks every newly-arrived server notification
/// (TRANSACTION, BUDGET, GOAL, SECURITY) exactly once, using the user's
/// chosen language. Watch this from MainShell so it stays alive for the
/// whole session.
final notificationVoiceRelayProvider = Provider<void>((ref) {
  ref.listen<AsyncValue<List<AppNotification>>>(notificationsProvider,
          (prev, next) async {
        final list = next.valueOrNull;
        if (list == null || list.isEmpty) return;

        // On first snapshot after login, mark existing notifications as seen
        // (unless created in the last 15 seconds) so old alerts don't spam on launch.
        if (!_initialNotifSnapshotLoaded) {
          _initialNotifSnapshotLoaded = true;
          final now = DateTime.now();
          for (final n in list) {
            if (now.difference(n.createdAt).inSeconds > 15) {
              _handledServerNotificationIds.add(n.id);
            }
          }
        }

        final newOnes = list
            .where((n) => !_handledServerNotificationIds.contains(n.id))
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));

        if (newOnes.isEmpty) return;

        for (final n in newOnes) {
          _handledServerNotificationIds.add(n.id);
        }

        final voiceSvc = ref.read(notificationVoiceServiceProvider);
        final voiceSettings = ref.read(voiceSettingsProvider);

        for (final n in newOnes) {
          if (!n.read) {
            await voiceSvc.handleNewServerNotification(n, voiceSettings);
          }
        }
      });
});