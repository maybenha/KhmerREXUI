import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../models/wallet_model.dart';

class WalletRepository {
  final ApiClient api;
  WalletRepository(this.api);

  Future<List<Wallet>> list() async {
    final res = await api.get('/api/cards');
    _ok(res);
    return (res.data as List)
        .map((e) => Wallet.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Wallet> create({
    required String name,
    required String cardType,
    required String gradientTheme,
    required String currency,
    String? description,
    double initialBalance = 0.0,
  }) async {
    final res = await api.post('/api/cards', data: {
      'name': name,
      'cardType': cardType,
      'gradientTheme': gradientTheme,
      'currency': currency,
      if (description != null && description.isNotEmpty)
        'description': description,
      'initialBalance': initialBalance,
    });
    _ok(res);
    return Wallet.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Wallet> update({
    required int cardId,
    required String name,
    String? cardType,
    required String gradientTheme,
    String? description,
  }) async {
    final res = await api.put('/api/cards/$cardId', data: {
      'name': name,
      if (cardType != null) 'cardType': cardType,
      'gradientTheme': gradientTheme,
      if (description != null) 'description': description,
    });
    _ok(res);
    return Wallet.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> recordCardExpense({
    required int cardId,
    required double amount,
    required String currency,
    required String category,
    required String description,
    DateTime? txnDate,
  }) async {
    final clientTxnId = 'exp-${DateTime.now().microsecondsSinceEpoch}-$cardId';
    final res = await api.post('/api/transactions/expenses', data: {
      'clientTxnId': clientTxnId,
      'cardId': cardId,
      'amount': amount,
      'currency': currency,
      'category': category,
      'description': description,
      'txnDate': (txnDate ?? DateTime.now()).toUtc().toIso8601String(),
    });
    _ok(res);
  }

  Future<void> recordCardIncome({
    required int cardId,
    required double amount,
    required String currency,
    required String category,
    required String description,
    DateTime? txnDate,
  }) async {
    final clientTxnId = 'inc-${DateTime.now().microsecondsSinceEpoch}-$cardId';
    final res = await api.post('/api/transactions/income', data: {
      'clientTxnId': clientTxnId,
      'cardId': cardId,
      'amount': amount,
      'currency': currency,
      'category': category,
      'description': description,
      'txnDate': (txnDate ?? DateTime.now()).toUtc().toIso8601String(),
    });
    _ok(res);
  }

  Future<Map<String, dynamic>> recordCardDeposit({
    required int cardId,
    required double amount,
    required String currency,
    String? description,
    DateTime? txnDate,
  }) async {
    final clientTxnId = 'dep-${DateTime.now().microsecondsSinceEpoch}-$cardId';
    final resolvedDesc =
    (description != null && description.trim().isNotEmpty)
        ? description.trim()
        : 'Card Deposit';
    final res = await api.post('/api/transactions', data: {
      'clientTxnId': clientTxnId,
      'type': 'DEPOSIT',
      'cardId': cardId,
      'amount': amount,
      'currency': currency,
      'category': 'Deposit',
      'description': resolvedDesc,
      'txnDate': (txnDate ?? DateTime.now()).toUtc().toIso8601String(),
    });
    _ok(res);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> recordCardWithdrawal({
    required int cardId,
    required double amount,
    required String currency,
    String? description,
    DateTime? txnDate,
  }) async {
    final clientTxnId = 'wd-${DateTime.now().microsecondsSinceEpoch}-$cardId';
    final resolvedDesc =
    (description != null && description.trim().isNotEmpty)
        ? description.trim()
        : 'Card Withdrawal';
    final res = await api.post('/api/transactions', data: {
      'clientTxnId': clientTxnId,
      'type': 'WITHDRAWAL',
      'cardId': cardId,
      'amount': amount,
      'currency': currency,
      'category': 'Withdrawal',
      'description': resolvedDesc,
      'txnDate': (txnDate ?? DateTime.now()).toUtc().toIso8601String(),
    });
    _ok(res);
    return Map<String, dynamic>.from(res.data as Map);
  }

  // --- FUND / DEPOSIT ---
  Future<Wallet> addBalance({
    required int cardId,
    required double amount,
    String? description,
    DateTime? txnDate,
  }) async {
    final res = await api.post('/api/cards/$cardId/fund', data: {
      'amount': amount,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      'txnDate': (txnDate ?? DateTime.now()).toUtc().toIso8601String(),
    });
    _ok(res);
    return Wallet.fromJson(res.data as Map<String, dynamic>);
  }

  // --- WITHDRAW ---
  Future<Wallet> withdraw({
    required int cardId,
    required double amount,
    String? description,
    DateTime? txnDate,
  }) async {
    final res = await api.post('/api/cards/$cardId/withdraw', data: {
      'amount': amount,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      'txnDate': (txnDate ?? DateTime.now()).toUtc().toIso8601String(),
    });
    _ok(res);
    return Wallet.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> archive(int cardId) async {
    final res = await api.patch('/api/cards/$cardId/archive');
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

final walletRepositoryProvider = FutureProvider<WalletRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return WalletRepository(api);
});