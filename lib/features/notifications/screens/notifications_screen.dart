import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/translation_provider.dart';
import '../data/admin_messages_provider.dart';
import '../data/notification_repository.dart';
import '../models/notification_model.dart';
import '../services/notification_voice_service.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen>
    with WidgetsBindingObserver {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  String _typeFilter = 'ALL';
  Timer? _autoRefreshTimer;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  String get _dateLocale =>
      ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      _refreshAll();
      await _checkAndSpeakAdminMessages();
    });
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _refreshAll();
    });
  }

  Future<void> _checkAndSpeakAdminMessages() async {
    try {
      final msgs = await ref.read(userAdminMessagesProvider.future);
      if (!mounted) return;
      await announceNewAdminMessages(
        voiceService: ref.read(notificationVoiceServiceProvider),
        voiceSettings: ref.read(voiceSettingsProvider),
        messages: msgs,
      );
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshAll();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(notificationsProvider);
    ref.invalidate(userAdminMessagesProvider);
    ref.invalidate(unreadCountProvider);
  }

  Future<void> _speakOrWarn(
      Future<bool> Function() play, VoiceLanguage lang) async {
    final ok = await play();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TrText(
            'Unable to play voice alert right now. Please check your connection.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<AdminDirectMessage>>>(
      userAdminMessagesProvider,
          (_, next) {
        final msgs = next.valueOrNull;
        if (msgs != null && msgs.isNotEmpty) {
          announceNewAdminMessages(
            voiceService: ref.read(notificationVoiceServiceProvider),
            voiceSettings: ref.read(voiceSettingsProvider),
            messages: msgs,
          );
        }
      },
    );
    final async = ref.watch(notificationsProvider);
    final adminMsgs = ref.watch(userAdminMessagesProvider).valueOrNull ??
        const <AdminDirectMessage>[];
    final voice = ref.watch(voiceSettingsProvider);
    final voiceSvc = ref.read(notificationVoiceServiceProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const TrText(
          'Notifications',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _tr(
                voice.enabled ? 'Mute Voice Alerts' : 'Enable Voice Alerts'),
            icon: Icon(
              voice.enabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: voice.enabled ? _buttonGreen : Colors.white54,
            ),
            onPressed: () => ref
                .read(voiceSettingsProvider.notifier)
                .setEnabled(!voice.enabled),
          ),
          TextButton.icon(
            onPressed: () async {
              final repo =
              await ref.read(notificationRepositoryProvider.future);
              await repo.markAllRead();

              final unreadMsgs = adminMsgs.where((m) => !m.isRead).toList();
              if (unreadMsgs.isNotEmpty) {
                try {
                  final msgRepo =
                  await ref.read(adminMessageRepositoryProvider.future);
                  for (final m in unreadMsgs) {
                    await msgRepo.markRead(m.id);
                  }
                } catch (_) {}
              }
              _refreshAll();
            },
            icon: Icon(Icons.done_all, color: _buttonGreen, size: 18),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: TrText(
                'Mark all read',
                maxLines: 1,
                style: TextStyle(
                    color: _buttonGreen, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                Container(color: _darkGreen),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _darkGreen.withOpacity(0.90),
                  _darkGreen.withOpacity(0.75),
                  _lightGreen.withOpacity(0.45),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: async.when(
              skipLoadingOnReload: true,
              loading: () => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          color: Colors.redAccent, size: 56),
                      const SizedBox(height: 12),
                      Text(
                        '${_tr('Failed to load notifications')}: $e',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _refreshAll,
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        label: const TrText('Retry',
                            style: TextStyle(color: Colors.white)),
                        style: FilledButton.styleFrom(
                            backgroundColor: _buttonGreen),
                      ),
                    ],
                  ),
                ),
              ),
              data: (items) {
                final combined = <_FeedEntry>[
                  ...items.map((n) => _FeedEntry.notif(n)),
                  ...adminMsgs.map((m) => _FeedEntry.adminMsg(m)),
                ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                final unreadTotal = combined.where((e) => !e.read).length;
                final filtered =
                combined.where((e) => e.matchesFilter(_typeFilter)).toList();

                return RefreshIndicator(
                  color: Colors.white,
                  backgroundColor: _darkGreen,
                  onRefresh: () async => _refreshAll(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, top: 10, bottom: 40),
                    children: [
                      _summaryBanner(combined.length, unreadTotal),
                      const SizedBox(height: 12),
                      _voiceConfigCard(voice, voiceSvc),
                      const SizedBox(height: 12),
                      _filterChips(),
                      const SizedBox(height: 14),
                      if (filtered.isEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 24),
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: [_gradientStart, _gradientEnd]),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.8),
                                width: 1.5),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.notifications_off_outlined,
                                size: 64,
                                color: Colors.white.withOpacity(0.5),
                              ),
                              const SizedBox(height: 12),
                              TrText(
                                _typeFilter == 'ALL'
                                    ? 'No notifications yet'
                                    : 'No $_typeFilter notifications',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...filtered.map((entry) => entry.isAdminMessage
                            ? _buildAdminMessageCard(
                            context, entry.adminMessage!, voice, voiceSvc)
                            : _buildNotificationCard(
                            context, entry.notification!, voice, voiceSvc)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _voiceConfigCard(
      VoiceSettings voice, NotificationVoiceService voiceSvc) {
    final isKm = voice.language == VoiceLanguage.khmer;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [_gradientStart, _gradientEnd]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.75), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                voice.enabled
                    ? Icons.record_voice_over_rounded
                    : Icons.voice_over_off_rounded,
                color: voice.enabled ? _buttonGreen : Colors.white54,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: TrText(
                  'Voice Audio Alerts',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ),
              Switch(
                value: voice.enabled,
                activeColor: Colors.white,
                activeTrackColor: _buttonGreen,
                onChanged: (v) =>
                    ref.read(voiceSettingsProvider.notifier).setEnabled(v),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('English')),
                  selected: !isKm,
                  onSelected: (_) => ref
                      .read(voiceSettingsProvider.notifier)
                      .setLanguage(VoiceLanguage.english),
                  backgroundColor: _darkGreen,
                  selectedColor: Colors.white,
                  labelStyle: TextStyle(
                    color: !isKm ? _darkGreen : Colors.white,
                    fontWeight: !isKm ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.white.withOpacity(0.45)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('ភាសាខ្មែរ'),
                    ),
                  ),
                  selected: isKm,
                  onSelected: (_) => ref
                      .read(voiceSettingsProvider.notifier)
                      .setLanguage(VoiceLanguage.khmer),
                  backgroundColor: _darkGreen,
                  selectedColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isKm ? _darkGreen : Colors.white,
                    fontWeight: isKm ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.white.withOpacity(0.45)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _speakOrWarn(
                      () => voiceSvc.speakSample(voice.language),
                  voice.language,
                ),
                icon: const Icon(Icons.play_arrow_rounded,
                    size: 18, color: Colors.white),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TrText(
                    'Test',
                    maxLines: 1,
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _buttonGreen,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryBanner(int total, int unread) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [_gradientStart, _gradientEnd]),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TrText('Activity Feed',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  unread > 0
                      ? '$unread ${_tr('Unread Alerts')}'
                      : _tr('All Caught Up'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Text(
              '$total ${_tr('total')}',
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          'ALL',
          'TRANSACTION',
          'BUDGET',
          'GOAL',
          'SECURITY',
          'MESSAGE',
        ].map((f) {
          final sel = _typeFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: TrText(f),
              selected: sel,
              onSelected: (_) => setState(() => _typeFilter = f),
              backgroundColor: _darkGreen,
              selectedColor: Colors.white,
              labelStyle: TextStyle(
                color: sel ? _darkGreen : Colors.white,
                fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.white.withOpacity(0.5)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAdminMessageCard(
      BuildContext context,
      AdminDirectMessage m,
      VoiceSettings voice,
      NotificationVoiceService voiceSvc,
      ) {
    final isSecurity = m.title.toLowerCase().contains('security');
    final accent = isSecurity ? Colors.red.shade300 : _buttonGreen;
    final icon =
    isSecurity ? Icons.security_rounded : Icons.support_agent_rounded;
    final badge = isSecurity ? 'SECURITY' : 'ADMIN MSG';

    final synthNotif = AppNotification(
      id: int.tryParse(m.id) ?? 0,
      type: isSecurity ? 'SECURITY' : 'MESSAGE',
      title: m.title,
      body: m.body,
      read: m.isRead,
      createdAt: m.sentAt,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: m.isRead
                ? [
              _gradientStart.withOpacity(0.65),
              _gradientEnd.withOpacity(0.65)
            ]
                : [_gradientStart, _gradientEnd],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: m.isRead
                ? Colors.white.withOpacity(0.35)
                : Colors.white.withOpacity(0.9),
            width: m.isRead ? 1.0 : 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () async {
            if (!m.isRead) {
              try {
                final repo =
                await ref.read(adminMessageRepositoryProvider.future);
                await repo.markRead(m.id);
                _refreshAll();
              } catch (_) {}
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.18),
                    shape: BoxShape.circle,
                    border: Border.all(color: accent.withOpacity(0.5)),
                  ),
                  child: Icon(icon, color: accent, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TrText(
                              m.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: m.isRead
                                    ? FontWeight.w600
                                    : FontWeight.bold,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: accent.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: TrText(
                              badge,
                              style: TextStyle(
                                color: accent,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (!m.isRead)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: _buttonGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TrText(
                        m.body,
                        style: TextStyle(
                          fontSize: 13,
                          color:
                          Colors.white.withOpacity(m.isRead ? 0.65 : 0.9),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded,
                              size: 13, color: Colors.white.withOpacity(0.5)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${_tr('From')} ${m.senderName} · ${DateFormat('dd MMM yyyy, HH:mm', _dateLocale).format(m.sentAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withOpacity(0.55),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => _speakOrWarn(
                                  () => voiceSvc.speakNotification(
                                  synthNotif, voice.language),
                              voice.language,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.volume_up_rounded,
                                      size: 14, color: _buttonGreen),
                                  const SizedBox(width: 4),
                                  const TrText(
                                    'Play',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
      BuildContext context,
      AppNotification n,
      VoiceSettings voice,
      NotificationVoiceService voiceSvc,
      ) {
    final style = _resolveStyle(n);
    final (displayTitle, displayBody) =
    voiceSvc.localizedDisplay(n, voice.language);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: n.read
                ? [
              _gradientStart.withOpacity(0.65),
              _gradientEnd.withOpacity(0.65)
            ]
                : [_gradientStart, _gradientEnd],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: n.read
                ? Colors.white.withOpacity(0.35)
                : Colors.white.withOpacity(0.9),
            width: n.read ? 1.0 : 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () async {
            if (!n.read) {
              final repo =
              await ref.read(notificationRepositoryProvider.future);
              await repo.markRead(n.id);
              _refreshAll();
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: style.color.withOpacity(0.18),
                    shape: BoxShape.circle,
                    border: Border.all(color: style.color.withOpacity(0.5)),
                  ),
                  child: Icon(style.icon, color: style.color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TrText(
                              displayTitle,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: n.read
                                    ? FontWeight.w600
                                    : FontWeight.bold,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: style.color.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: TrText(
                              style.badge,
                              style: TextStyle(
                                color: style.color,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (!n.read)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: _buttonGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TrText(
                        displayBody,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(n.read ? 0.65 : 0.9),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded,
                              size: 13, color: Colors.white.withOpacity(0.5)),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('dd MMM yyyy, HH:mm', _dateLocale)
                                .format(n.createdAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.55),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          InkWell(
                            onTap: () => _speakOrWarn(
                                  () =>
                                  voiceSvc.speakNotification(n, voice.language),
                              voice.language,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.volume_up_rounded,
                                      size: 14, color: _buttonGreen),
                                  const SizedBox(width: 4),
                                  const TrText(
                                    'Play',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  _NotifStyle _resolveStyle(AppNotification n) {
    final titleLower = n.title.toLowerCase();
    switch (n.type.toUpperCase()) {
      case 'SECURITY':
        return _NotifStyle(
            Icons.security_rounded, Colors.red.shade300, 'SECURITY');
      case 'BUDGET':
        return _NotifStyle(
            Icons.pie_chart_rounded, Colors.amber.shade300, 'BUDGET');
      case 'GOAL':
        return _NotifStyle(
          titleLower.contains('completed')
              ? Icons.emoji_events_rounded
              : Icons.flag_rounded,
          titleLower.contains('completed')
              ? Colors.green.shade300
              : Colors.lightBlue.shade300,
          'GOAL',
        );
      case 'TRANSACTION':
        if (titleLower.contains('received')) {
          return _NotifStyle(Icons.qr_code_2_rounded, const Color(0xFF8CE06C),
              'QR RECEIVED');
        }
        if (titleLower.contains('transfer sent') ||
            titleLower.contains('qr payment')) {
          return _NotifStyle(Icons.qr_code_scanner_rounded,
              Colors.cyan.shade300, 'QR SENT');
        }
        if (titleLower.contains('income') || titleLower.contains('deposit')) {
          return _NotifStyle(Icons.arrow_downward_rounded,
              const Color(0xFF8CE06C), 'INCOME');
        }
        if (titleLower.contains('transfer')) {
          return _NotifStyle(
              Icons.swap_horiz_rounded, Colors.cyan.shade300, 'TRANSFER');
        }
        return _NotifStyle(
            Icons.arrow_upward_rounded, const Color(0xFFFF7B7B), 'EXPENSE');
      default:
        return _NotifStyle(
            Icons.notifications_rounded, _lightGreen, n.type.toUpperCase());
    }
  }
}

class _FeedEntry {
  final AppNotification? notification;
  final AdminDirectMessage? adminMessage;

  const _FeedEntry._({this.notification, this.adminMessage});

  factory _FeedEntry.notif(AppNotification n) => _FeedEntry._(notification: n);
  factory _FeedEntry.adminMsg(AdminDirectMessage m) =>
      _FeedEntry._(adminMessage: m);

  bool get isAdminMessage => adminMessage != null;
  bool get read => isAdminMessage ? adminMessage!.isRead : notification!.read;
  DateTime get createdAt =>
      isAdminMessage ? adminMessage!.sentAt : notification!.createdAt;

  bool matchesFilter(String filter) {
    if (filter == 'ALL') return true;
    if (isAdminMessage) {
      if (filter == 'MESSAGE') return true;
      if (filter == 'SECURITY') {
        return adminMessage!.title.toLowerCase().contains('security');
      }
      return false;
    }
    return notification!.type.toUpperCase() == filter;
  }
}

class _NotifStyle {
  final IconData icon;
  final Color color;
  final String badge;
  _NotifStyle(this.icon, this.color, this.badge);
}