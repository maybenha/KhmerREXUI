import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../../budget/data/budget_repository.dart';
import '../../goal/data/goal_repository.dart';
import '../../transaction/providers/transaction_providers.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../models/analytics_models.dart';

class AnalyticsRepository {
  final ApiClient api;
  AnalyticsRepository(this.api);

  Future<AnalyticsBundle> bundle() async {
    final res = await api.get('/api/analytics/bundle');
    final code = res.statusCode ?? 0;
    if (code != 200) throw Exception('Failed: $code');
    return AnalyticsBundle.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<FinancialReportItem>> listReports() async {
    final res = await api.get('/api/reports');
    final code = res.statusCode ?? 0;
    if (code != 200) {
      throw Exception('Failed to load reports: $code');
    }
    return (res.data as List)
        .map((e) => FinancialReportItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<FinancialReportItem> saveReport(FinancialReportItem report) async {
    final res = await api.post('/api/reports', data: report.toJson());
    final code = res.statusCode ?? 0;
    if (code < 200 || code >= 300) {
      throw Exception('Failed to save report: $code');
    }
    return FinancialReportItem.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteReport(String id) async {
    final numericId = int.tryParse(id);
    if (numericId == null) return;
    final res = await api.delete('/api/reports/$numericId');
    final code = res.statusCode ?? 0;
    if (code < 200 || code >= 300) {
      throw Exception('Failed to delete report: $code');
    }
  }
}

final analyticsRepositoryProvider =
FutureProvider<AnalyticsRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return AnalyticsRepository(api);
});

/// Automatically refreshes whenever transactions, wallets, goals, or budgets change.
final analyticsBundleProvider =
FutureProvider.autoDispose<AnalyticsBundle>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) {
    throw Exception('Not authenticated');
  }

  // Re-fetch analytics whenever any financial data changes
  ref.watch(transactionsProvider.select((v) => v.valueOrNull));
  ref.watch(walletsProvider.select((v) => v.valueOrNull));
  ref.watch(goalsProvider.select((v) => v.valueOrNull));
  ref.watch(budgetsProvider.select((v) => v.valueOrNull));

  final repo = await ref.watch(analyticsRepositoryProvider.future);
  return repo.bundle();
});

class DownloadedReportsNotifier
    extends StateNotifier<List<FinancialReportItem>> {
  final Ref _ref;

  DownloadedReportsNotifier(this._ref) : super(const []) {
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      final repo = await _ref.read(analyticsRepositoryProvider.future);
      final items = await repo.listReports();
      if (mounted) state = items;
    } catch (_) {
      // Keep existing state if temporarily offline
    }
  }

  Future<FinancialReportItem> addReport(FinancialReportItem report) async {
    try {
      final repo = await _ref.read(analyticsRepositoryProvider.future);
      final saved = await repo.saveReport(report);
      if (mounted) {
        state = [saved, ...state.where((r) => r.id != saved.id)];
      }
      return saved;
    } catch (_) {
      if (mounted) state = [report, ...state];
      return report;
    }
  }

  Future<void> removeReport(String id) async {
    state = state.where((r) => r.id != id).toList();
    try {
      final repo = await _ref.read(analyticsRepositoryProvider.future);
      await repo.deleteReport(id);
    } catch (_) {}
  }
}

final downloadedReportsProvider = StateNotifierProvider<
    DownloadedReportsNotifier, List<FinancialReportItem>>((ref) {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) {
    return DownloadedReportsNotifier(ref);
  }
  return DownloadedReportsNotifier(ref);
});