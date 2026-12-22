import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../data/auth_repository.dart';
import '../models/auth_models.dart';

sealed class AuthState { const AuthState(); }
class AuthUnknown extends AuthState { const AuthUnknown(); }
class AuthChecking extends AuthState { const AuthChecking(); }
class AuthUnauthenticated extends AuthState { const AuthUnauthenticated(); }
class AuthAuthenticated extends AuthState {
  final AuthUser user;
  const AuthAuthenticated(this.user);
}
class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}

class AuthController extends StateNotifier<AuthState> {
  final Ref ref;
  bool _hasAttemptedLogin = false;

  AuthController(this.ref) : super(const AuthUnknown()) {
    bootstrap();
  }

  /// One-time login: clear previous local cache & session cookies on app launch
  /// and wait for the user to explicitly click the Login button.
  Future<void> bootstrap() async {
    try {
      final db = ref.read(appDatabaseProvider);
      await db.clearAll();
    } catch (_) {}

    try {
      final repo = await ref.read(authRepositoryProvider.future);
      if (!_hasAttemptedLogin) {
        await repo.api.clearCookies();
      }
    } catch (_) {}

    if (!_hasAttemptedLogin) {
      state = const AuthUnauthenticated();
    }
  }

  Future<void> login(String usernameOrPhone, String password) async {
    _hasAttemptedLogin = true;
    state = const AuthChecking();
    try {
      final repo = await ref.read(authRepositoryProvider.future);
      AuthException? userError;

      // 1. USER login first
      try {
        final user = await repo.login(
          usernameOrPhone: usernameOrPhone,
          password: password,
        );
        await _afterLogin(user);
        return;
      } on AuthException catch (e) {
        // Network/timeout (0, 408), suspended (403), or locked (429): stop immediately
        if (e.code == 0 || e.code == 408 || e.code == 403 || e.code == 429) {
          state = AuthError(e.message);
          return;
        }
        if (e.code != 401 && e.code != 400) rethrow;
        userError = e;
      }

      // 2. Fallback: ADMIN login
      try {
        final admin = await repo.adminLogin(
          username: usernameOrPhone,
          password: password,
        );
        await _afterLogin(admin);
      } on AuthException catch (adminError) {
        state = AuthError(_resolveLoginError(userError, adminError));
      }
    } catch (e) {
      state = AuthError(_friendlyUnexpectedError(e));
    }
  }

  String _resolveLoginError(AuthException? userError, AuthException adminError) {
    if (adminError.code == 0 || adminError.code == 408) {
      return adminError.message;
    }

    if (userError != null && userError.message.contains('Attempts:')) {
      return userError.message.replaceFirst(
        'Invalid credentials',
        'Invalid username/phone or password',
      );
    }

    if (adminError.code == 401 ||
        adminError.message.toLowerCase().contains('invalid admin credentials')) {
      return 'Invalid username/phone or password';
    }

    return userError?.message ?? adminError.message;
  }

  String _friendlyUnexpectedError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('timeout')) {
      return 'Slow internet connection. Please try again.';
    }
    if (msg.contains('socketexception') ||
        msg.contains('connection') ||
        msg.contains('host lookup') ||
        msg.contains('dioexception')) {
      return 'No internet connection. Please check your network and try again.';
    }
    return e.toString();
  }

  Future<void> register({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
  }) async {
    _hasAttemptedLogin = true;
    state = const AuthChecking();
    try {
      final repo = await ref.read(authRepositoryProvider.future);
      await repo.register(
        fullName: fullName,
        username: username,
        email: email,
        phoneNumber: phoneNumber,
        password: password,
        confirmPassword: confirmPassword,
      );

      // Log in immediately so Spring Security creates the JSESSIONID session cookie
      final loggedInUser = await repo.login(
        usernameOrPhone: username,
        password: password,
      );
      await _afterLogin(loggedInUser);
    } on AuthException catch (e) {
      state = AuthError(e.message);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  Future<void> _afterLogin(AuthUser user) async {
    try {
      final db = ref.read(appDatabaseProvider);
      await db.clearAll();
    } catch (_) {}

    state = AuthAuthenticated(user);
  }

  Future<void> logout() async {
    try {
      final repo = await ref.read(authRepositoryProvider.future);
      await repo.logout();
    } finally {
      try {
        final db = ref.read(appDatabaseProvider);
        await db.clearAll();
      } catch (_) {}

      state = const AuthUnauthenticated();
    }
  }
}

final authControllerProvider =
StateNotifierProvider<AuthController, AuthState>((ref) => AuthController(ref));