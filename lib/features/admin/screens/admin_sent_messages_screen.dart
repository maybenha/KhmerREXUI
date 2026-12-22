import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../notifications/data/admin_messages_provider.dart';
import 'admin_users_screen.dart';
import '../../notifications/data/support_message_provider.dart';

class _MessageCategoryTemplate {
  final String category;
  final String purpose;
  final String template;

  const _MessageCategoryTemplate({
    required this.category,
    required this.purpose,
    required this.template,
  });
}

const List<_MessageCategoryTemplate> _kMessageCategories = [
  _MessageCategoryTemplate(
    category: 'Welcome',
    purpose: 'Welcome new users when they first use the app',
    template:
    'Welcome to KhmerREX! 🎉\n\n'
        'Thank you for joining KhmerREX. We\'re excited to have you with us! '
        'Start tracking your daily income and expenses, managing your wallets, '
        'and taking control of your financial journey.\n\n'
        'We\'re here to help you manage your money smarter.',
  ),
  _MessageCategoryTemplate(
    category: 'Announcement',
    purpose: 'General information from Admin',
    template:
    'Hello from KhmerREX! 📢\n\n'
        'We have an important update to share with our community. '
        'Please check your account and stay tuned for the latest news and improvements in the app.\n\n'
        'Thank you for being part of KhmerREX!',
  ),
  _MessageCategoryTemplate(
    category: 'System Update',
    purpose: 'Notify users about new features or updates',
    template:
    'KhmerREX System Update 🚀\n\n'
        'We\'ve rolled out new features and performance improvements to make tracking '
        'your finances faster and easier. Update to the latest version to enjoy the newest enhancements.\n\n'
        'Happy budgeting with KhmerREX!',
  ),
  _MessageCategoryTemplate(
    category: 'Important Notice',
    purpose: 'Important information requiring attention',
    template:
    'Important Notice ⚠️\n\n'
        'Please review your account details and recent wallet activity to ensure everything '
        'is accurate and up to date. If you notice anything unusual, please contact our support team.\n\n'
        'Thank you for your prompt attention.',
  ),
  _MessageCategoryTemplate(
    category: 'Reminder',
    purpose: 'Remind users about specific activities',
    template:
    'Friendly Reminder ⏰\n\n'
        'Don\'t forget to log your daily income and expenses in KhmerREX today! '
        'Keeping your records up to date helps you stay on track with your budgets and saving goals.\n\n'
        'Keep up the great financial habits!',
  ),
  _MessageCategoryTemplate(
    category: 'Promotion',
    purpose: 'Special offers or promotional messages',
    template:
    'Special Offer from KhmerREX 🎁\n\n'
        'Check out our latest tips, offers, and featured video content on your Home screen '
        'to discover smarter ways to save and grow your money!\n\n'
        'Don\'t miss out!',
  ),
  _MessageCategoryTemplate(
    category: 'Account Notification',
    purpose: 'Account registration, verification, or status updates',
    template:
    'Account Notification ✅\n\n'
        'Your KhmerREX account status and profile details have been updated. '
        'You can view your account information anytime in the Account section.\n\n'
        'Thank you for using KhmerREX.',
  ),
  _MessageCategoryTemplate(
    category: 'Security Alert',
    purpose: 'Password changes or suspicious login alerts',
    template:
    'Security Alert 🔒\n\n'
        'For your safety, please keep your password private and never share your login details with anyone. '
        'If you recently changed your password or noticed unfamiliar login activity, please review your account immediately.\n\n'
        'Stay safe with KhmerREX.',
  ),
  _MessageCategoryTemplate(
    category: 'Appreciation',
    purpose: 'Thank users for using the application',
    template:
    'Thank You for Using KhmerREX! 💚\n\n'
        'We truly appreciate your trust and support. Your feedback helps us keep improving KhmerREX '
        'to better support your personal finance and saving goals.\n\n'
        'Thank you for growing with us!',
  ),
  _MessageCategoryTemplate(
    category: 'Maintenance',
    purpose: 'Inform users about scheduled maintenance',
    template:
    'Scheduled Maintenance Notice 🛠️\n\n'
        'KhmerREX will undergo scheduled system maintenance to improve service reliability and speed. '
        'Some features may be temporarily unavailable during this window.\n\n'
        'We apologize for any inconvenience and appreciate your patience.',
  ),
];

class AdminSentMessagesScreen extends ConsumerStatefulWidget {
  const AdminSentMessagesScreen({super.key});

  @override
  ConsumerState<AdminSentMessagesScreen> createState() =>
      _AdminSentMessagesScreenState();
}

