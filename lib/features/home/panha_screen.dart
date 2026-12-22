import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../notifications/screens/message_to_admin_screen.dart';
import 'panha_chat_provider.dart';

class PanhaScreen extends ConsumerStatefulWidget {
  const PanhaScreen({super.key});

  @override
  ConsumerState<PanhaScreen> createState() => _PanhaScreenState();
}

class _PanhaScreenState extends ConsumerState<PanhaScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  final List<PanhaMessageView> _messages = [];
  int? _conversationId;
  String _selectedLang = 'auto'; // auto | en | km
  bool _isTyping = false;

  static const List<String> _quickTopics = [
    'What is my current balance?',
    'Show my saving goals & budgets',
    'How to transfer by QR?',
    'How to set a Budget (USD/KHR)?',
    'How to return completed goal?',
    'How to change password?',
    'តើខ្ញុំមានសមតុល្យប៉ុន្មាន?',
    'របៀបផ្ទេរប្រាក់តាម QR (ខ្មែរ)',
  ];

  @override
  void initState() {
    super.initState();
    _addWelcomeMessage();
  }

  void _addWelcomeMessage() {
    _messages
      ..clear()
      ..add(
        PanhaMessageView(
          id: 0,
          fromBot: true,
          text: 'Hello! I\'m Panha (បញ្ញា), your KhmerREX AI assistant powered by Ollama.\n\n'
              'I know both all KhmerREX features (Main Card, QR transfers, Budgets, Saving Goals, Analytics, Password 30-day policy, Offline sync) AND your live account balance, goals, budgets, and recent transactions in English or ភាសាខ្មែរ!',
          time: DateTime.now(),
        ),
      );
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 140,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _ask(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isTyping) return;

    _inputCtrl.clear();
    setState(() {
      _messages.add(
        PanhaMessageView(
          id: -DateTime.now().millisecondsSinceEpoch,
          fromBot: false,
          text: text,
          time: DateTime.now(),
        ),
      );
      _isTyping = true;
    });
    _scrollToBottom();

    try {
      final repo = await ref.read(panhaChatRepositoryProvider.future);
      final reply = await repo.sendMessage(
        conversationId: _conversationId,
        message: text,
        language: _selectedLang,
      );

      _conversationId = reply.conversationId;
      ref.invalidate(panhaConversationsProvider);

      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
          PanhaMessageView(
            id: reply.messageId,
            fromBot: true,
            text: reply.answer,
            sources: reply.sources,
            escalationRequired: reply.escalationRequired,
            time: reply.createdAt,
          ),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
          PanhaMessageView(
            id: -DateTime.now().millisecondsSinceEpoch,
            fromBot: true,
            text:
            'Sorry, I could not reach the server right now.\nError: ${e.toString().replaceFirst('Exception: ', '')}',
            escalationRequired: true,
            time: DateTime.now(),
          ),
        );
      });
    }
    _scrollToBottom();
  }

  Future<void> _loadConversation(int conversationId) async {
    try {
      final repo = await ref.read(panhaChatRepositoryProvider.future);
      final loaded = await repo.getMessages(conversationId);
      if (!mounted) return;
      setState(() {
        _conversationId = conversationId;
        _messages
          ..clear()
          ..addAll(loaded);
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load chat: $e')),
      );
    }
  }

  void _startNewChat() {
    setState(() {
      _conversationId = null;
      _addWelcomeMessage();
    });
  }

  Future<void> _showHistorySheet() async {
    ref.invalidate(panhaConversationsProvider);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => Consumer(
        builder: (ctx, modalRef, _) {
          final asyncConvs = modalRef.watch(panhaConversationsProvider);
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7,
            ),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_gradientStart, _gradientEnd],
              ),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(
                  color: Colors.white.withOpacity(0.8), width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Chat History',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _startNewChat();
                      },
                      icon: const Icon(Icons.add, color: Colors.white, size: 18),
                      label: const Text('New Chat',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: asyncConvs.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                    error: (e, _) => Text('Failed: $e',
                        style: const TextStyle(color: Colors.white)),
                    data: (convs) {
                      if (convs.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            'No saved conversations yet.',
                            style:
                            TextStyle(color: Colors.white.withOpacity(0.7)),
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: convs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final c = convs[i];
                          final isActive = c.id == _conversationId;
                          return ListTile(
                            tileColor: isActive
                                ? _buttonGreen.withOpacity(0.25)
                                : Colors.black.withOpacity(0.22),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isActive
                                    ? _buttonGreen
                                    : Colors.white.withOpacity(0.25),
                              ),
                            ),
                            title: Text(
                              c.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              DateFormat('dd MMM yyyy · HH:mm')
                                  .format(c.updatedAt),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.65),
                                fontSize: 11.5,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.white60, size: 20),
                              onPressed: () async {
                                final repo = await ref
                                    .read(panhaChatRepositoryProvider.future);
                                await repo.archiveConversation(c.id);
                                modalRef.invalidate(panhaConversationsProvider);
                                if (_conversationId == c.id) _startNewChat();
                              },
                            ),
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _loadConversation(c.id);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _sendFeedback(int index, bool helpful) async {
    final msg = _messages[index];
    if (msg.id <= 0) return;
    setState(() {
      _messages[index] = msg.copyWith(helpfulFeedback: helpful);
    });
    try {
      final repo = await ref.read(panhaChatRepositoryProvider.future);
      await repo.submitFeedback(messageId: msg.id, helpful: helpful);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _buttonGreen, width: 1.8),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/KhmerREX.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.smart_toy_rounded,
                      color: Colors.white,
                      size: 22),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Panha AI',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17),
                  ),
                  Text(
                    'Ollama RAG · Live Account Assistant',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Language selector
          PopupMenuButton<String>(
            tooltip: 'Language',
            color: _darkGreen,
            initialValue: _selectedLang,
            onSelected: (v) => setState(() => _selectedLang = v),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.28),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.4)),
              ),
              child: Text(
                _selectedLang == 'km'
                    ? 'ខ្មែរ'
                    : _selectedLang == 'en'
                    ? 'EN'
                    : 'AUTO',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'auto',
                  child: Text('Auto Detect',
                      style: TextStyle(color: Colors.white))),
              PopupMenuItem(
                  value: 'en',
                  child:
                  Text('English', style: TextStyle(color: Colors.white))),
              PopupMenuItem(
                  value: 'km',
                  child:
                  Text('ភាសាខ្មែរ', style: TextStyle(color: Colors.white))),
            ],
          ),
          IconButton(
            tooltip: 'Chat History',
            icon: const Icon(Icons.history_rounded, color: Colors.white),
            onPressed: _showHistorySheet,
          ),
          IconButton(
            tooltip: 'New Chat',
            icon: const Icon(Icons.add_comment_outlined, color: Colors.white),
            onPressed: _startNewChat,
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
                  _darkGreen.withOpacity(0.92),
                  _darkGreen.withOpacity(0.80),
                  _lightGreen.withOpacity(0.45),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Quick Topics Bar
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    itemCount: _quickTopics.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final topic = _quickTopics[i];
                      return ActionChip(
                        label: Text(
                          topic,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500),
                        ),
                        backgroundColor: _gradientStart.withOpacity(0.95),
                        side: BorderSide(color: Colors.white.withOpacity(0.45)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                        onPressed: () => _ask(topic),
                      );
                    },
                  ),
                ),

                // Chat Messages
                Expanded(
                  child: ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    itemCount: _messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (_isTyping && i == _messages.length) {
                        return _buildTypingBubble();
                      }
                      return _buildBubble(i, _messages[i]);
                    },
                  ),
                ),

                // Input Bar + Disclaimer
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [_gradientStart, _gradientEnd]),
                    border: Border(
                        top: BorderSide(color: Colors.white.withOpacity(0.25))),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _inputCtrl,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 14),
                              textInputAction: TextInputAction.send,
                              onSubmitted: _ask,
                              decoration: InputDecoration(
                                hintText:
                                'Ask Panha in English or ភាសាខ្មែរ...',
                                hintStyle: TextStyle(
                                    color: Colors.white.withOpacity(0.55),
                                    fontSize: 13),
                                filled: true,
                                fillColor: Colors.black.withOpacity(0.25),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                      color: Colors.white.withOpacity(0.35)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                      color: _buttonGreen, width: 1.8),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap:
                            _isTyping ? null : () => _ask(_inputCtrl.text),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _isTyping
                                    ? _buttonGreen.withOpacity(0.45)
                                    : _buttonGreen,
                                shape: BoxShape.circle,
                                border:
                                Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: const Icon(Icons.send_rounded,
                                  color: Colors.white, size: 22),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'AI responses are read-only. Never share your PIN or password.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.55),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, right: 48),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _buttonGreen, width: 1.5),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/KhmerREX.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                    Icons.smart_toy_rounded,
                    color: Colors.white,
                    size: 18),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_gradientStart, _gradientEnd]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.55)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: _buttonGreen),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Panha is thinking...',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(int index, PanhaMessageView m) {
    if (m.fromBot) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14, right: 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _buttonGreen, width: 1.5),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/KhmerREX.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.smart_toy_rounded,
                      color: Colors.white,
                      size: 18),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_gradientStart, _gradientEnd],
                  ),
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                    topLeft: Radius.circular(6),
                  ),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.65), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.text,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 13.5, height: 1.45),
                    ),
                    if (m.sources.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: m.sources
                            .map((s) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.24),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.25)),
                          ),
                          child: Text(
                            s,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 10.5,
                            ),
                          ),
                        ))
                            .toList(),
                      ),
                    ],
                    if (m.escalationRequired) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MessageToAdminScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.support_agent_rounded,
                            color: Colors.white, size: 16),
                        label: const Text(
                          'Contact Admin Support',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: _buttonGreen.withOpacity(0.8)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                    if (m.id > 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            DateFormat('HH:mm').format(m.time),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.55),
                              fontSize: 10.5,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Copy',
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            icon: const Icon(Icons.copy_rounded,
                                color: Colors.white60, size: 15),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: m.text));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Copied to clipboard'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            tooltip: 'Helpful',
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            icon: Icon(
                              Icons.thumb_up_alt_outlined,
                              color: m.helpfulFeedback == true
                                  ? _buttonGreen
                                  : Colors.white60,
                              size: 15,
                            ),
                            onPressed: () => _sendFeedback(index, true),
                          ),
                          IconButton(
                            tooltip: 'Not helpful',
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            icon: Icon(
                              Icons.thumb_down_alt_outlined,
                              color: m.helpfulFeedback == false
                                  ? Colors.redAccent
                                  : Colors.white60,
                              size: 15,
                            ),
                            onPressed: () => _sendFeedback(index, false),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14, left: 48),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _buttonGreen,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
              topRight: Radius.circular(20),
            ),
            border:
            Border.all(color: Colors.white.withOpacity(0.85), width: 1.2),
          ),
          child: Text(
            m.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ),
      ),
    );
  }
}