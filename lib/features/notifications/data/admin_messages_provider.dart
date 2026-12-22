import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';

class AdminDirectMessage {
  final String id;
  final String targetUsername;
  final String senderName;
  final String title;
  final String body;
  final bool isRead;
  final DateTime sentAt;

  const AdminDirectMessage({
    required this.id,
    required this.targetUsername,
    required this.senderName,
    required this.title,
    required this.body,
    required this.isRead,
    required this.sentAt,
  });

  factory AdminDirectMessage.fromJson(Map<String, dynamic> j) => AdminDirectMessage(
    id: j['id'].toString(),
    targetUsername: (j['targetUsername'] ?? 'ALL').toString(),
    senderName: (j['senderName'] ?? 'Admin').toString(),
    title: (j['title'] ?? 'Message from Admin').toString(),
    body: (j['body'] ?? '').toString(),
    isRead: j['isRead'] == true,
    sentAt: DateTime.parse(j['sentAt'] as String).toLocal(),
  );
}

class AdminMessageRepository {
  final ApiClient api;
  AdminMessageRepository(this.api);

  String _extractError(dynamic data, int? statusCode) {
    if (data is Map) {
      final msg = data['error'] ?? data['message'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString().trim();
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    return statusCode != null ? 'Server error ($statusCode)' : 'Network error';
  }

  Future<AdminDirectMessage> sendMessage({
    required String targetUsername,
    required String title,
    required String body,
  }) async {
    try {
      final res = await api.post('/api/admin/messages', data: {
        'targetUsername': targetUsername,
        'title': title,
        'body': body,
      });
      if (res.statusCode == null || res.statusCode! < 200 || res.statusCode! >= 300) {
        throw Exception(_extractError(res.data, res.statusCode));
      }
      return AdminDirectMessage.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw Exception(_extractError(e.response?.data, e.response?.statusCode));
    }
  }

  Future<List<AdminDirectMessage>> listAdminSent() async {
    try {
      final res = await api.get('/api/admin/messages');
      if (res.statusCode != 200) {
        throw Exception(_extractError(res.data, res.statusCode));
      }
      return (res.data as List)
          .map((e) => AdminDirectMessage.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw Exception(_extractError(e.response?.data, e.response?.statusCode));
    }
  }

  Future<List<AdminDirectMessage>> listForCurrentUser() async {
    try {
      final res = await api.get('/api/messages/admin');
      if (res.statusCode != 200) {
        throw Exception(_extractError(res.data, res.statusCode));
      }
      return (res.data as List)
          .map((e) => AdminDirectMessage.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw Exception(_extractError(e.response?.data, e.response?.statusCode));
    }
  }

  Future<void> markRead(String messageId) async {
    try {
      await api.patch('/api/messages/admin/$messageId/read');
    } on DioException catch (e) {
      throw Exception(_extractError(e.response?.data, e.response?.statusCode));
    }
  }
}

final adminMessageRepositoryProvider = FutureProvider<AdminMessageRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return AdminMessageRepository(api);
});

/// Admin: all messages saved in DB
final adminSentMessagesProvider = FutureProvider<List<AdminDirectMessage>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) return const [];
  final repo = await ref.watch(adminMessageRepositoryProvider.future);
  return repo.listAdminSent();
});

/// User: messages for current user or 'ALL' from DB
final userAdminMessagesProvider = FutureProvider<List<AdminDirectMessage>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) return const [];
  final repo = await ref.watch(adminMessageRepositoryProvider.future);
  return repo.listForCurrentUser();
});