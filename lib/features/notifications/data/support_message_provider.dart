import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';

class SupportMessageItem {
  final int id;
  final int userId;
  final String username;
  final String fullName;
  final String phoneNumber;
  final String subject;
  final String body;
  final String status;
  final String? adminReply;
  final DateTime createdAt;
  final DateTime? repliedAt;

  SupportMessageItem({
    required this.id,
    required this.userId,
    required this.username,
    required this.fullName,
    required this.phoneNumber,
    required this.subject,
    required this.body,
    required this.status,
    this.adminReply,
    required this.createdAt,
    this.repliedAt,
  });

  bool get isResolved => status.toUpperCase() == 'RESOLVED';

  factory SupportMessageItem.fromJson(Map<String, dynamic> j) =>
      SupportMessageItem(
        id: (j['id'] as num).toInt(),
        userId: (j['userId'] as num).toInt(),
        username: (j['username'] ?? '') as String,
        fullName: (j['fullName'] ?? '') as String,
        phoneNumber: (j['phoneNumber'] ?? '') as String,
        subject: (j['subject'] ?? '') as String,
        body: (j['body'] ?? '') as String,
        status: (j['status'] ?? 'PENDING') as String,
        adminReply: j['adminReply'] as String?,
        createdAt: DateTime.parse(j['createdAt'].toString()).toLocal(),
        repliedAt: j['repliedAt'] != null
            ? DateTime.tryParse(j['repliedAt'].toString())?.toLocal()
            : null,
      );
}

class SupportMessageRepository {
  final ApiClient api;
  SupportMessageRepository(this.api);

  Future<List<SupportMessageItem>> listMine() async {
    final res = await api.get('/api/messages/to-admin');
    _ok(res);
    return (res.data as List)
        .map((e) => SupportMessageItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SupportMessageItem> sendToAdmin({
    required String subject,
    required String body,
  }) async {
    final res = await api.post('/api/messages/to-admin', data: {
      'subject': subject,
      'body': body,
    });
    _ok(res);
    return SupportMessageItem.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<SupportMessageItem>> listForAdmin() async {
    final res = await api.get('/api/admin/user-messages');
    _ok(res);
    return (res.data as List)
        .map((e) => SupportMessageItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SupportMessageItem> replyAsAdmin({
    required int id,
    required String adminReply,
    String status = 'RESOLVED',
  }) async {
    final res = await api.patch('/api/admin/user-messages/$id/reply', data: {
      'adminReply': adminReply,
      'status': status,
    });
    _ok(res);
    return SupportMessageItem.fromJson(res.data as Map<String, dynamic>);
  }

  void _ok(dynamic res) {
    final code = res.statusCode ?? 0;
    if (code < 200 || code >= 300) {
      throw Exception((res.data is Map && res.data['error'] != null)
          ? res.data['error']
          : 'Request failed ($code)');
    }
  }
}

final supportMessageRepositoryProvider =
FutureProvider<SupportMessageRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return SupportMessageRepository(api);
});

final userSupportMessagesProvider =
FutureProvider<List<SupportMessageItem>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) return const [];
  final repo = await ref.watch(supportMessageRepositoryProvider.future);
  return repo.listMine();
});

final adminInboxMessagesProvider =
FutureProvider<List<SupportMessageItem>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) return const [];
  final repo = await ref.watch(supportMessageRepositoryProvider.future);
  return repo.listForAdmin();
});