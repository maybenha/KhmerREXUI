import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../auth/providers/auth_provider.dart';

class PanhaConversationSummary {
  final int id;
  final String title;
  final String language;
  final DateTime updatedAt;

  PanhaConversationSummary({
    required this.id,
    required this.title,
    required this.language,
    required this.updatedAt,
  });

  factory PanhaConversationSummary.fromJson(Map<String, dynamic> j) =>
      PanhaConversationSummary(
        id: (j['id'] as num).toInt(),
        title: (j['title'] ?? 'Chat') as String,
        language: (j['language'] ?? 'auto') as String,
        updatedAt: DateTime.parse(j['updatedAt'].toString()).toLocal(),
      );
}

class PanhaChatReply {
  final int conversationId;
  final int messageId;
  final String answer;
  final String language;
  final List<String> sources;
  final bool escalationRequired;
  final bool usedFallback;
  final DateTime createdAt;

  PanhaChatReply({
    required this.conversationId,
    required this.messageId,
    required this.answer,
    required this.language,
    required this.sources,
    required this.escalationRequired,
    required this.usedFallback,
    required this.createdAt,
  });

  factory PanhaChatReply.fromJson(Map<String, dynamic> j) => PanhaChatReply(
    conversationId: (j['conversationId'] as num).toInt(),
    messageId: (j['messageId'] as num).toInt(),
    answer: (j['answer'] ?? '') as String,
    language: (j['language'] ?? 'en') as String,
    sources: ((j['sources'] as List?) ?? const [])
        .map((e) => e is Map ? (e['title'] ?? '').toString() : e.toString())
        .where((s) => s.isNotEmpty)
        .toList(),
    escalationRequired: (j['escalationRequired'] as bool?) ?? false,
    usedFallback: (j['usedFallback'] as bool?) ?? false,
    createdAt: DateTime.parse(j['createdAt'].toString()).toLocal(),
  );
}

class PanhaMessageView {
  final int id;
  final bool fromBot;
  final String text;
  final List<String> sources;
  final bool escalationRequired;
  final DateTime time;
  final bool? helpfulFeedback;

  PanhaMessageView({
    required this.id,
    required this.fromBot,
    required this.text,
    this.sources = const [],
    this.escalationRequired = false,
    required this.time,
    this.helpfulFeedback,
  });

  PanhaMessageView copyWith({bool? helpfulFeedback}) => PanhaMessageView(
    id: id,
    fromBot: fromBot,
    text: text,
    sources: sources,
    escalationRequired: escalationRequired,
    time: time,
    helpfulFeedback: helpfulFeedback ?? this.helpfulFeedback,
  );

  factory PanhaMessageView.fromJson(Map<String, dynamic> j) =>
      PanhaMessageView(
        id: (j['id'] as num).toInt(),
        fromBot: (j['sender'] ?? 'BOT').toString().toUpperCase() == 'BOT',
        text: (j['message'] ?? '') as String,
        sources: ((j['sources'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        escalationRequired: (j['escalationRequired'] as bool?) ?? false,
        time: DateTime.parse(j['createdAt'].toString()).toLocal(),
      );
}

class PanhaChatRepository {
  final ApiClient api;
  PanhaChatRepository(this.api);

  Future<PanhaChatReply> sendMessage({
    int? conversationId,
    required String message,
    String language = 'auto',
  }) async {
    final res = await api.post(
      '/api/chat/message',
      data: {
        if (conversationId != null) 'conversationId': conversationId,
        'message': message,
        'language': language,
      },
      options: Options(receiveTimeout: const Duration(seconds: 120)),
    );
    _ok(res);
    return PanhaChatReply.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<PanhaConversationSummary>> listConversations() async {
    final res = await api.get('/api/chat/conversations');
    _ok(res);
    return (res.data as List)
        .map((e) => PanhaConversationSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PanhaMessageView>> getMessages(int conversationId) async {
    final res = await api.get('/api/chat/$conversationId/messages');
    _ok(res);
    return (res.data as List)
        .map((e) => PanhaMessageView.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> archiveConversation(int conversationId) async {
    final res = await api.delete('/api/chat/$conversationId');
    _ok(res);
  }

  Future<void> submitFeedback({
    required int messageId,
    required bool helpful,
  }) async {
    final res = await api.post('/api/chat/feedback', data: {
      'messageId': messageId,
      'helpful': helpful,
    });
    _ok(res);
  }

  void _ok(dynamic res) {
    final code = (res.statusCode as int?) ?? 0;
    if (code < 200 || code >= 300) {
      throw Exception((res.data is Map && res.data['error'] != null)
          ? res.data['error']
          : 'Chat request failed ($code)');
    }
  }
}

final panhaChatRepositoryProvider =
FutureProvider<PanhaChatRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return PanhaChatRepository(api);
});

final panhaConversationsProvider =
FutureProvider<List<PanhaConversationSummary>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) return const [];
  final repo = await ref.watch(panhaChatRepositoryProvider.future);
  return repo.listConversations();
});