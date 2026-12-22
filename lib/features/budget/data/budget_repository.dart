import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/data/notification_repository.dart';
import '../../transaction/providers/transaction_providers.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../models/budget_model.dart';

class BudgetRepository {
  final ApiClient api;
  BudgetRepository(this.api);

  Future<List<Budget>> list() async {
    final res = await api.get('/api/budgets');
    _ok(res);
    return (res.data as List)
        .map((e) => Budget.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Budget> create({
    String category = 'Overall',
    String? description,
    required double limit,
    required String currency,
    required String periodType,
    required DateTime periodStart,
  }) async {
    final res = await api.post('/api/budgets', data: {
      'category': category,
      if (description != null && description.isNotEmpty)
        'description': description,
      'monthlyLimit': limit,
      'currency': currency,
      'periodType': periodType,
      'periodStart': periodStart.toIso8601String().substring(0, 10),
    });
    _ok(res);
    return Budget.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Budget> update(
      int id, {
        double? limit,
        String? description,
      }) async {
    final res = await api.put('/api/budgets/$id', data: {
      if (limit != null) 'monthlyLimit': limit,
      if (description != null) 'description': description,
    });
    _ok(res);
    return Budget.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    final res = await api.delete('/api/budgets/$id');
    _ok(res);
  }

  void _ok(dynamic res) {
    final code = (res.statusCode as int?) ?? 0;
    if (code < 200 || code >= 300) {
      throw Exception((res.data is Map && res.data['error'] != null)
          ? res.data['error']
          : 'Request failed ($code)');
    }
  }
}

final budgetRepositoryProvider = FutureProvider<BudgetRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return BudgetRepository(api);
});

class BudgetsNotifier extends AsyncNotifier<List<Budget>> {
  bool _refreshing = false;

  @override
  Future<List<Budget>> build() async {
    final authState = ref.watch(authControllerProvider);
    if (authState is! AuthAuthenticated) return const <Budget>[];

    // Live auto-sync whenever transactions or wallets change anywhere in the app
    ref.listen(transactionsProvider, (prev, next) {
      if (next.hasValue && prev?.valueOrNull != next.valueOrNull) {
        silentRefresh();
      }
    });

    ref.listen(walletsProvider, (prev, next) {
      if (next.hasValue && prev?.valueOrNull != next.valueOrNull) {
        silentRefresh();
      }
    });

    final repo = await ref.watch(budgetRepositoryProvider.future);
    return repo.list();
  }

  /// Fetches latest budgets silently without putting the UI back into loading state.
  Future<void> silentRefresh() async {
    if (_refreshing) return;
    final authState = ref.read(authControllerProvider);
    if (authState is! AuthAuthenticated) return;

    _refreshing = true;
    try {
      final repo = await ref.read(budgetRepositoryProvider.future);
      final fresh = await repo.list();
      state = AsyncData(fresh);
    } catch (_) {
      if (!state.hasValue) rethrow;
    } finally {
      _refreshing = false;
    }
  }

  void _syncNotifications() {
    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadCountProvider);
  }

  /// Creates a budget and updates state immediately (0ms), then syncs in background.
  Future<Budget> createBudget({
    String category = 'Overall',
    String? description,
    required double limit,
    required String currency,
    required String periodType,
    required DateTime periodStart,
  }) async {
    final repo = await ref.read(budgetRepositoryProvider.future);
    final created = await repo.create(
      category: category,
      description: description,
      limit: limit,
      currency: currency,
      periodType: periodType,
      periodStart: periodStart,
    );
    final current = state.valueOrNull ?? const <Budget>[];
    state = AsyncData([created, ...current.where((b) => b.id != created.id)]);
    _syncNotifications();
    unawaited(silentRefresh());
    return created;
  }

  /// Updates a budget immediately in state, then syncs in background.
  Future<Budget> updateBudget(
      int id, {
        double? limit,
        String? description,
      }) async {
    final repo = await ref.read(budgetRepositoryProvider.future);
    final updated = await repo.update(
      id,
      limit: limit,
      description: description,
    );
    final current = state.valueOrNull ?? const <Budget>[];
    state = AsyncData([
      for (final b in current) b.id == id ? updated : b,
    ]);
    _syncNotifications();
    unawaited(silentRefresh());
    return updated;
  }

  /// Optimistically removes the budget immediately; rolls back if API fails.
  Future<void> deleteBudget(int id) async {
    final previous = state.valueOrNull ?? const <Budget>[];
    state = AsyncData(previous.where((b) => b.id != id).toList());
    try {
      final repo = await ref.read(budgetRepositoryProvider.future);
      await repo.delete(id);
      _syncNotifications();
      unawaited(silentRefresh());
    } catch (e) {
      state = AsyncData(previous);
      rethrow;
    }
  }
}

final budgetsProvider =
AsyncNotifierProvider<BudgetsNotifier, List<Budget>>(BudgetsNotifier.new);