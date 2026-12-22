import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/translation_provider.dart';
import '../data/support_message_provider.dart';

class MessageToAdminScreen extends ConsumerStatefulWidget {
  final String? initialSubject;
  final String? initialBody;

  const MessageToAdminScreen({
    super.key,
    this.initialSubject,
    this.initialBody,
  });

  @override
  ConsumerState<MessageToAdminScreen> createState() =>
      _MessageToAdminScreenState();
}

class _MessageToAdminScreenState extends ConsumerState<MessageToAdminScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  static const List<String> _subjects = [
    'Urgent Password Reset Request',
    'Account Support',
    'Wallet / Transaction Help',
    'General Inquiry',
  ];

  late String _selectedSubject;
  late final TextEditingController _bodyCtrl;
  bool _sending = false;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  String get _dateLocale =>
      ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';

  @override
  void initState() {
    super.initState();
    _selectedSubject = widget.initialSubject != null &&
        _subjects.contains(widget.initialSubject)
        ? widget.initialSubject!
        : _subjects.first;
    _bodyCtrl = TextEditingController(text: widget.initialBody ?? '');
  }

  @override
  void dispose() {
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _bodyCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TrText('Please enter a message for Admin'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _sending = true);

    try {
      final repo = await ref.read(supportMessageRepositoryProvider.future);
      await repo.sendToAdmin(subject: _selectedSubject, body: text);
      ref.invalidate(userSupportMessagesProvider);
      ref.invalidate(adminInboxMessagesProvider);
      _bodyCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const TrText('Message sent to Admin!'),
          backgroundColor: _buttonGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(userSupportMessagesProvider);

    return Scaffold(
      backgroundColor: _darkGreen,
      appBar: AppBar(
        backgroundColor: _darkGreen,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const TrText(
          'Message to Admin',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => ref.invalidate(userSupportMessagesProvider),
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
          RefreshIndicator(
            color: _darkGreen,
            onRefresh: () async => ref.invalidate(userSupportMessagesProvider),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              children: [
                // Compose Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_gradientStart, _gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.8), width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const TrText(
                        'Contact System Administrator',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TrText(
                        'Need a fast password reset or account help? Send a message directly to Admin.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.75),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: _selectedSubject,
                        isExpanded: true,
                        dropdownColor: _darkGreen,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDeco(_tr('Subject')),
                        items: _subjects
                            .map((s) => DropdownMenuItem(
                          value: s,
                          child: TrText(s,
                              style:
                              const TextStyle(color: Colors.white)),
                        ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedSubject = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _bodyCtrl,
                        maxLines: 5,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 13.5, height: 1.4),
                        decoration: _inputDeco(
                            _tr('Write your message to Admin...')),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _sending ? null : _send,
                        icon: _sending
                            ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                            : const Icon(Icons.send_rounded, size: 18),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: TrText(
                            _sending ? 'Sending...' : 'Send to Admin',
                            maxLines: 1,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: _buttonGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side:
                            const BorderSide(color: Colors.white, width: 1.3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // History Title
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: TrText(
                    'My Messages to Admin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                messagesAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                  error: (e, _) => Text('${_tr('Failed')}: $e',
                      style: const TextStyle(color: Colors.white)),
                  data: (list) {
                    if (list.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(18),
                          border:
                          Border.all(color: Colors.white.withOpacity(0.25)),
                        ),
                        child: TrText(
                          'No messages sent to Admin yet.',
                          textAlign: TextAlign.center,
                          style:
                          TextStyle(color: Colors.white.withOpacity(0.7)),
                        ),
                      );
                    }

                    return Column(
                      children: list
                          .map((m) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildMessageCard(m),
                      ))
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageCard(SupportMessageItem m) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.7), width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TrText(
                  m.subject,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: m.isResolved
                      ? _buttonGreen.withOpacity(0.3)
                      : Colors.amber.shade800.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: m.isResolved ? _buttonGreen : Colors.amber.shade300,
                  ),
                ),
                child: TrText(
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
          const SizedBox(height: 4),
          Text(
            DateFormat('dd MMM yyyy, HH:mm', _dateLocale).format(m.createdAt),
            style:
            TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TrText(
              m.body,
              style: const TextStyle(
                  color: Colors.white, fontSize: 13.5, height: 1.4),
            ),
          ),
          if (m.adminReply != null && m.adminReply!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _buttonGreen.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _buttonGreen.withOpacity(0.6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TrText(
                    'Admin Reply:',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TrText(
                    m.adminReply!,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
      filled: true,
      fillColor: Colors.black.withOpacity(0.24),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.38)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _buttonGreen, width: 1.8),
      ),
    );
  }
}