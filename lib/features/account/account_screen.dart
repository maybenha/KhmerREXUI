import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/localization/translation_provider.dart';
import '../auth/providers/auth_provider.dart';
import '../../core/db/database_provider.dart';
import '../transaction/screens/sync_failed_screen.dart';
import '../wallet/providers/wallet_provider.dart';
import '../notifications/screens/notifications_screen.dart';
import '../notifications/screens/admin_messages_screen.dart';
import '../notifications/data/admin_messages_provider.dart';
import '../analytics/screens/analytics_screen.dart';
import '../budget/screens/budget_screen.dart';
import '../goal/screens/goal_screen.dart';
import '../profiles/data/profile_repository.dart';
import '../profiles/screens/profile_detail_screen.dart';
import 'about_khmerrex_screen.dart';
import 'change_password_screen.dart';
import '../notifications/screens/message_to_admin_screen.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen>
    with SingleTickerProviderStateMixin {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  late final AnimationController _glassTwinkleCtrl;
  bool _languageExpanded = false;

  @override
  void initState() {
    super.initState();
    _glassTwinkleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6500),
    )..repeat();
  }

  @override
  void dispose() {
    _glassTwinkleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final user = auth is AuthAuthenticated ? auth.user : null;
    final profile = ref.watch(profileProvider).valueOrNull;
    final adminMsgCount =
        ref.watch(userAdminMessagesProvider).valueOrNull?.length ?? 0;
    final currentLang = ref.watch(localeProvider).languageCode;
    final aboutLabel =
        ref.watch(translatedTextProvider('About')).valueOrNull ?? 'About';

    const double cardMargin = 18.0;
    final double scrollBottomPadding = math.max(
      120.0,
      MediaQuery.of(context).padding.bottom + 24.0,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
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
                  _darkGreen.withOpacity(0.88),
                  _darkGreen.withOpacity(0.72),
                  _lightGreen.withOpacity(0.42),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          // Subtle beach water wave gradient layer
          IgnorePointer(
            child: Opacity(
              opacity: 0.24,
              child: CustomPaint(
                painter: _AccountBeachWavePainter(),
                size: Size.infinite,
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: _darkGreen,
              onRefresh: () async {
                ref.invalidate(profileProvider);
                ref.invalidate(userAdminMessagesProvider);
                ref.invalidate(walletsProvider);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(top: 10, bottom: scrollBottomPadding),
                children: [
                  if (user != null)
                    Padding(
                      padding:
                      const EdgeInsets.symmetric(horizontal: cardMargin),
                      child: _buildProfileCard(
                        context,
                        username: profile?.username ?? user.username,
                        fullName:
                        (profile != null && profile.fullName.isNotEmpty)
                            ? profile.fullName
                            : user.fullName,
                        avatarUrl: profile?.resolvedAvatarUrl,
                      ),
                    ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: cardMargin),
                    child: _AccountTwinkleGlassCard(
                      animation: _glassTwinkleCtrl,
                      phaseOffset: 0.18,
                      gradientStart: _gradientStart,
                      gradientEnd: _gradientEnd,
                      child: Column(
                        children: [
                          _buildTile(
                            icon: Icons.insights,
                            iconAccent: Colors.purple.shade200,
                            title: 'Analytics',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const AnalyticsScreen()),
                            ),
                          ),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.pie_chart_outline,
                            iconAccent: Colors.amber.shade200,
                            title: 'Budgets',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const BudgetScreen()),
                            ),
                          ),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.flag_outlined,
                            iconAccent: Colors.teal.shade200,
                            title: 'Saving goals',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const GoalScreen()),
                            ),
                          ),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.notifications_outlined,
                            iconAccent: Colors.lightBlue.shade200,
                            title: 'Notifications',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const NotificationsScreen()),
                            ),
                          ),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.mail_outline,
                            iconAccent: _buttonGreen,
                            title: 'Message from Admin',
                            badgeCount: adminMsgCount,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const AdminMessagesScreen()),
                            ),
                          ),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.support_agent_outlined,
                            iconAccent: Colors.green.shade200,
                            title: 'Message to Admin',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                  const MessageToAdminScreen()),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: cardMargin),
                    child: _AccountTwinkleGlassCard(
                      animation: _glassTwinkleCtrl,
                      phaseOffset: 0.48,
                      gradientStart: _gradientStart,
                      gradientEnd: _gradientEnd,
                      child: Column(
                        children: [
                          _buildLanguageTile(currentLang: currentLang),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.lock_outline,
                            iconAccent: Colors.white,
                            title: 'Change password',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const ChangePasswordScreen()),
                            ),
                          ),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.sync_problem,
                            iconAccent: Colors.orange.shade200,
                            title: 'Failed syncs',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const SyncFailedScreen()),
                            ),
                          ),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.delete_sweep_outlined,
                            iconAccent: Colors.cyan.shade200,
                            title: 'Clear local cache',
                            onTap: () => _handleClearLocalCache(context),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: cardMargin),
                    child: _AccountTwinkleGlassCard(
                      animation: _glassTwinkleCtrl,
                      phaseOffset: 0.78,
                      gradientStart: _gradientStart,
                      gradientEnd: _gradientEnd,
                      child: Column(
                        children: [
                          _buildTile(
                            icon: Icons.info_outline_rounded,
                            iconAccent: _buttonGreen,
                            title: '$aboutLabel KhmerREX',
                            translateTitle: false,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const AboutKhmerRexScreen()),
                            ),
                          ),
                          _buildDivider(),
                          _buildTile(
                            icon: Icons.logout,
                            title: 'Logout',
                            titleColor: Colors.red.shade300,
                            iconColor: Colors.red.shade300,
                            iconAccent: Colors.red.shade300,
                            onTap: () => _showLogoutPopup(context),
                          ),
                        ],
                      ),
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

  Widget _buildLanguageTile({required String currentLang}) {
    final isKhmer = currentLang == 'km';
    final currentFlag =
    isKhmer ? 'assets/images/khmer.png' : 'assets/images/english.png';
    final currentLabel = isKhmer ? 'ខ្មែរ' : 'English';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          onTap: () => setState(() => _languageExpanded = !_languageExpanded),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _buttonGreen.withOpacity(0.24),
                  Colors.white.withOpacity(0.08),
                ],
              ),
              border: Border.all(
                color: _buttonGreen.withOpacity(0.55),
                width: 1.0,
              ),
            ),
            child: const Icon(
              Icons.translate_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          title: const TrText(
            'Language',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
              fontSize: 15,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _gradientStart.withOpacity(0.95),
                  _gradientEnd.withOpacity(0.95),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _languageExpanded
                    ? _buttonGreen
                    : Colors.white.withOpacity(0.32),
                width: 1.1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _flagIcon(currentFlag),
                const SizedBox(width: 7),
                Text(
                  currentLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 2),
                AnimatedRotation(
                  turns: _languageExpanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: _languageExpanded
              ? Container(
            margin: const EdgeInsets.fromLTRB(12, 2, 12, 10),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _gradientStart.withOpacity(0.92),
                  _gradientEnd.withOpacity(0.96),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withOpacity(0.24),
                width: 1.0,
              ),
            ),
            child: Column(
              children: [
                _buildLanguageOptionRow(
                  code: 'en',
                  imagePath: 'assets/images/english.png',
                  label: 'English',
                  selected: currentLang == 'en',
                ),
                const SizedBox(height: 4),
                _buildLanguageOptionRow(
                  code: 'km',
                  imagePath: 'assets/images/khmer.png',
                  label: 'ខ្មែរ',
                  selected: currentLang == 'km',
                ),
              ],
            ),
          )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildLanguageOptionRow({
    required String code,
    required String imagePath,
    required String label,
    required bool selected,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          ref.read(localeProvider.notifier).setLanguage(code);
          setState(() => _languageExpanded = false);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: selected
                ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _buttonGreen.withOpacity(0.38),
                _lightGreen.withOpacity(0.22),
              ],
            )
                : null,
            border: Border.all(
              color: selected
                  ? _buttonGreen.withOpacity(0.9)
                  : Colors.transparent,
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              _flagIcon(imagePath),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: _buttonGreen,
                  size: 19,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _flagIcon(String assetPath) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Image.asset(
        assetPath,
        width: 24,
        height: 16,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.flag_rounded,
          size: 16,
          color: Colors.white70,
        ),
      ),
    );
  }

  Future<void> _handleClearLocalCache(BuildContext context) async {
    try {
      final db = ref.read(appDatabaseProvider);
      await db.clearAll();
      ref.invalidate(walletsProvider);
      ref.invalidate(profileProvider);
      ref.invalidate(userAdminMessagesProvider);

      if (!mounted) return;
      await _showCacheClearedPopup(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to clear local cache: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _showCacheClearedPopup(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (dialogContext) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_gradientStart, _gradientEnd],
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: Colors.white.withOpacity(0.85), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: _buttonGreen.withOpacity(0.25),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _buttonGreen.withOpacity(0.22),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _buttonGreen.withOpacity(0.9), width: 1.8),
                      boxShadow: [
                        BoxShadow(
                          color: _buttonGreen.withOpacity(0.35),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_circle_outline_rounded,
                      color: Colors.white,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const TrText(
                    'Cleared Local Cache',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TrText(
                    'All local cached data has been cleared successfully.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.white.withOpacity(0.8),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: FilledButton.styleFrom(
                        backgroundColor: _buttonGreen,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        side:
                        const BorderSide(color: Colors.white, width: 1.4),
                      ),
                      child: const TrText(
                        'OK',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileCard(
      BuildContext context, {
        required String username,
        required String fullName,
        String? avatarUrl,
      }) {
    return _AccountTwinkleGlassCard(
      animation: _glassTwinkleCtrl,
      phaseOffset: 0.0,
      gradientStart: _gradientStart,
      gradientEnd: _gradientEnd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _buttonGreen.withOpacity(0.95),
                      width: 2.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _buttonGreen.withOpacity(0.3),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: avatarUrl != null
                        ? ClipOval(
                      child: Image.network(
                        avatarUrl,
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.person,
                            size: 32,
                            color: Colors.white),
                      ),
                    )
                        : const Icon(Icons.person,
                        size: 32, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (fullName.isNotEmpty)
                        Text(
                          fullName,
                          style: const TextStyle(
                            fontSize: 18.5,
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
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.75),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _buildDivider(),
          _buildTile(
            icon: Icons.edit,
            iconAccent: _buttonGreen,
            title: 'Edit Profile Info',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileDetailScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? titleColor,
    Color? iconColor,
    Color? iconAccent,
    int badgeCount = 0,
    bool translateTitle = true,
  }) {
    final effectiveAccent = iconAccent ?? Colors.white;
    final titleStyle = TextStyle(
      color: titleColor ?? Colors.white,
      fontWeight: FontWeight.w500,
      fontSize: 15,
    );

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              effectiveAccent.withOpacity(0.24),
              Colors.white.withOpacity(0.08),
            ],
          ),
          border: Border.all(
            color: effectiveAccent.withOpacity(0.55),
            width: 1.0,
          ),
        ),
        child: Icon(icon, color: iconColor ?? Colors.white, size: 20),
      ),
      title: translateTitle
          ? TrText(title, style: titleStyle)
          : Text(title, style: titleStyle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badgeCount > 0)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _buttonGreen,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1),
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          Icon(Icons.chevron_right, color: Colors.white.withOpacity(0.6)),
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return Divider(
      color: Colors.white.withOpacity(0.14),
      height: 1,
      indent: 16,
      endIndent: 16,
    );
  }

  void _showLogoutPopup(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (dialogContext) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_gradientStart, _gradientEnd],
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: Colors.white.withOpacity(0.8), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  )
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withOpacity(0.3), width: 1),
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const TrText(
                    'Logout',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TrText(
                    'Are you sure you want to log out?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.75),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                  color: Colors.white.withOpacity(0.4),
                                  width: 1.5),
                            ),
                            backgroundColor: Colors.transparent,
                          ),
                          child: const TrText(
                            'Cancel',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            ref.read(authControllerProvider.notifier).logout();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.red.shade700,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            side: const BorderSide(
                                color: Colors.white, width: 1.5),
                          ),
                          child: const TrText(
                            'Logout',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AccountTwinkleGlassCard extends StatelessWidget {
  final Animation<double> animation;
  final double phaseOffset;
  final Color gradientStart;
  final Color gradientEnd;
  final Widget child;

  const _AccountTwinkleGlassCard({
    required this.animation,
    required this.phaseOffset,
    required this.gradientStart,
    required this.gradientEnd,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    const double borderRadius = 24.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, innerChild) {
            final t = (animation.value + phaseOffset) % 1.0;
            final glowPulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(borderRadius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(gradientStart, Colors.white, 0.05)!
                        .withOpacity(0.58),
                    Color.lerp(gradientEnd, Colors.white, 0.02)!
                        .withOpacity(0.68),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withOpacity(0.20 + 0.07 * glowPulse),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _TwinkleGlassSheenPainter(progress: t),
                foregroundPainter: _TwinkleGlassRimPainter(
                  progress: t,
                  borderRadius: borderRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: innerChild,
                ),
              ),
            );
          },
          child: child,
        ),
      ),
    );
  }
}

