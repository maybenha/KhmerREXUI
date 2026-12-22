import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../models/auth_models.dart';

class AuthRepository {
  final ApiClient api;
  AuthRepository(this.api);

  Future<AuthUser> register({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      final res = await api.post('/api/auth/register', data: {
        'fullName': fullName,
        'username': username,
        'email': email,
        'phoneNumber': phoneNumber,
        'password': password,
        'confirmPassword': confirmPassword,
        'acceptedTerms': true,
      });
      _assertOk(res);
      return AuthUser.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<AuthUser> login({
    required String usernameOrPhone,
    required String password,
  }) async {
    try {
      final res = await api.post('/api/auth/login', data: {
        'usernameOrPhone': usernameOrPhone,
        'password': password,
      });
      _assertOk(res);
      return AuthUser.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<AuthUser> adminLogin({
    required String username,
    required String password,
  }) async {
    try {
      final res = await api.post('/api/admin/auth/login', data: {
        'username': username,
        'password': password,
      });
      _assertOk(res);
      return AuthUser.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<AuthUser?> me() async {
    try {
      final res = await api.get('/api/auth/me');
      if (res.statusCode == 200 && res.data is Map) {
        final data = res.data as Map<String, dynamic>;
        if (data['authenticated'] == true) return AuthUser.fromJson(data);
      }
    } catch (_) {}

    try {
      final res = await api.get('/api/admin/auth/me');
      if (res.statusCode == 200 && res.data is Map) {
        final data = res.data as Map<String, dynamic>;
        if (data['authenticated'] == true) return AuthUser.fromJson(data);
      }
    } catch (_) {}

    return null;
  }

  Future<void> logout() async {
    try { await api.post('/api/auth/logout'); } catch (_) {}
    try { await api.post('/api/admin/auth/logout'); } catch (_) {}
    await api.clearCookies();
  }

  AuthException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return AuthException(
          'Slow internet connection. Please try again.',
          408,
        );
      case DioExceptionType.connectionError:
        return AuthException(
          'No internet connection. Please check your network and try again.',
          0,
        );
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 500;
        final data = e.response?.data;
        final msg = (data is Map && data['error'] != null)
            ? data['error'].toString()
            : 'Server error ($code). Please try again.';
        return AuthException(msg, code);
      case DioExceptionType.cancel:
        return AuthException('Request was cancelled.', 0);
      default:
        final raw = (e.message ?? e.error?.toString() ?? '').toLowerCase();
        if (raw.contains('timeout')) {
          return AuthException(
            'Slow internet connection. Please try again.',
            408,
          );
        }
        if (raw.contains('socketexception') ||
            raw.contains('failed host lookup') ||
            raw.contains('network is unreachable') ||
            raw.contains('connection refused')) {
          return AuthException(
            'Lost internet connection. Please check your network and try again.',
            0,
          );
        }
        return AuthException(
          'Slow or unstable internet connection. Please try again.',
          0,
        );
    }
  }

  void _assertOk(Response res) {
    final code = res.statusCode ?? 0;
    if (code < 200 || code >= 300) {
      final msg = (res.data is Map && res.data['error'] != null)
          ? res.data['error'].toString()
          : 'Request failed ($code)';
      throw AuthException(msg, code);
    }
  }
}

class AuthException implements Exception {
  final String message;
  final int code;
  AuthException(this.message, this.code);
  @override
  String toString() => message;
}

final authRepositoryProvider = FutureProvider<AuthRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return AuthRepository(api);
});