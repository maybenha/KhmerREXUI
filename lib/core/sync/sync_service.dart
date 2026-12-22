import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../api/api_client.dart';
import '../db/app_database.dart';
import '../db/database_provider.dart';

export '../db/database_provider.dart' show appDatabaseProvider;

bool isOfflineError(Object? error) {
  if (error == null) return false;
  if (error is DioException) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return true;
    }
  }
  final msg = error.toString().toLowerCase();
  return msg.contains('socketexception') ||
      msg.contains('connection error') ||
      msg.contains('connection errored') ||
      msg.contains('connection failed') ||
      msg.contains('connection refused') ||
      msg.contains('connection reset') ||
      msg.contains('connection timed out') ||
      msg.contains('network is unreachable') ||
      msg.contains('failed host lookup') ||
      msg.contains('no address associated with hostname') ||
      msg.contains('software caused connection abort');
}

class SyncService {
  final AppDatabase db;
  final ApiClient api;
  final _uuid = const Uuid();
  StreamSubscription? _connSub;

  SyncService(this.db, this.api);

  void start() {
    _connSub = Connectivity().onConnectivityChanged.listen((results) async {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online) await flushPending();
    });
    flushPending();
  }

  void stop() {
    _connSub?.cancel();
    _connSub = null;
  }

  Future<void> flushPending() async {
    final pending = await db.pendingSync();
    if (pending.isEmpty) return;

    final payload = pending.map((t) => {
      'clientTxnId': t.clientTxnId,
      'type': t.type,
      'sourceCardId': t.sourceCardId,
      'destinationCardId': t.destinationCardId,
      'amount': t.amount,
      'currency': t.currency,
      if (t.category != null) 'category': t.category,
      if (t.description != null) 'description': t.description,
      if (t.recipientName != null) 'recipientName': t.recipientName,
      if (t.recipientPhone != null) 'recipientPhone': t.recipientPhone,
      'txnDate': t.txnDate.toUtc().toIso8601String(),
    }).toList();

    try {
      final res = await api.post('/api/sync/transactions', data: {'transactions': payload});
      if (res.statusCode != 200) return;
      final body = res.data as Map<String, dynamic>;
      final results = (body['results'] as List).cast<Map<String, dynamic>>();

      for (final r in results) {
        final cid = r['clientTxnId'] as String;
        final status = r['status'] as String;
        if (status == 'SYNCED' || status == 'DUPLICATE') {
          await db.markSynced(cid, (r['serverTransactionId'] as num).toInt());
        } else if (status == 'REJECTED') {
          await db.markFailed(cid, (r['error'] ?? 'Rejected').toString());
          await _rollbackProvisional(cid);
        }
      }
    } catch (_) {
      // Offline — next connectivity event retries
    }

    await refreshFromServer();
  }

  Future<void> refreshFromServer() async {
    try {
      final res = await api.get('/api/sync/changes');
      if (res.statusCode != 200) return;
      final body = res.data as Map<String, dynamic>;
      final cards = (body['cards'] as List).cast<Map<String, dynamic>>();

      for (final c in cards) {
        final id = (c['id'] as num).toInt();
        final balance = (c['balance'] as num).toDouble();
        final existing = await db.walletById(id);
        if (existing == null) continue;
        await db.upsertWallet(LocalWalletsCompanion(
          id: Value(id),
          userId: Value(existing.userId),
          name: Value(existing.name),
          cardNumber: Value(existing.cardNumber),
          cardType: Value(existing.cardType),
          currency: Value(existing.currency),
          gradientTheme: Value(existing.gradientTheme),
          serverBalance: Value(balance),
          provisionalBalance: Value(balance),
          qrToken: Value(existing.qrToken),
          updatedAt: Value(DateTime.now()),
        ));
      }

      await db.setMeta(
        'lastSyncAt',
        (body['serverTime'] as String?) ?? DateTime.now().toUtc().toIso8601String(),
      );
    } catch (_) {}
  }

  Future<String> queueTransaction({
    required String type,
    int? sourceCardId,
    int? destinationCardId,
    required double amount,
    required String currency,
    String? category,
    String? description,
    String? recipientName,
    String? recipientPhone,
    String? clientTxnId,
  }) async {
    final cid = clientTxnId ?? _uuid.v4();
    await db.upsertTransaction(LocalTransactionsCompanion.insert(
      clientTxnId: cid,
      type: type,
      sourceCardId: Value(sourceCardId),
      destinationCardId: Value(destinationCardId),
      amount: amount,
      currency: currency,
      category: Value(category),
      description: Value(description),
      recipientName: Value(recipientName),
      recipientPhone: Value(recipientPhone),
      status: 'PENDING_SYNC',
      txnDate: DateTime.now(),
      createdAt: DateTime.now(),
    ));

    if (type == 'INCOME' || type == 'DEPOSIT') {
      await db.applyProvisionalBalanceDelta(destinationCardId ?? sourceCardId!, amount);
    } else {
      await db.applyProvisionalBalanceDelta(sourceCardId!, -amount);
    }
    if (type == 'TRANSFER' && destinationCardId != null) {
      await db.applyProvisionalBalanceDelta(destinationCardId, amount);
    }

    unawaited(flushPending());
    return cid;
  }

  Future<void> _rollbackProvisional(String clientTxnId) async {
    final row = await (db.select(db.localTransactions)
      ..where((t) => t.clientTxnId.equals(clientTxnId)))
        .getSingleOrNull();
    if (row == null) return;

    if (row.type == 'INCOME' || row.type == 'DEPOSIT') {
      await db.applyProvisionalBalanceDelta(
          row.destinationCardId ?? row.sourceCardId!, -row.amount);
    } else {
      await db.applyProvisionalBalanceDelta(row.sourceCardId!, row.amount);
    }
    if (row.type == 'TRANSFER' && row.destinationCardId != null) {
      await db.applyProvisionalBalanceDelta(row.destinationCardId!, -row.amount);
    }
  }
}

final syncServiceProvider = FutureProvider<SyncService>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  final db = ref.read(appDatabaseProvider);
  final svc = SyncService(db, api);
  svc.start();
  ref.onDispose(svc.stop);
  return svc;
});