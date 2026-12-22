import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import 'admin_user_detail_screen.dart';

final adminUsersProvider = FutureProvider((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  final res = await api.get('/api/admin/users');
  return res.data as List;
});

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF284324);

  String? _resolveAvatarUrl(Map<String, dynamic> user) {
    String? raw;
    for (final key in const [
      'avatarUrl',
      'avatar',
      'profileImageUrl',
      'profileImage',
      'imageUrl',
    ]) {
      final v = user[key]?.toString().trim();
      if (v != null && v.isNotEmpty) {
        raw = v;
        break;
      }
    }
    if (raw == null || raw.isEmpty) return null;
    var url = raw;
    if (url.startsWith('/')) {
      url = 'http://10.0.2.2:8080$url';
    } else if (url.contains('localhost')) {
      url = url.replaceAll('localhost', '10.0.2.2');
    } else if (url.contains('127.0.0.1')) {
      url = url.replaceAll('127.0.0.1', '10.0.2.2');
    }
    return url;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminUsersProvider);
    final bottomSpace =
    math.max(104.0, MediaQuery.of(context).padding.bottom + 24.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. BACKGROUND IMAGE
        Image.asset(
          'assets/images/farm_background.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: _darkGreen),
        ),

        // 2. GREEN GRADIENT OVERLAY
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
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),

        // 3. FOREGROUND CONTENT
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'User Directory',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Manage and view all registered accounts',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),

              // OUTER GRADIENT CONTAINER WITH WHITE STROKE
              Expanded(
                child: Container(
                  margin: EdgeInsets.fromLTRB(16, 4, 16, bottomSpace),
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
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Failed to load users: $e',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                      data: (users) {
                        if (users.isEmpty) {
                          return Center(
                            child: Text(
                              'No users found.',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 15,
                              ),
                            ),
                          );
                        }

                        return RefreshIndicator(
                          color: _darkGreen,
                          onRefresh: () async {
                            ref.invalidate(adminUsersProvider);
                            await ref.read(adminUsersProvider.future);
                          },
                          child: ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: users.length,
                            itemBuilder: (context, index) {
                              final user = Map<String, dynamic>.from(
                                  users[index] as Map);
                              return _buildUserCard(
                                context,
                                user,
                                isLast: index == users.length - 1,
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

  Widget _buildUserCard(
      BuildContext context,
      Map<String, dynamic> user, {
        bool isLast = false,
      }) {
    final String fullName = (user['fullName'] ?? '').toString().trim().isNotEmpty
        ? user['fullName'].toString()
        : 'Unknown User';
    final String username = (user['username'] ?? 'no_username').toString();
    final String status = (user['status'] ?? 'Unknown').toString();
    final int cardCount = (user['cardCount'] as num?)?.toInt() ?? 0;
    final String? avatarUrl = _resolveAvatarUrl(user);

    final bool isActive = status.toLowerCase() == 'active';
    final Color statusColor =
    isActive ? const Color(0xFF7AC35D) : Colors.red.shade300;

    final parts =
    fullName.split(' ').where((e) => e.trim().isNotEmpty).toList();
    final String initials = parts.isNotEmpty
        ? parts.map((e) => e[0]).take(2).join().toUpperCase()
        : 'U';

    Widget initialsFallback() => Center(
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AdminUserDetailScreen(user: user),
        ),
      ),
      child: Container(
        margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF4F6B36).withOpacity(0.85),
              const Color(0xFF1E371B).withOpacity(0.92),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withOpacity(0.45),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            // Avatar Circle
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.7),
                  width: 1.2,
                ),
              ),
              child: avatarUrl != null
                  ? ClipOval(
                child: Image.network(
                  avatarUrl,
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  headers: const {'User-Agent': 'Mozilla/5.0'},
                  errorBuilder: (_, __, ___) => initialsFallback(),
                ),
              )
                  : initialsFallback(),
            ),
            const SizedBox(width: 14),

            // User Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fullName,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@$username',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white.withOpacity(0.75),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Badges Row
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _badge(status.toUpperCase(), statusColor),
                      _badge(
                        '$cardCount ${cardCount == 1 ? 'Card' : 'Cards'}',
                        Colors.white,
                        icon: Icons.credit_card_outlined,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withOpacity(0.65),
              size: 26,
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String text, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.20),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withOpacity(0.55), width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}