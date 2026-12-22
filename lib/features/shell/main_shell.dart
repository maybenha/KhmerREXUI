import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/localization/translation_provider.dart';
import '../auth/providers/auth_provider.dart';
import '../home/home_screen.dart';
import '../card/card_screen.dart';
import '../qr/qr_screen.dart';
import '../account/account_screen.dart';
import '../transaction/screens/transaction_screen.dart';
import '../notifications/screens/notifications_screen.dart';
import '../notifications/data/notification_repository.dart';
import '../notifications/models/notification_model.dart';
import '../notifications/services/notification_voice_service.dart';
import '../profiles/data/profile_repository.dart';
import '../profiles/screens/profile_detail_screen.dart';
import '../wallet/providers/wallet_provider.dart';
import '../transaction/providers/transaction_providers.dart';
import '../songs/data/song_repository.dart';
import '../songs/models/song_model.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _buttonGreen = const Color(0xFF7AC35D);

  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  int? _lastSpokenNotifId;
  bool _musicExpanded = false;

  static const _pages = [
    HomeScreen(),
    CardScreen(),
    TransactionScreen(),
    QrScreen(),
    AccountScreen(),
  ];

  int _visualIndexFromTab(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return 0; // Home
      case 1:
        return 1; // Card
      case 3:
        return 2; // QR
      case 2:
        return 3; // History
      case 4:
        return 4; // Account
      default:
        return 0;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      ref
          .read(notificationsProvider.future)
          .catchError((_) => <AppNotification>[]);
      ref.read(activeSongsProvider.future).catchError(
            (_) => const SongBundle(items: [], baseUrl: ''),
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.invalidate(activeSongsProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _collapseMusicBar() {
    if (_musicExpanded && mounted) {
      setState(() => _musicExpanded = false);
    }
  }

  void _selectTab(int tabIndex) {
    _collapseMusicBar();
    ref.read(mainTabIndexProvider.notifier).state = tabIndex;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(mainTabIndexProvider);
    final selectedVisualIndex = _visualIndexFromTab(currentIndex);

    final auth = ref.watch(authControllerProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    final fullName = (profile != null && profile.fullName.isNotEmpty)
        ? profile.fullName
        : (auth is AuthAuthenticated ? auth.user.fullName : 'User');
    final userName = fullName.trim().isNotEmpty
        ? fullName.trim()
        : (auth is AuthAuthenticated ? auth.user.username : 'User');
    final avatarUrl = profile?.resolvedAvatarUrl;
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;

    ref.watch(activeSongsProvider);
    final playerState = ref.watch(songPlayerProvider);
    final playerCtrl = ref.read(songPlayerProvider.notifier);
    final hasSong = playerState.currentSong != null;

    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      if (next is! AuthAuthenticated) {
        _collapseMusicBar();
      }
    });

    ref.listen<AsyncValue<int>>(unreadCountProvider, (prev, next) {
      final prevVal = prev?.valueOrNull;
      final nextVal = next.valueOrNull;
      if (nextVal != null && prevVal != null && nextVal > prevVal) {
        ref.invalidate(notificationsProvider);
        ref.invalidate(walletsProvider);
        ref.invalidate(transactionsProvider);
      }
    });

    ref.listen<AsyncValue<List<AppNotification>>>(notificationsProvider,
            (prev, next) {
          final items = next.valueOrNull;
          if (items == null || items.isEmpty) {
            _lastSpokenNotifId ??= 0;
            return;
          }

          final maxId = items.map((e) => e.id).reduce((a, b) => a > b ? a : b);

          if (_lastSpokenNotifId == null) {
            _lastSpokenNotifId = maxId;
            return;
          }

          if (maxId > _lastSpokenNotifId!) {
            final newest = items.firstWhere((e) => e.id == maxId);
            _lastSpokenNotifId = maxId;

            final voice = ref.read(voiceSettingsProvider);
            ref
                .read(notificationVoiceServiceProvider)
                .handleNewServerNotification(newest, voice);
          }
        });

    ref.watch(notificationVoiceRelayProvider);

    const double appBarHeight = 80.0;
    const double songStripReserve = 28.0;

    return Scaffold(
      backgroundColor: _darkGreen,
      resizeToAvoidBottomInset: false,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(appBarHeight),
        child: AppBar(
          toolbarHeight: appBarHeight,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_gradientStart, _gradientEnd],
              ),
            ),
          ),
          elevation: 0,
          titleSpacing: 10,
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 40,
                  width: 40,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.eco, color: Colors.white, size: 38),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.15),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'KhmerREX',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const TrText(
                                  'Hi, ',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white70,
                                    letterSpacing: 0.2,
                                  ),
                                  maxLines: 1,
                                ),
                                Flexible(
                                  child: Text(
                                    userName,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white70,
                                      letterSpacing: 0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          _collapseMusicBar();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ProfileDetailScreen(),
                            ),
                          );
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _buttonGreen.withOpacity(0.95),
                              width: 1.8,
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                            child: avatarUrl != null
                                ? ClipOval(
                              child: Image.network(
                                avatarUrl,
                                key: ValueKey(avatarUrl),
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                headers: const {
                                  'User-Agent': 'Mozilla/5.0'
                                },
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            )
                                : const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            _RingingNotificationBell(
              unreadCount: unread,
              onTap: () {
                _collapseMusicBar();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                );
              },
            ),
            IconButton(
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              icon: const Icon(Icons.logout, color: Colors.white),
              tooltip: 'Logout',
              onPressed: () {
                _collapseMusicBar();
                _showLogoutPopup(context);
              },
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
      extendBody: true,
      body: Builder(
        builder: (bodyCtx) {
          final bodyTopPad = MediaQuery.of(bodyCtx).padding.top;

          return Stack(
            fit: StackFit.expand,
            children: [
              NotificationListener<CollapseSongPopupNotification>(
                onNotification: (_) {
                  _collapseMusicBar();
                  return true;
                },
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) => _collapseMusicBar(),
                  child: MediaQuery(
                    data: MediaQuery.of(bodyCtx).copyWith(
                      padding: MediaQuery.of(bodyCtx).padding.copyWith(
                        top:
                        bodyTopPad + (hasSong ? songStripReserve : 0.0),
                      ),
                    ),
                    child: _pages[currentIndex],
                  ),
                ),
              ),
              if (hasSong)
                Positioned(
                  left: 16,
                  right: 16,
                  top: bodyTopPad + 2,
                  child: _BackgroundMusicBar(
                    playerState: playerState,
                    expanded: _musicExpanded,
                    gradientStart: _gradientStart,
                    gradientEnd: _gradientEnd,
                    buttonGreen: _buttonGreen,
                    onToggleExpand: () =>
                        setState(() => _musicExpanded = !_musicExpanded),
                    onPlayPause: playerCtrl.togglePlayPause,
                    onStop: playerCtrl.stop,
                    onNext: playerCtrl.next,
                    onPrevious: playerCtrl.previous,
                    onToggleLoopSingle: playerCtrl.toggleLoopSingle,
                    onVolumeChanged: playerCtrl.setVolume,
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 68,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_gradientStart, _gradientEnd],
            ),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(
              color: Colors.white.withOpacity(0.8),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildCircleNavItem(
                imagePath: 'assets/images/home.png',
                fallbackIcon: Icons.home_outlined,
                fallbackActiveIcon: Icons.home,
                label: 'Home',
                isSelected: selectedVisualIndex == 0,
                onTap: () => _selectTab(0),
              ),
              _buildCircleNavItem(
                imagePath: 'assets/images/card.png',
                fallbackIcon: Icons.credit_card_outlined,
                fallbackActiveIcon: Icons.credit_card,
                label: 'Card',
                isSelected: selectedVisualIndex == 1,
                onTap: () => _selectTab(1),
              ),
              _buildCircleNavItem(
                imagePath: 'assets/images/qr.png',
                fallbackIcon: Icons.qr_code_scanner,
                fallbackActiveIcon: Icons.qr_code_2,
                label: 'QR',
                isSelected: selectedVisualIndex == 2,
                onTap: () => _selectTab(3),
              ),
              _buildCircleNavItem(
                imagePath: 'assets/images/history.png',
                fallbackIcon: Icons.receipt_long_outlined,
                fallbackActiveIcon: Icons.receipt_long,
                label: 'History',
                isSelected: selectedVisualIndex == 3,
                onTap: () => _selectTab(2),
              ),
              _buildCircleNavItem(
                imagePath: 'assets/images/account.png',
                fallbackIcon: Icons.person_outline,
                fallbackActiveIcon: Icons.person,
                label: 'Account',
                isSelected: selectedVisualIndex == 4,
                onTap: () => _selectTab(4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircleNavItem({
    required String imagePath,
    required IconData fallbackIcon,
    required IconData fallbackActiveIcon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final Color iconColor =
    isSelected ? Colors.white : Colors.white.withOpacity(0.75);

    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected ? _buttonGreen : Colors.transparent,
            border: isSelected
                ? Border.all(color: Colors.white, width: 1.5)
                : null,
            boxShadow: isSelected
                ? [
              BoxShadow(
                color: _buttonGreen.withOpacity(0.45),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ]
                : null,
          ),
          child: Image.asset(
            imagePath,
            width: 26,
            height: 26,
            fit: BoxFit.contain,
            color: iconColor,
            colorBlendMode: BlendMode.srcIn,
            errorBuilder: (_, __, ___) => Icon(
              isSelected ? fallbackActiveIcon : fallbackIcon,
              color: iconColor,
              size: 24,
            ),
          ),
        ),
      ),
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
                border:
                Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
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
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withOpacity(0.3), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.1),
                          blurRadius: 20,
                          spreadRadius: 2,
                        )
                      ],
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: Colors.white,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 24),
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
                            side:
                            const BorderSide(color: Colors.white, width: 1.5),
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

class _RingingNotificationBell extends StatefulWidget {
  final int unreadCount;
  final VoidCallback onTap;

  const _RingingNotificationBell({
    required this.unreadCount,
    required this.onTap,
  });

  @override
  State<_RingingNotificationBell> createState() =>
      _RingingNotificationBellState();
}

class _RingingNotificationBellState extends State<_RingingNotificationBell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ringCtrl;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.unreadCount > 0) {
      _ringCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _RingingNotificationBell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.unreadCount > 0 && !_ringCtrl.isAnimating) {
      _ringCtrl.repeat();
    } else if (widget.unreadCount <= 0 && _ringCtrl.isAnimating) {
      _ringCtrl.stop();
      _ringCtrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = widget.unreadCount > 0;
    final badgeText =
    widget.unreadCount > 99 ? '99+' : '${widget.unreadCount}';

    return IconButton(
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
      tooltip: 'Notifications',
      onPressed: widget.onTap,
      icon: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _ringCtrl,
            builder: (context, child) {
              double angle = 0.0;
              if (hasUnread) {
                final t = _ringCtrl.value;
                if (t < 0.58) {
                  final local = t / 0.58;
                  final decay = 1.0 - local;
                  angle = math.sin(local * 6.0 * math.pi) * decay * 0.28;
                }
              }
              return Transform.rotate(
                angle: angle,
                alignment: Alignment.topCenter,
                child: child,
              );
            },
            child: Image.asset(
              'assets/images/notification.png',
              height: 27,
              width: 27,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.notifications_active_outlined,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
          if (hasUnread)
            Positioned(
              top: -5,
              right: -7,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding:
                const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.55),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BackgroundMusicBar extends StatefulWidget {
  final SongPlayerState playerState;
  final bool expanded;
  final Color gradientStart;
  final Color gradientEnd;
  final Color buttonGreen;
  final VoidCallback onToggleExpand;
  final VoidCallback onPlayPause;
  final VoidCallback onStop;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onToggleLoopSingle;
  final ValueChanged<double> onVolumeChanged;

  const _BackgroundMusicBar({
    required this.playerState,
    required this.expanded,
    required this.gradientStart,
    required this.gradientEnd,
    required this.buttonGreen,
    required this.onToggleExpand,
    required this.onPlayPause,
    required this.onStop,
    required this.onNext,
    required this.onPrevious,
    required this.onToggleLoopSingle,
    required this.onVolumeChanged,
  });

  @override
  State<_BackgroundMusicBar> createState() => _BackgroundMusicBarState();
}

class _BackgroundMusicBarState extends State<_BackgroundMusicBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _discCtrl;

  @override
  void initState() {
    super.initState();
    _discCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    if (widget.playerState.isPlaying) _discCtrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _BackgroundMusicBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playerState.isPlaying && !_discCtrl.isAnimating) {
      _discCtrl.repeat();
    } else if (!widget.playerState.isPlaying && _discCtrl.isAnimating) {
      _discCtrl.stop();
    }
  }

  @override
  void dispose() {
    _discCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.playerState.currentSong;
    if (song == null) return const SizedBox.shrink();

    final cover = resolveSongMediaUrl(song.coverUrl, widget.playerState.baseUrl);
    final labelText = '${song.title} | ${song.artist}';

    if (!widget.expanded) {
      return GestureDetector(
        onTap: widget.onToggleExpand,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 24,
          child: Row(
            children: [
              RotationTransition(
                turns: _discCtrl,
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: ClipOval(
                    child: cover.isNotEmpty
                        ? Image.network(
                      cover,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.music_note_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    )
                        : const Icon(
                      Icons.music_note_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MarqueeText(
                  text: labelText,
                  animate: widget.playerState.isPlaying,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              widget.gradientStart.withOpacity(0.97),
              widget.gradientEnd.withOpacity(0.97),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withOpacity(0.85),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: widget.onToggleExpand,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  RotationTransition(
                    turns: _discCtrl,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withOpacity(0.25),
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      child: ClipOval(
                        child: cover.isNotEmpty
                            ? Image.network(
                          cover,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.music_note_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        )
                            : const Icon(
                          Icons.music_note_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MarqueeText(
                      text: labelText,
                      animate: widget.playerState.isPlaying,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_up_rounded,
                    color: Colors.white.withOpacity(0.8),
                    size: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Divider(color: Colors.white.withOpacity(0.18), height: 1),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: 'Previous',
                  onPressed: widget.onPrevious,
                  icon: const Icon(Icons.skip_previous_rounded,
                      color: Colors.white, size: 26),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: widget.buttonGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.2),
                  ),
                  child: IconButton(
                    tooltip: widget.playerState.isPlaying ? 'Pause' : 'Play',
                    onPressed: widget.onPlayPause,
                    icon: Icon(
                      widget.playerState.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Stop',
                  onPressed: widget.onStop,
                  icon: const Icon(Icons.stop_rounded,
                      color: Colors.white, size: 25),
                ),
                IconButton(
                  tooltip: 'Next',
                  onPressed: widget.onNext,
                  icon: const Icon(Icons.skip_next_rounded,
                      color: Colors.white, size: 26),
                ),
                IconButton(
                  tooltip: widget.playerState.loopSingle
                      ? 'Loop Current Song'
                      : 'Loop All Songs',
                  onPressed: widget.onToggleLoopSingle,
                  icon: Icon(
                    widget.playerState.loopSingle
                        ? Icons.repeat_one_rounded
                        : Icons.repeat_rounded,
                    color: widget.playerState.loopSingle
                        ? widget.buttonGreen
                        : Colors.white70,
                    size: 23,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Icon(
                  widget.playerState.volume <= 0.01
                      ? Icons.volume_off_rounded
                      : Icons.volume_down_rounded,
                  color: Colors.white70,
                  size: 18,
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                    ),
                    child: Slider(
                      value: widget.playerState.volume,
                      min: 0.0,
                      max: 1.0,
                      activeColor: widget.buttonGreen,
                      inactiveColor: Colors.white24,
                      onChanged: widget.onVolumeChanged,
                    ),
                  ),
                ),
                const Icon(
                  Icons.volume_up_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  '${(widget.playerState.volume * 100).round()}%',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MarqueeText extends StatefulWidget {
  final String text;
  final bool animate;
  final double fontSize;

  const _MarqueeText({
    required this.text,
    required this.animate,
    this.fontSize = 11.5,
  });

  @override
  State<_MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<_MarqueeText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  double _segmentWidth = 180.0;
  TextScaler _lastTextScaler = TextScaler.noScaling;

  TextStyle get _style => TextStyle(
    color: Colors.white.withOpacity(0.94),
    fontSize: widget.fontSize,
    fontWeight: FontWeight.w600,
    shadows: const [
      Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1)),
    ],
  );

  String get _segment => '${widget.text}     •     ';

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scaler = MediaQuery.textScalerOf(context);
    if (_ctrl.duration == null || scaler != _lastTextScaler) {
      _lastTextScaler = scaler;
      _recomputeAndRun(restartIfRunning: false);
    }
  }

  @override
  void didUpdateWidget(covariant _MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    final textChanged =
        oldWidget.text != widget.text || oldWidget.fontSize != widget.fontSize;
    final animateChanged = oldWidget.animate != widget.animate;

    if (textChanged || animateChanged) {
      _recomputeAndRun(resetProgress: textChanged);
    }
  }

  void _recomputeAndRun({
    bool resetProgress = false,
    bool restartIfRunning = true,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: _segment, style: _style),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: _lastTextScaler,
    )..layout();

    _segmentWidth = math.max(120.0, tp.width.ceilToDouble());

    _ctrl.duration = Duration(
      milliseconds: (_segmentWidth * 55).round().clamp(6000, 60000),
    );

    if (resetProgress) {
      _ctrl.value = 0.0;
    }

    if (widget.animate) {
      if (!_ctrl.isAnimating || restartIfRunning || resetProgress) {
        _ctrl.repeat();
      }
    } else {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth =
          constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
          final repeatCount = (availableWidth / _segmentWidth).ceil() + 2;

          return ClipRect(
            child: OverflowBox(
              maxWidth: double.infinity,
              alignment: Alignment.centerLeft,
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, child) {
                    final dx = -_ctrl.value * _segmentWidth;
                    return Transform.translate(
                      offset: Offset(dx, 0),
                      child: child,
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      repeatCount,
                          (_) => SizedBox(
                        width: _segmentWidth,
                        child: Text(
                          _segment,
                          style: _style,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}