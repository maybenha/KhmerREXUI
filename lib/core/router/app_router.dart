import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/shell/main_shell.dart';
import '../../features/admin/admin_shell.dart';
import '../sync/sync_service.dart';

class AppGate extends ConsumerStatefulWidget {
  const AppGate({super.key});

  @override
  ConsumerState<AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<AppGate> {
  bool _minSplashCompleted = false;
  bool _postLoginLoading = false;
  Timer? _splashTimer;
  Timer? _postLoginTimer;

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) {
        setState(() => _minSplashCompleted = true);
      }
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _postLoginTimer?.cancel();
    super.dispose();
  }

  void _triggerPostLoginDelay() {
    _postLoginTimer?.cancel();
    setState(() => _postLoginLoading = true);
    _postLoginTimer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() => _postLoginLoading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next is AuthAuthenticated) {
        Navigator.maybeOf(context)?.popUntil((route) => route.isFirst);

        // If user just signed in after splash finished, show workspace loading UI
        if (_minSplashCompleted && previous is! AuthAuthenticated) {
          _triggerPostLoginDelay();
        }
      } else if (next is AuthUnauthenticated) {
        _postLoginTimer?.cancel();
        if (_postLoginLoading) {
          setState(() => _postLoginLoading = false);
        }
      }
    });

    final state = ref.watch(authControllerProvider);

    if (state is AuthAuthenticated) {
      ref.watch(syncServiceProvider);
    }

    final Widget screen;
    if (!_minSplashCompleted || state is AuthUnknown) {
      screen = const SplashScreen(
        key: ValueKey('startup-splash'),
      );
    } else if (state is AuthAuthenticated && _postLoginLoading) {
      screen = const SplashScreen(
        key: ValueKey('post-login-loading'),
        subtitleOverride: 'Sign in successful! Welcome to KhmerREX...',
      );
    } else {
      screen = switch (state) {
        AuthAuthenticated(:final user) => user.isAdmin
            ? const AdminShell(key: ValueKey('admin-shell'))
            : const MainShell(key: ValueKey('main-shell')),
        _ => const LoginScreen(key: ValueKey('login')),
      };
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 550),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: screen,
    );
  }
}