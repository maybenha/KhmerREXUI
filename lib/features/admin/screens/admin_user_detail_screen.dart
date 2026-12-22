import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminUserDetailScreen extends StatelessWidget {
  final Map<String, dynamic> user;

  const AdminUserDetailScreen({super.key, required this.user});

  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF284324);

  String _str(List<String> keys, {String fallback = 'Not provided'}) {
    for (final k in keys) {
      final v = user[k];
      if (v != null && v.toString().trim().isNotEmpty) {
        return v.toString().trim();
      }
    }
    return fallback;
  }

  String _formatDate(List<String> keys) {
    for (final k in keys) {
      final raw = user[k]?.toString();
      if (raw != null && raw.isNotEmpty) {
        final dt = DateTime.tryParse(raw);
        if (dt != null) {
          return DateFormat('dd MMM yyyy, HH:mm').format(dt.toLocal());
        }
        return raw;
      }
    }
    return 'Not available';
  }

  String _formatDob(dynamic raw) {
    if (raw == null) return 'Not provided';
    if (raw is List && raw.length >= 3) {
      final y = (raw[0] as num).toInt();
      final m = (raw[1] as num).toInt();
      final d = (raw[2] as num).toInt();
      return DateFormat('dd MMM yyyy').format(DateTime(y, m, d));
    }
    final s = raw.toString().trim();
    if (s.isEmpty) return 'Not provided';
    final dt = DateTime.tryParse(s);
    if (dt != null) {
      return DateFormat('dd MMM yyyy').format(dt);
    }
    return s;
  }

  String? _resolveAvatarUrl() {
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

  void _showZoomAvatar(
      BuildContext context,
      String avatarUrl,
      String fullName,
      String username,
      ) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.85),
      builder: (dialogCtx) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_gradientStart, _gradientEnd],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withOpacity(0.85),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '@$username',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(dialogCtx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    width: 280,
                    height: 280,
                    child: InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: Image.network(
                        avatarUrl,
                        fit: BoxFit.contain,
                        headers: const {'User-Agent': 'Mozilla/5.0'},
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white70,
                            size: 64,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Pinch to zoom',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullName = _str(['fullName'], fallback: 'Unknown User');
    final username = _str(['username'], fallback: 'unknown');
    final status = _str(['status'], fallback: 'Unknown');
    final email = _str(['email']);
    final phone = _str(['phone', 'phoneNumber']);
    final role = _str(['role'], fallback: 'USER');
    final userId = _str(['id', 'userId'], fallback: '—');
    final cardCount = (user['cardCount'] as num?)?.toInt() ?? 0;
    final joinedAt = _formatDate(['createdAt', 'joinedAt', 'registeredAt']);
    final avatarUrl = _resolveAvatarUrl();

    // UserProfile fields
    final gender = _str(['gender']);
    final dob = _formatDob(user['dateOfBirth']);
    final placeOfBirth = _str(['placeOfBirth']);
    final occupation = _str(['occupation']);
    final idCard = _str(['identityCardNumber']);
    final nationality = _str(['nationality']);
    final address = _str(['address']);
    final telegram = _str(['telegramUsername']);
    final facebook = _str(['facebookUsername']);
    final instagram = _str(['instagramUsername']);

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
          fontSize: 28,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    return Scaffold(
      backgroundColor: _darkGreen,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'User Details',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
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
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // PROFILE HEADER CARD
                  _gradientCard(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: avatarUrl == null
                              ? null
                              : () => _showZoomAvatar(
                            context,
                            avatarUrl,
                            fullName,
                            username,
                          ),
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.85),
                                width: 1.8,
                              ),
                            ),
                            child: avatarUrl != null
                                ? ClipOval(
                              child: Image.network(
                                avatarUrl,
                                width: 78,
                                height: 78,
                                fit: BoxFit.cover,
                                headers: const {
                                  'User-Agent': 'Mozilla/5.0'
                                },
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                  if (loadingProgress == null) {
                                    return child;
                                  }
                                  return const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  );
                                },
                                errorBuilder: (_, __, ___) =>
                                    initialsFallback(),
                              ),
                            )
                                : initialsFallback(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          fullName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '@$username',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: statusColor.withOpacity(0.75),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // GENERAL INFORMATION CARD (NO BALANCES / AMOUNTS)
                  _gradientCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'General Information',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Divider(
                          color: Colors.white.withOpacity(0.2),
                          height: 1,
                        ),
                        const SizedBox(height: 8),
                        _infoRow(Icons.badge_outlined, 'User ID', userId),
                        _infoRow(Icons.person_outline, 'Full Name', fullName),
                        _infoRow(
                            Icons.alternate_email, 'Username', '@$username'),
                        _infoRow(Icons.email_outlined, 'Email', email),
                        _infoRow(Icons.phone_outlined, 'Phone', phone),
                        _infoRow(Icons.admin_panel_settings_outlined, 'Role',
                            role.toUpperCase()),
                        _infoRow(
                          Icons.credit_card_outlined,
                          'Registered Cards',
                          '$cardCount ${cardCount == 1 ? 'Card' : 'Cards'}',
                        ),
                        _infoRow(
                            Icons.calendar_today_outlined, 'Joined', joinedAt),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 16,
                                color: Colors.white.withOpacity(0.75),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Wallet balances and transaction amounts are hidden for user privacy.',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.75),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // PROFILE & IDENTITY CARD (FROM UserProfile)
                  _gradientCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Profile & Identity',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Divider(
                          color: Colors.white.withOpacity(0.2),
                          height: 1,
                        ),
                        const SizedBox(height: 8),
                        _infoRow(Icons.wc, 'Gender', gender),
                        _infoRow(Icons.cake_outlined, 'Date of Birth', dob),
                        _infoRow(Icons.location_city_outlined, 'Place of Birth',
                            placeOfBirth),
                        _infoRow(Icons.work_outline, 'Occupation', occupation),
                        _infoRow(Icons.flag_outlined, 'Nationality', nationality),
                        _infoRow(
                            Icons.credit_card, 'ID Card Number', idCard),
                        _infoRow(Icons.home_outlined, 'Address', address),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // SOCIAL MEDIA CARD (FROM UserProfile)
                  _gradientCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Social Media',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Divider(
                          color: Colors.white.withOpacity(0.2),
                          height: 1,
                        ),
                        const SizedBox(height: 8),
                        _infoRow(Icons.telegram, 'Telegram', telegram),
                        _infoRow(Icons.facebook, 'Facebook', facebook),
                        _infoRow(
                            Icons.camera_alt_outlined, 'Instagram', instagram),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gradientCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _gradientStart.withOpacity(0.95),
            _gradientEnd.withOpacity(0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.85),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF7AC35D)),
          const SizedBox(width: 10),
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}