/// Soft frosted glass sheen (gentle low-opacity reflection)
class _TwinkleGlassSheenPainter extends CustomPainter {
  final double progress;

  const _TwinkleGlassSheenPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final frostPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.05),
          Colors.white.withOpacity(0.015),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, frostPaint);

    if (progress < 0.55) {
      final eased = Curves.easeInOut.transform(progress / 0.55);
      final sweepPos = -1.6 + eased * 3.2;
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment(sweepPos - 0.75, -1.0),
          end: Alignment(sweepPos + 0.75, 1.0),
          colors: [
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.04),
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.0),
          ],
          stops: const [0.0, 0.22, 0.5, 0.78, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, sheenPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TwinkleGlassSheenPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Soft rim highlight gliding smoothly along the rounded glass edge
class _TwinkleGlassRimPainter extends CustomPainter {
  final double progress;
  final double borderRadius;

  const _TwinkleGlassRimPainter({
    required this.progress,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.65),
      Radius.circular(borderRadius - 0.65),
    );
    final angle = progress * 2 * math.pi;

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(angle),
        colors: [
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.24),
          const Color(0xFFD6FFBF).withOpacity(0.16),
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.12),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.09, 0.17, 0.28, 0.54, 0.66, 0.78],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _TwinkleGlassRimPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class _AccountBeachWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          Color(0xFF0A7D82),
          Color(0xFF2FA877),
          Color(0xFF7AD46A),
          Color(0xFFEEF7B8),
        ],
        stops: [0.0, 0.36, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    final wave1 = Path()
      ..moveTo(0, size.height * 0.14)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.10,
        size.width * 0.18,
        size.height * 0.78,
        size.width * 0.68,
        size.height * 0.90,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      wave1,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            const Color(0xFF056B74).withOpacity(0.55),
            const Color(0xFF3CC184).withOpacity(0.25),
          ],
        ).createShader(rect),
    );

    final wave2 = Path()
      ..moveTo(size.width * 0.08, 0)
      ..cubicTo(
        size.width * 0.48,
        size.height * 0.04,
        size.width * 0.24,
        size.height * 0.74,
        size.width * 0.88,
        size.height * 0.92,
      )
      ..lineTo(size.width, size.height * 0.96)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      wave2,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF8BE272).withOpacity(0.32),
            const Color(0xFF1A9686).withOpacity(0.38),
          ],
        ).createShader(rect),
    );

    final wave3 = Path()
      ..moveTo(size.width * 0.32, 0)
      ..cubicTo(
        size.width * 0.86,
        size.height * 0.06,
        size.width * 0.72,
        size.height * 0.62,
        size.width,
        size.height * 0.76,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      wave3,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            const Color(0xFFF6FBC4).withOpacity(0.52),
            const Color(0xFF9DE67E).withOpacity(0.18),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}