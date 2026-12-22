import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/sync/sync_service.dart';
import '../data/transaction_repository.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/transaction_model.dart';

class TransactionFilter {
  final int? walletId;
  final String? type;
  final DateTime? from;
  final DateTime? to;
  final String? search;

  const TransactionFilter({this.walletId, this.type, this.from, this.to, this.search});

  TransactionFilter copyWith({
    Object? walletId = _sentinel,
    Object? type = _sentinel,
    Object? from = _sentinel,
    Object? to = _sentinel,
    Object? search = _sentinel,
  }) {
    return TransactionFilter(
      walletId: identical(walletId, _sentinel) ? this.walletId : walletId as int?,
      type: identical(type, _sentinel) ? this.type : type as String?,
      from: identical(from, _sentinel) ? this.from : from as DateTime?,
      to: identical(to, _sentinel) ? this.to : to as DateTime?,
      search: identical(search, _sentinel) ? this.search : search as String?,
    );
  }
}

const _sentinel = Object();

final transactionFilterProvider =
StateProvider<TransactionFilter>((_) => const TransactionFilter());

final transactionsProvider = FutureProvider<List<TransactionItem>>((ref) async {
  final authState = ref.watch(authControllerProvider);
  if (authState is! AuthAuthenticated) {
    return const <TransactionItem>[];
  }

  final db = ref.read(appDatabaseProvider);
  List<TransactionItem> items;

  try {
    final repo = await ref.watch(transactionRepositoryProvider.future);
    final serverItems = await repo.list();

    await db.clearSyncedTransactions();
    for (final t in serverItems) {
      await db.upsertTransaction(LocalTransactionsCompanion(
        clientTxnId: Value(t.clientTxnId),
        serverId: Value(t.id),
        type: Value(t.type),
        sourceCardId: Value(t.sourceCardId),
        destinationCardId: Value(t.destinationCardId),
        amount: Value(t.amount),
        currency: Value(t.currency),
        category: Value(t.category),
        description: Value(t.description),
        recipientName: Value(t.recipientName),
        recipientPhone: Value(t.recipientPhone),
        status: const Value('SYNCED'),
        errorMessage: const Value(null),
        txnDate: Value(t.txnDate),
        createdAt: Value(t.txnDate),
      ));
    }

    final pendingRows = await db.pendingSync();
    final serverClientIds = serverItems.map((e) => e.clientTxnId).toSet();
    final pendingItems = pendingRows
        .where((p) => !serverClientIds.contains(p.clientTxnId))
        .map(_fromLocal)
        .toList();

    items = [...pendingItems, ...serverItems];
  } catch (e) {
    if (!isOfflineError(e)) rethrow;

    final localRows = await db.allTransactions();
    items = localRows.map(_fromLocal).toList();
  }

  final f = ref.watch(transactionFilterProvider);

  return items.where((t) {
    if (f.walletId != null &&
        t.sourceCardId != f.walletId &&
        t.destinationCardId != f.walletId) return false;
    if (f.type != null && t.type != f.type) return false;
    if (f.from != null &&
        t.txnDate.isBefore(DateTime(f.from!.year, f.from!.month, f.from!.day))) {
      return false;
    }
    if (f.to != null) {
      final toEnd = DateTime(f.to!.year, f.to!.month, f.to!.day, 23, 59, 59);
      if (t.txnDate.isAfter(toEnd)) return false;
    }
    if (f.search != null && f.search!.isNotEmpty) {
      final q = f.search!.toLowerCase();
      final hay =
      '${t.description ?? ''} ${t.category ?? ''} ${t.recipientName ?? ''} ${t.reference}'
          .toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return true;
  }).toList()
    ..sort((a, b) => b.txnDate.compareTo(a.txnDate));
});

TransactionItem _fromLocal(LocalTransaction lt) => TransactionItem(
  id: lt.serverId ?? -lt.clientTxnId.hashCode.abs(),
  userId: 0,
  reference: lt.serverId != null ? 'KHRX-${lt.serverId}' : 'OFFLINE',
  clientTxnId: lt.clientTxnId,
  type: lt.type,
  amount: lt.amount,
  currency: lt.currency,
  category: lt.category,
  description: lt.description,
  recipientName: lt.recipientName,
  recipientPhone: lt.recipientPhone,
  sourceCardId: lt.sourceCardId,
  destinationCardId: lt.destinationCardId,
  status: lt.status,
  txnDate: lt.txnDate,
);