import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'sync_service.dart';

final pendingCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.localTransactions)
      .watch()
      .map((rows) => rows.where((r) => r.status != 'SYNCED').length);
});

class SyncBanner extends ConsumerWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingCountProvider).valueOrNull ?? 0;
    if (pending == 0) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: Colors.amber.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.cloud_upload_outlined, size: 16),
          const SizedBox(width: 6),
          Text('$pending pending sync',
              style: const TextStyle(fontSize: 12)),
          const Spacer(),
          TextButton(
            onPressed: () async {
              final svc = await ref.read(syncServiceProvider.future);
              await svc.flushPending();
            },
            child: const Text('Retry', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}