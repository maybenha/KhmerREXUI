import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../notifications/data/support_message_provider.dart';
import 'admin_reset_password_screen.dart';

class AdminInboxMessagesScreen extends ConsumerStatefulWidget {
  const AdminInboxMessagesScreen({super.key});

  @override
  ConsumerState<AdminInboxMessagesScreen> createState() =>
      _AdminInboxMessagesScreenState();
}

class _AdminInboxMessagesScreenState
    extends ConsumerState<AdminInboxMessagesScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  Timer? _autoRefreshTimer;
  String _statusFilter = 'ALL'; // 'ALL', 'PENDING', 'RESOLVED'

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.invalidate(adminInboxMessagesProvider);
    });
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) ref.invalidate(adminInboxMessagesProvider);
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminInboxMessagesProvider);

    return Scaffold(
      backgroundColor: _darkGreen,
      appBar: AppBar(
        backgroundColor: _darkGreen,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Message from User Account',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => ref.invalidate(adminInboxMessagesProvider),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: _darkGreen),
          ),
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
              ),
            ),
          ),
          async.when(
            skipLoadingOnReload: true,
            loading: () => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            error: (e, _) => Center(
              child: Text('Failed: $e',
                  style: const TextStyle(color: Colors.white)),
            ),
            data: (messages) {
              final pendingCount =
                  messages.where((m) => !m.isResolved).length;
              final resolvedCount =
                  messages.where((m) => m.isResolved).length;

              final filtered = switch (_statusFilter) {
                'PENDING' => messages.where((m) => !m.isResolved).toList(),
                'RESOLVED' => messages.where((m) => m.isResolved).toList(),
                _ => messages,
              };

              final emptyLabel = switch (_statusFilter) {
                'PENDING' => 'No pending messages.',
                'RESOLVED' => 'No resolved messages.',
                _ => 'No messages from users yet.',
              };

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.28),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.55),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          _filterButton(
                            value: 'ALL',
                            label: 'All (${messages.length})',
                            icon: Icons.all_inbox_rounded,
                          ),
                          const SizedBox(width: 6),
                          _filterButton(
                            value: 'PENDING',
                            label: 'Pending ($pendingCount)',
                            icon: Icons.pending_actions_rounded,
                            activeColor: Colors.amber.shade700,
                          ),
                          const SizedBox(width: 6),
                          _filterButton(
                            value: 'RESOLVED',
                            label: 'Resolved ($resolvedCount)',
                            icon: Icons.check_circle_outline_rounded,
                            activeColor: _buttonGreen,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? RefreshIndicator(
                      color: _darkGreen,
                      onRefresh: () async =>
                          ref.invalidate(adminInboxMessagesProvider),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height:
                            MediaQuery.of(context).size.height * 0.55,
                            child: Center(
                              child: Text(
                                emptyLabel,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.75),
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                        : RefreshIndicator(
                      color: _darkGreen,
                      onRefresh: () async =>
                          ref.invalidate(adminInboxMessagesProvider),
                      child: ListView.separated(
                        padding:
                        const EdgeInsets.fromLTRB(16, 10, 16, 36),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                        const SizedBox(height: 12),
                        itemBuilder: (_, i) => _buildCard(filtered[i]),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _filterButton({
    required String value,
    required String label,
    required IconData icon,
    Color? activeColor,
  }) {
    final selected = _statusFilter == value;
    final fillColor = activeColor ?? _buttonGreen;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _statusFilter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? fillColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border:
            selected ? Border.all(color: Colors.white, width: 1.1) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 15),
              const SizedBox(width: 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight:
                      selected ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(SupportMessageItem m) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.subject,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${m.fullName.isNotEmpty ? m.fullName : '@${m.username}'} (@${m.username}) · ${m.phoneNumber}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      DateFormat('dd MMM yyyy, HH:mm').format(m.createdAt),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: m.isResolved
                      ? _buttonGreen.withOpacity(0.28)
                      : Colors.amber.shade800.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: m.isResolved ? _buttonGreen : Colors.amber.shade300,
                  ),
                ),
                child: Text(
                  m.status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              m.body,
              style: const TextStyle(
                  color: Colors.white, fontSize: 13.5, height: 1.4),
            ),
          ),
          if (m.adminReply != null && m.adminReply!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _buttonGreen.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _buttonGreen.withOpacity(0.6)),
              ),
              child: Text(
                'Reply: ${m.adminReply}',
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminResetPasswordScreen(
                          preselectedUserId: m.userId),
                    ),
                  ),
                  icon: const Icon(Icons.lock_reset_rounded,
                      color: Colors.white, size: 17),
                  label: const Text(
                    'Reset Password',
                    style: TextStyle(color: Colors.white, fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.white.withOpacity(0.55)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _showReplyDialog(m),
                  icon: const Icon(Icons.reply_rounded, size: 17),
                  label: Text(
                    m.isResolved ? 'Update Reply' : 'Reply & Resolve',
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _buttonGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showReplyDialog(SupportMessageItem m) async {
    final replyCtrl = TextEditingController(
      text: m.adminReply ??
          'Your request has been reviewed and your password has been reset. Please sign in with your new password.',
    );
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: _gradientStart,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: Colors.white.withOpacity(0.8)),
          ),
          title: Text(
            'Reply to @${m.username}',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: replyCtrl,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Write reply...',
              hintStyle: const TextStyle(color: Colors.white54),
              filled: true,
              fillColor: Colors.black.withOpacity(0.25),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.4)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Colors.white, width: 1.5),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white70)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _buttonGreen),
              onPressed: saving
                  ? null
                  : () async {
                setDialogState(() => saving = true);
                try {
                  final repo = await ref
                      .read(supportMessageRepositoryProvider.future);
                  await repo.replyAsAdmin(
                    id: m.id,
                    adminReply: replyCtrl.text.trim(),
                    status: 'RESOLVED',
                  );
                  ref.invalidate(adminInboxMessagesProvider);
                  ref.invalidate(userSupportMessagesProvider);
                  if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                } catch (_) {
                  setDialogState(() => saving = false);
                }
              },
              child: const Text('Send Reply & Resolve',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}