class _AdminSentMessagesScreenState
    extends ConsumerState<AdminSentMessagesScreen>
    with WidgetsBindingObserver {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  Timer? _autoRefreshTimer;


  Future<void> _showReplyDialog(SupportMessageItem m) async {
    final replyCtrl = TextEditingController(
      text: m.adminReply ??
          'Your request has been reviewed and your password has been reset. Please login with your new password.',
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
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: replyCtrl,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: _msgInputDecoration('Write reply...'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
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
                } catch (e) {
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    Future.microtask(() {
      if (mounted) {
        ref.invalidate(adminSentMessagesProvider);
      }
    });

    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        ref.invalidate(adminSentMessagesProvider);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.invalidate(adminSentMessagesProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminSentMessagesProvider);
    ref.watch(adminUsersProvider);

    return Scaffold(
      backgroundColor: _darkGreen,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Messages to Users',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _buttonGreen.withOpacity(0.28),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withOpacity(0.55),
                  width: 1,
                ),
              ),
              child: const Text(
                'LIVE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'New Message',
            icon: const Icon(Icons.add_comment_outlined, color: Colors.white),
            onPressed: () => _showSendMessageDialog(context),
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => ref.invalidate(adminSentMessagesProvider),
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
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _showSendMessageDialog(context),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text(
                        'Send New Message to User',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _buttonGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(
                            color: Colors.white,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: async.when(
                    skipLoadingOnReload: true,
                    loading: () => const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                    error: (e, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Failed to load sent messages: $e',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () =>
                                  ref.invalidate(adminSentMessagesProvider),
                              icon: const Icon(Icons.refresh, color: Colors.white),
                              label: const Text(
                                'Retry',
                                style: TextStyle(color: Colors.white),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: _buttonGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (messages) {
                      if (messages.isEmpty) {
                        return RefreshIndicator(
                          color: _darkGreen,
                          onRefresh: () async {
                            ref.invalidate(adminSentMessagesProvider);
                            await ref.read(adminSentMessagesProvider.future);
                          },
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height:
                                MediaQuery.of(context).size.height * 0.55,
                                child: Center(
                                  child: Container(
                                    margin: const EdgeInsets.all(24),
                                    padding: const EdgeInsets.all(28),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [_gradientStart, _gradientEnd],
                                      ),
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.8),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.outgoing_mail,
                                          size: 54,
                                          color: Colors.white.withOpacity(0.75),
                                        ),
                                        const SizedBox(height: 14),
                                        const Text(
                                          'No messages sent yet',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Messages you send to specific users or all users will appear here.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.7),
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return RefreshIndicator(
                        color: _darkGreen,
                        onRefresh: () async {
                          ref.invalidate(adminSentMessagesProvider);
                          await ref.read(adminSentMessagesProvider.future);
                        },
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                          itemCount: messages.length,
                          separatorBuilder: (_, __) =>
                          const SizedBox(height: 12),
                          itemBuilder: (_, i) =>
                              _buildSentMessageCard(messages[i]),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSentMessageCard(AdminDirectMessage m) {
    final isBroadcast = m.targetUsername.toUpperCase() == 'ALL';
    final recipientLabel =
    isBroadcast ? 'All Users' : '@${m.targetUsername}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.85),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _buttonGreen.withOpacity(0.25),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'From ${m.senderName} · ${DateFormat('dd MMM yyyy, HH:mm').format(m.sentAt)}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isBroadcast
                      ? _buttonGreen.withOpacity(0.32)
                      : Colors.black.withOpacity(0.28),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.75),
                    width: 1,
                  ),
                ),
                child: Text(
                  'To: $recipientLabel',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
              ),
            ),
            child: Text(
              m.body,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSendMessageDialog(BuildContext context) async {
    final users = (ref.read(adminUsersProvider).valueOrNull ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((u) => (u['username'] ?? '').toString().trim().isNotEmpty)
        .toList();

    String selectedTarget = 'ALL';
    String selectedDisplay = 'All Users';
    _MessageCategoryTemplate selectedCat = _kMessageCategories.first;
    final bodyCtrl = TextEditingController(text: selectedCat.template);
    bool sending = false;

    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 18),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_gradientStart, _gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.85),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.4),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Message to User Account',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // SEARCHABLE RECIPIENT SELECTOR
                        const Text(
                          'Recipient',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () async {
                            final picked = await _showSearchRecipientPicker(
                              context,
                              users: users,
                              currentTarget: selectedTarget,
                            );
                            if (picked != null) {
                              setDialogState(() {
                                selectedTarget = picked.$1;
                                selectedDisplay = picked.$2;
                              });
                            }
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.4),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.person_search_rounded,
                                  color: Colors.white70,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    selectedDisplay,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_drop_down,
                                  color: Colors.white70,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // SUBJECT / CATEGORY DROPDOWN
                        const Text(
                          'Subject / Category',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<_MessageCategoryTemplate>(
                          value: selectedCat,
                          isExpanded: true,
                          dropdownColor: _darkGreen,
                          style: const TextStyle(color: Colors.white),
                          decoration: _msgInputDecoration('Select Category'),
                          selectedItemBuilder: (context) => _kMessageCategories
                              .map(
                                (c) => Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                c.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                              .toList(),
                          items: _kMessageCategories
                              .map(
                                (c) => DropdownMenuItem(
                              value: c,
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    c.category,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    c.purpose,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.7),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setDialogState(() {
                              selectedCat = v;
                              bodyCtrl.text = v.template;
                            });
                          },
                        ),
                        const SizedBox(height: 14),

                        // EDITABLE AUTO-LOADED MESSAGE BODY
                        const Text(
                          'Message (Auto-loaded · Editable)',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: bodyCtrl,
                          maxLines: 7,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                          decoration: _msgInputDecoration('Message'),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: () => Navigator.pop(dialogCtx),
                                style: TextButton.styleFrom(
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: BorderSide(
                                      color: Colors.white.withOpacity(0.45),
                                      width: 1.4,
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: sending
                                    ? null
                                    : () async {
                                  final title = selectedCat.category;
                                  final body = bodyCtrl.text.trim();
                                  if (body.isEmpty) return;
                                  setDialogState(() => sending = true);

                                  try {
                                    final repo = await ref.read(
                                      adminMessageRepositoryProvider
                                          .future,
                                    );
                                    await repo.sendMessage(
                                      targetUsername: selectedTarget,
                                      title: title,
                                      body: body,
                                    );
                                    ref.invalidate(
                                        adminSentMessagesProvider);
                                    ref.invalidate(
                                        userAdminMessagesProvider);

                                    if (dialogCtx.mounted) {
                                      Navigator.pop(dialogCtx);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          backgroundColor: _buttonGreen,
                                          content: Text(
                                            'Message sent to ${selectedTarget == 'ALL' ? 'All Users' : '@$selectedTarget'}',
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    setDialogState(() => sending = false);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          backgroundColor:
                                          Colors.red.shade700,
                                          content: Text(
                                            e.toString().replaceFirst(
                                                'Exception: ', ''),
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: sending
                                    ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                    : const Icon(Icons.send_rounded, size: 16),
                                label: const Text('Send'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: _buttonGreen,
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  side: const BorderSide(
                                    color: Colors.white,
                                    width: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<(String, String)?> _showSearchRecipientPicker(
      BuildContext context, {
        required List<Map<String, dynamic>> users,
        required String currentTarget,
      }) {
    final searchCtrl = TextEditingController();
    String query = '';

    return showDialog<(String, String)>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (pickerCtx) {
        return StatefulBuilder(
          builder: (ctx, setPickerState) {
            final q = query.trim().toLowerCase();
            final filteredUsers = users.where((u) {
              if (q.isEmpty) return true;
              final username = (u['username'] ?? '').toString().toLowerCase();
              final fullName = (u['fullName'] ?? '').toString().toLowerCase();
              return username.contains(q) || fullName.contains(q);
            }).toList();

            final showAllOption = q.isEmpty ||
                'all users'.contains(q) ||
                'all'.contains(q);

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.72,
                ),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_gradientStart, _gradientEnd],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.85),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.45),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Select Recipient',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(pickerCtx),
                          icon: const Icon(Icons.close, color: Colors.white70),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: searchCtrl,
                      autofocus: true,
                      style: const TextStyle(color: Colors.white),
                      onChanged: (v) => setPickerState(() => query = v),
                      decoration: InputDecoration(
                        prefixIcon:
                        const Icon(Icons.search, color: Colors.white70),
                        suffixIcon: query.isNotEmpty
                            ? IconButton(
                          icon: const Icon(Icons.clear,
                              color: Colors.white70, size: 18),
                          onPressed: () {
                            searchCtrl.clear();
                            setPickerState(() => query = '');
                          },
                        )
                            : null,
                        hintText: 'Search by name or @username...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        isDense: true,
                        filled: true,
                        fillColor: Colors.black.withOpacity(0.25),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                          BorderSide(color: Colors.white.withOpacity(0.4)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Colors.white,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          if (showAllOption)
                            _recipientTile(
                              title: 'All Users',
                              subtitle: 'Broadcast to every user account',
                              icon: Icons.groups_rounded,
                              isSelected: currentTarget == 'ALL',
                              onTap: () => Navigator.pop(
                                  pickerCtx, ('ALL', 'All Users')),
                            ),
                          for (final u in filteredUsers)
                            _recipientTile(
                              title: (u['fullName'] ?? '').toString().trim().isNotEmpty
                                  ? u['fullName'].toString().trim()
                                  : '@${u['username']}',
                              subtitle: '@${u['username']}',
                              icon: Icons.person_outline,
                              isSelected: currentTarget ==
                                  u['username'].toString().trim(),
                              onTap: () {
                                final uname = u['username'].toString().trim();
                                final fname = (u['fullName'] ?? '')
                                    .toString()
                                    .trim();
                                final label = fname.isNotEmpty
                                    ? '@$uname ($fname)'
                                    : '@$uname';
                                Navigator.pop(pickerCtx, (uname, label));
                              },
                            ),
                          if (!showAllOption && filteredUsers.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: Text(
                                  'No matching users found',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.65),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _recipientTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _buttonGreen.withOpacity(0.32)
              : Colors.black.withOpacity(0.22),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? Colors.white
                : Colors.white.withOpacity(0.28),
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }

  InputDecoration _msgInputDecoration(String label) {
    return InputDecoration(
      hintText: label,
      hintStyle: const TextStyle(color: Colors.white54),
      filled: true,
      fillColor: Colors.black.withOpacity(0.25),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.white, width: 1.5),
      ),
    );
  }
}