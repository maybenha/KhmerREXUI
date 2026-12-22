import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/goal_model.dart';

class GoalRepository {
  final ApiClient api;
  GoalRepository(this.api);

  Future<List<SavingGoal>> list() async {
    final res = await api.get('/api/goals');
    _ok(res);
    return (res.data as List)
        .map((e) => SavingGoal.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SavingGoal> create({
    required String name,
    String? description,
    required double targetAmount,
    required String currency,
    int? linkedCardId,
    DateTime? targetDate,
  }) async {
    final res = await api.post('/api/goals', data: {
      'name': name,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      'targetAmount': targetAmount,
      'currency': currency,
      if (linkedCardId != null) 'linkedCardId': linkedCardId,
      if (targetDate != null)
        'targetDate': targetDate.toIso8601String().split('T').first,
    });
    _ok(res);
    return SavingGoal.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SavingGoal> contribute({
    required int goalId,
    required double amount,
  }) async {
    final res = await api.post('/api/goals/$goalId/contribute', data: {
      'amount': amount,
    });
    _ok(res);
    return SavingGoal.fromJson(res.data as Map<String, dynamic>);
  }

  Future<SavingGoal> returnToWallet({required int goalId}) async {
    final res = await api.post('/api/goals/$goalId/return-to-wallet');
    _ok(res);
    return SavingGoal.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> cancel(int goalId) async {
    final res = await api.patch('/api/goals/$goalId/cancel');
    _ok(res);
  }

  void _ok(dynamic res) {
    final code = res.statusCode as int;
    if (code < 200 || code >= 300) {
      throw Exception((res.data is Map && res.data['error'] != null)
          ? res.data['error']
          : 'Request failed ($code)');
    }
  }
}

final goalRepositoryProvider = FutureProvider<GoalRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return GoalRepository(api);
});

final goalsProvider = FutureProvider<List<SavingGoal>>((ref) async {
  final authState = ref.watch(authControllerProvider);
  if (authState is! AuthAuthenticated) return const <SavingGoal>[];
  final repo = await ref.watch(goalRepositoryProvider.future);
  return repo.list();
});