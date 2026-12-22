import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/api/api_client.dart';
import '../../../core/sync/sync_service.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final ApiClient api;
  final SyncService queue;
  final _uuid = const Uuid();

  TransactionRepository(this.api, this.queue);

  Future<List<TransactionItem>> list() async {
    final res = await api.get('/api/transactions');
    _ok(res);
    return (res.data as List)
        .map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TransactionItem> createIncome({
    required int cardId,
    required double amount,
    required String currency,
    String? category,
    String? description,
    String? clientTxnId,
  }) async {
    final cid = clientTxnId ?? _uuid.v4();
    try {
      final res = await api.post('/api/transactions/income', data: {
        'clientTxnId': cid,
        'cardId': cardId,
        'amount': amount,
        'currency': currency,
        'category': category,
        'description': description,
      });
      _ok(res);
      return TransactionItem.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      if (!isOfflineError(e)) rethrow;
      await queue.queueTransaction(
        type: 'INCOME',
        destinationCardId: cardId,
        amount: amount,
        currency: currency,
        category: category,
        description: description,
        clientTxnId: cid,
      );
      return TransactionItem(
        id: -DateTime.now().millisecondsSinceEpoch,
        userId: 0,
        reference: 'OFFLINE',
        clientTxnId: cid,
        type: 'INCOME',
        amount: amount,
        currency: currency,
        category: category,
        description: description,
        destinationCardId: cardId,
        status: 'PENDING_SYNC',
        txnDate: DateTime.now(),
      );
    }
  }

  Future<TransactionItem> createExpense({
    required int cardId,
    required double amount,
    required String currency,
    String? category,
    String? description,
    String? recipientName,
    String? recipientPhone,
    String? clientTxnId,
  }) async {
    final cid = clientTxnId ?? _uuid.v4();
    try {
      final res = await api.post('/api/transactions/expenses', data: {
        'clientTxnId': cid,
        'cardId': cardId,
        'amount': amount,
        'currency': currency,
        'category': category,
        'description': description,
        'recipientName': recipientName,
        'recipientPhone': recipientPhone,
      });
      _ok(res);
      return TransactionItem.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      if (!isOfflineError(e)) rethrow;
      await queue.queueTransaction(
        type: 'EXPENSE',
        sourceCardId: cardId,
        amount: amount,
        currency: currency,
        category: category,
        description: description,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        clientTxnId: cid,
      );
      return TransactionItem(
        id: -DateTime.now().millisecondsSinceEpoch,
        userId: 0,
        reference: 'OFFLINE',
        clientTxnId: cid,
        type: 'EXPENSE',
        amount: amount,
        currency: currency,
        category: category,
        description: description,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        sourceCardId: cardId,
        status: 'PENDING_SYNC',
        txnDate: DateTime.now(),
      );
    }
  }

  Future<TransactionItem> transfer({
    required int sourceCardId,
    required int destinationCardId,
    required double amount,
    required String currency,
    String? description,
    String? clientTxnId,
  }) async {
    final cid = clientTxnId ?? _uuid.v4();
    final res = await api.post('/api/transactions/transfers', data: {
      'clientTxnId': cid,
      'sourceCardId': sourceCardId,
      'destinationCardId': destinationCardId,
      'amount': amount,
      'currency': currency,
      'description': description,
    });
    _ok(res);
    return TransactionItem.fromJson(res.data as Map<String, dynamic>);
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

final transactionRepositoryProvider = FutureProvider<TransactionRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  final sync = await ref.watch(syncServiceProvider.future);
  return TransactionRepository(api, sync);
});