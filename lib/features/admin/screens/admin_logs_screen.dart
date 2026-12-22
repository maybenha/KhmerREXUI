import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/api/api_client.dart';
import '../../ads/providers/ad_provider.dart';
import '../../notifications/data/admin_messages_provider.dart';
import 'admin_dashboard_screen.dart';
import 'admin_users_screen.dart';

class AdminLogEntry {
  final String title;
  final String subtitle;
  final String category; // SYSTEM, USERS, ADS, MESSAGES
  final DateTime timestamp;

  const AdminLogEntry({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.timestamp,
  });
}

final adminLogsProvider = FutureProvider<List<AdminLogEntry>>((ref) async {
  final List<AdminLogEntry> logs = [];

  // 1. Try dedicated backend logs endpoint if available
  try {
    final api = await ref.watch(apiClientProvider.future);
    final res = await api.get('/api/admin/logs');
    if (res.statusCode == 200 && res.data is List) {
      for (final raw in (res.data as List)) {
        if (raw is Map) {
          logs.add(AdminLogEntry(
            title: (raw['action'] ?? raw['title'] ?? 'System Event').toString(),
            subtitle: (raw['details'] ?? raw['description'] ?? '').toString(),
            category: (raw['category'] ?? 'SYSTEM').toString().toUpperCase(),
            timestamp: DateTime.tryParse(
              (raw['createdAt'] ?? raw['timestamp'] ?? '').toString(),
            )?.toLocal() ??
                DateTime.now(),
          ));
        }
      }
    }
  } catch (_) {
    // Fall back to live activity summary below if /api/admin/logs is absent
  }

  final bool hasServerSystem = logs.any((l) => l.category == 'SYSTEM');
  final bool hasServerUsers = logs.any((l) => l.category == 'USERS');
  final bool hasServerAds = logs.any((l) => l.category == 'ADS');
  final bool hasServerMessages = logs.any((l) => l.category == 'MESSAGES');

  // 2. Include sent admin messages from DB
  if (!hasServerMessages) {
    try {
      final sentMsgs = await ref.watch(adminSentMessagesProvider.future);
      for (final m in sentMsgs) {
        logs.add(AdminLogEntry(
          title:
          'Message sent to ${m.targetUsername == 'ALL' ? 'All Users' : '@${m.targetUsername}'}',
          subtitle: '${m.title} — ${m.body}',
          category: 'MESSAGES',
          timestamp: m.sentAt,
        ));
      }
    } catch (_) {}
  }

  // 3. Include live system metrics, registered users, and ads independently
  if (!hasServerSystem) {
    try {
      final stats = await ref.watch(adminStatsProvider.future);
      if (stats.isNotEmpty) {
        logs.add(AdminLogEntry(
          title: 'Dashboard Metrics Synced',
          subtitle:
          '${stats['totalUsers'] ?? 0} users · ${stats['totalTransactions'] ?? 0} transactions · ${stats['pendingFunding'] ?? 0} pending funding',
          category: 'SYSTEM',
          timestamp: DateTime.now(),
        ));
      }
    } catch (_) {}
  }

  if (!hasServerUsers) {
    try {
      final users = await ref.watch(adminUsersProvider.future);
      for (final u in users.take(10)) {
        if (u is Map) {
          logs.add(AdminLogEntry(
            title: 'Account: ${u['fullName'] ?? u['username'] ?? 'User'}',
            subtitle:
            '@${u['username'] ?? 'user'} · Status: ${(u['status'] ?? 'ACTIVE').toString().toUpperCase()}',
            category: 'USERS',
            timestamp: DateTime.tryParse((u['createdAt'] ?? '').toString())
                ?.toLocal() ??
                DateTime.now(),
          ));
        }
      }
    } catch (_) {}
  }

  if (!hasServerAds) {
    try {
      final bundle = await ref.watch(adminAdsProvider.future);
      for (final a in bundle.items.take(10)) {
        logs.add(AdminLogEntry(
          title: 'Ad: ${a.title}',
          subtitle: '${a.socialPlatform} · ${a.active ? 'ACTIVE' : 'HIDDEN'}',
          category: 'ADS',
          timestamp: DateTime.now(),
        ));
      }
    } catch (_) {}
  }

  logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
  return logs;
});

class AdminLogsScreen extends ConsumerStatefulWidget {
  const AdminLogsScreen({super.key});

