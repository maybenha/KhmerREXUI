import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/sync/sync_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/wallet_repository.dart';
import '../models/wallet_model.dart';


/// `null` means use the main card's native currency; `'USD'` or `'KHR'` overrides the Home view.
final homeDisplayCurrencyProvider = StateProvider<String?>((ref) {
  ref.watch(authControllerProvider);
  return null;
});

final walletsProvider = FutureProvider<List<Wallet>>((ref) async {
  final authState = ref.watch(authControllerProvider);
  if (authState is! AuthAuthenticated) return const <Wallet>[];

  final db = ref.read(appDatabaseProvider);

  try {
    final syncSvc = await ref.read(syncServiceProvider.future);
    await syncSvc.flushPending();

    final repo = await ref.watch(walletRepositoryProvider.future);
    final cards = await repo.list();

    if (cards.isEmpty) {
      await db.delete(db.localWallets).go();
      return const <Wallet>[];
    }

    final w = cards.first;

    final pending = await db.pendingSync();
    double pendingDelta = 0.0;
    for (final p in pending) {
      if (p.type == 'INCOME' || p.type == 'DEPOSIT') {
        if ((p.destinationCardId ?? p.sourceCardId) == w.id) pendingDelta += p.amount;
      } else {
        if (p.sourceCardId == w.id) pendingDelta -= p.amount;
        if (p.type == 'TRANSFER' && p.destinationCardId == w.id) pendingDelta += p.amount;
      }
    }

    await db.delete(db.localWallets).go();
    await db.upsertWallet(
      LocalWalletsCompanion(
        id: Value(w.id),
        userId: Value(w.userId),
        name: Value(w.name),
        cardNumber: Value(w.cardNumber),
        cardType: Value(w.cardType),
        currency: Value(w.currency),
        gradientTheme: Value(w.gradientTheme),
        serverBalance: Value(w.balance),
        provisionalBalance: Value(w.balance + pendingDelta),
        qrToken: Value(w.qrToken),
        updatedAt: Value(DateTime.now()),
      ),
    );

    return [
      Wallet(
        id: w.id,
        userId: w.userId,
        name: w.name,
        cardNumber: w.cardNumber,
        description: w.description,
        cardType: w.cardType,
        balance: w.balance,
        currency: w.currency,
        gradientTheme: w.gradientTheme,
        status: w.status,
        qrToken: w.qrToken,
        provisionalBalance: pendingDelta != 0 ? w.balance + pendingDelta : null,
      ),
    ];
  } catch (e) {
    if (!isOfflineError(e)) rethrow;

    final cached = await db.allWallets();
    return cached
        .map((lw) => Wallet(
      id: lw.id,
      userId: lw.userId,
      name: lw.name,
      cardNumber: lw.cardNumber,
      cardType: lw.cardType,
      balance: lw.serverBalance,
      currency: lw.currency,
      gradientTheme: lw.gradientTheme,
      status: 'ACTIVE',
      qrToken: lw.qrToken,
      provisionalBalance: lw.provisionalBalance,
    ))
        .toList();
  }
});

final mainCardProvider = FutureProvider<Wallet?>((ref) async {
  final cards = await ref.watch(walletsProvider.future);
  return cards.isEmpty ? null : cards.first;
});

final mainTabIndexProvider = StateProvider<int>((ref) => 0);

final homeBalanceVisibleProvider = StateProvider<bool>((ref) {
  ref.watch(authControllerProvider);
  return false;
});