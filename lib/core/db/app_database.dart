import 'package:drift/drift.dart';
import 'db_connection.dart';

part 'app_database.g.dart';

class LocalWallets extends Table {
  IntColumn get id => integer()();
  IntColumn get userId => integer()();
  TextColumn get name => text()();
  TextColumn get cardNumber => text()();
  TextColumn get cardType => text()();
  TextColumn get currency => text()();
  TextColumn get gradientTheme => text()();
  RealColumn get serverBalance => real()();
  RealColumn get provisionalBalance => real()();
  TextColumn get qrToken => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalTransactions extends Table {
  TextColumn get clientTxnId => text()();
  IntColumn get serverId => integer().nullable()();
  TextColumn get type => text()();
  IntColumn get sourceCardId => integer().nullable()();
  IntColumn get destinationCardId => integer().nullable()();
  RealColumn get amount => real()();
  TextColumn get currency => text()();
  TextColumn get category => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get recipientName => text().nullable()();
  TextColumn get recipientPhone => text().nullable()();
  TextColumn get status => text()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get txnDate => dateTime()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {clientTxnId};
}

class SyncMetadata extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [LocalWallets, LocalTransactions, SyncMetadata])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.deleteTable('local_wallets');
        await m.deleteTable('local_transactions');
        await m.deleteTable('sync_metadata');
        await m.createAll();
      }
    },
  );

  // ---- Wallet helpers ----
  Future<List<LocalWallet>> allWallets() => select(localWallets).get();

  Future<void> upsertWallet(LocalWalletsCompanion c) =>
      into(localWallets).insertOnConflictUpdate(c);

  Future<LocalWallet?> walletById(int id) =>
      (select(localWallets)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> applyProvisionalBalanceDelta(int cardId, double delta) async {
    final w = await walletById(cardId);
    if (w == null) return;
    await (update(localWallets)..where((t) => t.id.equals(cardId))).write(
      LocalWalletsCompanion(provisionalBalance: Value(w.provisionalBalance + delta)),
    );
  }

  // ---- Transaction & sync helpers ----
  Future<List<LocalTransaction>> allTransactions() =>
      (select(localTransactions)..orderBy([(t) => OrderingTerm.desc(t.txnDate)])).get();

  Future<List<LocalTransaction>> pendingSync() =>
      (select(localTransactions)..where((t) => t.status.equals('PENDING_SYNC'))).get();

  Future<List<LocalTransaction>> failed() =>
      (select(localTransactions)..where((t) => t.status.equals('SYNC_FAILED'))).get();

  Future<void> upsertTransaction(LocalTransactionsCompanion c) =>
      into(localTransactions).insertOnConflictUpdate(c);

  Future<void> clearSyncedTransactions() =>
      (delete(localTransactions)..where((t) => t.status.equals('SYNCED'))).go();

  Future<void> markSynced(String clientTxnId, int serverId) =>
      (update(localTransactions)..where((t) => t.clientTxnId.equals(clientTxnId))).write(
        LocalTransactionsCompanion(
          status: const Value('SYNCED'),
          serverId: Value(serverId),
          errorMessage: const Value(null),
        ),
      );

  Future<void> markFailed(String clientTxnId, String reason) =>
      (update(localTransactions)..where((t) => t.clientTxnId.equals(clientTxnId))).write(
        LocalTransactionsCompanion(
          status: const Value('SYNC_FAILED'),
          errorMessage: Value(reason),
        ),
      );

  // ---- Meta ----
  Future<String?> getMeta(String key) async {
    final row =
    await (select(syncMetadata)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setMeta(String key, String value) =>
      into(syncMetadata).insertOnConflictUpdate(
        SyncMetadataCompanion.insert(key: key, value: value),
      );

  Future<void> clearAll() async {
    await delete(localTransactions).go();
    await delete(localWallets).go();
    await delete(syncMetadata).go();
  }
}