  @override
  ConsumerState<AdminLogsScreen> createState() => _AdminLogsScreenState();
}

class _AdminLogsScreenState extends ConsumerState<AdminLogsScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF284324);

  String _filter = 'ALL';
  String _search = '';

  Future<void> _refreshAll() async {
    ref.invalidate(adminStatsProvider);
    ref.invalidate(adminUsersProvider);
    ref.invalidate(adminAdsProvider);
    ref.invalidate(adminSentMessagesProvider);
    ref.invalidate(adminLogsProvider);
    await ref.read(adminLogsProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminLogsProvider);
    final allItems = async.valueOrNull ?? const <AdminLogEntry>[];
    final bottomSpace =
    math.max(104.0, MediaQuery.of(context).padding.bottom + 24.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/farm_background.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: _darkGreen),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _darkGreen.withOpacity(0.90),
                _darkGreen.withOpacity(0.75),
                _lightGreen.withOpacity(0.40),
              ],
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'System Logs',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Audit trail, user & system activity',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _refreshAll,
                      icon: const Icon(Icons.refresh, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  style: const TextStyle(color: Colors.white),
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, color: Colors.white70),
                    hintText: 'Search logs...',
                    hintStyle: const TextStyle(color: Colors.white54),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.black.withOpacity(0.22),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                      BorderSide(color: Colors.white.withOpacity(0.35)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                      const BorderSide(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (final c in [
                      'ALL',
                      'SYSTEM',
                      'USERS',
                      'ADS',
                      'MESSAGES'
                    ]) ...[
                      Builder(
                        builder: (_) {
                          final count = c == 'ALL'
                              ? allItems.length
                              : allItems
                              .where((l) => l.category == c)
                              .length;
                          final selected = _filter == c;
                          return GestureDetector(
                            onTap: () => setState(() => _filter = c),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _buttonGreen
                                    : Colors.black.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: selected
                                      ? Colors.white
                                      : Colors.white.withOpacity(0.35),
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                allItems.isEmpty ? c : '$c ($count)',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  margin: EdgeInsets.fromLTRB(16, 2, 16, bottomSpace),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _gradientStart.withOpacity(0.92),
                        _gradientEnd.withOpacity(0.92),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.85),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(25),
                    child: async.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                      error: (e, _) => Center(
                        child: Text(
                          'Failed to load logs: $e',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      data: (items) {
                        final q = _search.trim().toLowerCase();
                        final filtered = items.where((l) {
                          if (_filter != 'ALL' && l.category != _filter) {
                            return false;
                          }
                          if (q.isNotEmpty) {
                            return l.title.toLowerCase().contains(q) ||
                                l.subtitle.toLowerCase().contains(q);
                          }
                          return true;
                        }).toList();

                        if (filtered.isEmpty) {
                          return RefreshIndicator(
                            color: _darkGreen,
                            onRefresh: _refreshAll,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height:
                                  MediaQuery.of(context).size.height * 0.45,
                                  child: Center(
                                    child: Text(
                                      'No logs found.',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.8),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return RefreshIndicator(
                          color: _darkGreen,
                          onRefresh: _refreshAll,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final log = filtered[i];
                              return Container(
                                margin: EdgeInsets.only(
                                  bottom: i == filtered.length - 1 ? 0 : 10,
                                ),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      const Color(0xFF4F6B36).withOpacity(0.85),
                                      const Color(0xFF1E371B).withOpacity(0.92),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.45),
                                    width: 1.2,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: _buttonGreen.withOpacity(0.22),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.4),
                                        ),
                                      ),
                                      child: Icon(
                                        _iconForCategory(log.category),
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  log.title,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withOpacity(0.25),
                                                  borderRadius:
                                                  BorderRadius.circular(6),
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withOpacity(0.35),
                                                  ),
                                                ),
                                                child: Text(
                                                  log.category,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (log.subtitle.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              log.subtitle,
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withOpacity(0.78),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 6),
                                          Text(
                                            DateFormat('dd MMM yyyy · HH:mm:ss')
                                                .format(log.timestamp),
                                            style: TextStyle(
                                              color:
                                              Colors.white.withOpacity(0.55),
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'USERS':
        return Icons.person_outline;
      case 'ADS':
        return Icons.campaign_outlined;
      case 'MESSAGES':
        return Icons.mail_outline;
      default:
        return Icons.receipt_long_outlined;
    }
  }
}