import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// FIX: hide Column to avoid conflict with Flutter's Column widget
import 'package:drift/drift.dart' hide Column;
import '../../../core/db/app_database.dart';
import '../../../core/sync/sync_service.dart';

final failedProvider = FutureProvider<List<LocalTransaction>>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.localTransactions)
    ..where((t) => t.status.equals('SYNC_FAILED')))
      .get();
});

class SyncFailedScreen extends ConsumerWidget {
  const SyncFailedScreen({super.key});

  // Brand Colors
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(failedProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Failed Syncs',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // BACKGROUND IMAGE
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: _darkGreen),
          ),
          // GRADIENT OVERLAY
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _darkGreen.withOpacity(0.90),
                  _darkGreen.withOpacity(0.75),
                  _lightGreen.withOpacity(0.45),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),

          SafeArea(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
              error: (e, _) => Center(
                child: Text('Failed: $e', style: const TextStyle(color: Colors.white)),
              ),
              data: (rows) {
                if (rows.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.15),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.5),
                          ),
                          child: const Icon(Icons.check_circle_outline, size: 60, color: Colors.greenAccent),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'All synced up!',
                          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No failed transactions found.',
                          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 40),
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _buildCard(context, ref, rows[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, WidgetRef ref, LocalTransaction r) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade300.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.red.shade300.withOpacity(0.3), width: 1),
                ),
                child: Icon(Icons.sync_problem, color: Colors.red.shade300, size: 22),
              ),
              const SizedBox(width: 14),

              // Title & Amount
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.type.replaceAll('_', ' '),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r.amount.toStringAsFixed(2)} ${r.currency}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // Refresh Action
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: () async {
                  final db = ref.read(appDatabaseProvider);
                  await (db.update(db.localTransactions)
                    ..where((t) => t.clientTxnId.equals(r.clientTxnId)))
                      .write(const LocalTransactionsCompanion(
                    status: Value('PENDING_SYNC'),
                    errorMessage: Value(null),
                  ));
                  final svc = await ref.read(syncServiceProvider.future);
                  await svc.flushPending();
                  ref.invalidate(failedProvider);
                },
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.white.withOpacity(0.3), width: 1),
                  ),
                ),
              ),
            ],
          ),

          // Error Message
          if (r.errorMessage != null && r.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withOpacity(0.3), width: 1),
              ),
              child: Text(
                r.errorMessage!,
                style: TextStyle(color: Colors.red.shade300, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }
}