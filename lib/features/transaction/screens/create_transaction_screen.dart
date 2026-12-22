import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/translation_provider.dart';
import '../data/transaction_repository.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_providers.dart';
import '../../wallet/models/wallet_model.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../wallet/screens/wallet_detail_screen.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/services/notification_voice_service.dart';
import '../../qr/data/qr_repository.dart';
import '../../qr/screens/my_qr_screen.dart';
import '../../qr/screens/qr_payment_screen.dart';
import '../../qr/screens/qr_scanner_screen.dart';
import '../../budget/data/budget_repository.dart';

enum TxKind { income, expense, transfer }

const double _txKhrPerUsd = 4000.0;
const double _maxDailyStandardUsd = 10000.0;

String _fmtTxMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

double _convertTxMoney(double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) return amount;
  if (from == 'KHR' && to == 'USD') return amount / _txKhrPerUsd;
  if (from == 'USD' && to == 'KHR') return amount * _txKhrPerUsd;
  return amount;
}

class CreateTransactionScreen extends ConsumerStatefulWidget {
  final TxKind kind;
  const CreateTransactionScreen({super.key, required this.kind});

  @override
  ConsumerState<CreateTransactionScreen> createState() =>
      _CreateTransactionScreenState();
}

class _CreateTransactionScreenState
    extends ConsumerState<CreateTransactionScreen> {
  final _amount = TextEditingController();
  final _desc = TextEditingController();
  final _recipient = TextEditingController();
  final _phone = TextEditingController();
  final _customCategoryCtrl = TextEditingController();

  int? _sourceId;
  String? _category;
  String? _inputCurrency; // 'USD' or 'KHR'

  bool _loading = false;
  bool _openingRecipient = false;
  final _uuid = const Uuid();

  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  static const String _otherValue = '__other__';
  static const String _otherLabel = 'Other';

  static const _expenseCategories = [
    'Food',
    'Coffee',
    'Transport',
    'Bills',
    'Shopping',
    'Health',
    'Education',
    'Entertainment',
    'Groceries',
    'Fuel',
  ];
  static const _incomeCategories = [
    'Salary',
    'Bonus',
    'Gift',
    'Refund',
    'Freelance',
    'Interest',
  ];

  static const _avatarColors = [
    Color(0xFF3898EC),
    Color(0xFFE75A4D),
    Color(0xFF6C1D45),
    Color(0xFFD65A00),
    Color(0xFFD5001C),
    Color(0xFF2E7D32),
  ];

  bool get _isOtherSelected => _category == _otherValue;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    _recipient.dispose();
    _phone.dispose();
    _customCategoryCtrl.dispose();
    super.dispose();
  }

  DateTime _toPhnomPenh(DateTime dt) =>
      dt.toUtc().add(const Duration(hours: 7));

  double _usedTodayUsd(List<TransactionItem> txns, String cardCur) {
    final ppNow = _toPhnomPenh(DateTime.now());
    final targetType = widget.kind == TxKind.income ? 'INCOME' : 'EXPENSE';

    double usedCardCur = 0.0;
    for (final t in txns) {
      if (t.type.toUpperCase() != targetType) continue;
      final ppTxn = _toPhnomPenh(t.txnDate);
      if (ppTxn.year == ppNow.year &&
          ppTxn.month == ppNow.month &&
          ppTxn.day == ppNow.day) {
        usedCardCur += t.amount;
      }
    }
    return _convertTxMoney(usedCardCur, cardCur, 'USD');
  }

  String _effectiveInputCurrency(Wallet sourceWallet) {
    final cur = (_inputCurrency ?? sourceWallet.currency).toUpperCase();
    return cur == 'KHR' ? 'KHR' : 'USD';
  }

  double _resolveCardAmount(double rawEntered, String inputCur, String cardCur) {
    if (inputCur == cardCur) return rawEntered;
    final converted = _convertTxMoney(rawEntered, inputCur, cardCur);
    if (cardCur == 'KHR') {
      return converted.roundToDouble();
    }
    return double.parse(converted.toStringAsFixed(2));
  }

  Widget _topSpanLabel(String text, {bool translate = true}) {
    final style = TextStyle(
      color: Colors.white.withOpacity(0.9),
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2, right: 2),
      child: translate ? TrText(text, style: style) : Text(text, style: style),
    );
  }

  Widget _gradientField({
    required Widget child,
    double radius = 14,
    Color borderColor = Colors.white,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _gradientStart.withOpacity(0.95),
            _gradientEnd.withOpacity(0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: child,
    );
  }

  InputDecoration _cleanDecoration(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
      prefixIcon: icon != null
          ? Icon(icon, color: Colors.white.withOpacity(0.75), size: 20)
          : null,
      filled: true,
      fillColor: Colors.transparent,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    );
  }

  Widget _warningBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade900.withOpacity(0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent.withOpacity(0.85)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
              color: Colors.red.shade200, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Colors.red.shade100,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final txns =
        ref.watch(transactionsProvider).valueOrNull ?? const <TransactionItem>[];

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: TrText(
          _title,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                Container(color: _darkGreen),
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
          SafeArea(
            child: walletsAsync.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(color: Colors.white)),
              error: (e, _) => Center(
                  child: Text('${_tr('Failed')}: $e',
                      style: const TextStyle(color: Colors.white))),
              data: (wallets) {
                if (wallets.isEmpty) {
                  return const Center(
                    child: TrText(
                      'Please create your main card first.',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  );
                }

                final sourceWallet =
                    wallets.where((w) => w.id == _sourceId).firstOrNull ??
                        wallets.first;
                _sourceId = sourceWallet.id;

                if (widget.kind == TxKind.transfer) {
                  return _buildTransferBody(context, sourceWallet, txns);
                }

                final cardCur = sourceWallet.currency.toUpperCase();
                final inputCur = _effectiveInputCurrency(sourceWallet);
                final rawEntered = double.tryParse(
                    _amount.text.trim().replaceAll(',', '')) ??
                    0.0;
                final convertedAmount =
                _resolveCardAmount(rawEntered, inputCur, cardCur);

                final usedTodayUsd = _usedTodayUsd(txns, cardCur);
                final remainingTodayUsd =
                math.max(0.0, _maxDailyStandardUsd - usedTodayUsd);
                final enteredUsd =
                _convertTxMoney(rawEntered, inputCur, 'USD');

                final bool isInsufficient = widget.kind == TxKind.expense &&
                    rawEntered > 0 &&
                    convertedAmount > sourceWallet.displayBalance + 0.0001;
                final bool isExceedsDailyLimit =
                    rawEntered > 0 && enteredUsd > remainingTodayUsd + 0.0001;
                final bool isTooSmall = rawEntered > 0 &&
                    ((cardCur == 'USD' && convertedAmount < 0.01) ||
                        convertedAmount <= 0);
                final bool hasError =
                    isInsufficient || isExceedsDailyLimit || isTooSmall;
                final bool canReview =
                    !_loading && rawEntered > 0 && !hasError;

                final remainingDisplay =
                _convertTxMoney(remainingTodayUsd, 'USD', inputCur);
                final dailyLimitDisplay =
                _convertTxMoney(_maxDailyStandardUsd, 'USD', inputCur);

                return SingleChildScrollView(
                  padding: const EdgeInsets.only(
                      left: 16, right: 16, top: 10, bottom: 40),
                  child: _buildGradientCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.3)),
                            ),
                            child: Icon(
                              widget.kind == TxKind.income
                                  ? Icons.arrow_downward_rounded
                                  : Icons.arrow_upward_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Daily Limit Indicator
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.22)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  '${_tr('Daily max')}: \$10,000',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.78),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    '${_tr('Left today')}: ${_fmtTxMoney(remainingDisplay, inputCur)}',
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: remainingTodayUsd <= 0
                                          ? Colors.red.shade200
                                          : _buttonGreen,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        _topSpanLabel(
                          widget.kind == TxKind.income
                              ? 'To Card'
                              : 'From Card',
                        ),
                        _buildWalletDropdown(
                          wallets,
                          sourceWallet,
                              (w) => setState(() => _sourceId = w?.id),
                        ),
                        const SizedBox(height: 14),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _topSpanLabel(
                                    '${_tr('Amount')} ($inputCur)',
                                    translate: false,
                                  ),
                                  _gradientField(
                                    borderColor: hasError
                                        ? Colors.redAccent
                                        : Colors.white,
                                    child: TextField(
                                      controller: _amount,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                            RegExp(r'^\d+\.?\d{0,2}')),
                                      ],
                                      style: TextStyle(
                                        color: hasError
                                            ? Colors.red.shade200
                                            : Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                      decoration: _cleanDecoration(
                                        inputCur == 'KHR'
                                            ? '${_tr('e.g.')} 40000'
                                            : '${_tr('e.g.')} 15.00',
                                        icon: Icons.payments_outlined,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _topSpanLabel('Currency'),
                                  _gradientField(
                                    child: DropdownButtonFormField<String>(
                                      value: inputCur,
                                      dropdownColor: _darkGreen,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      isExpanded: true,
                                      icon: const Icon(Icons.arrow_drop_down,
                                          color: Colors.white70),
                                      decoration:
                                      _cleanDecoration(_tr('Currency')),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'USD',
                                          child: Text('USD',
                                              overflow: TextOverflow.ellipsis),
                                        ),
                                        DropdownMenuItem(
                                          value: 'KHR',
                                          child: Text('KHR',
                                              overflow: TextOverflow.ellipsis),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() => _inputCurrency = v);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Responsive automatic conversion preview
                        if (inputCur != cardCur && rawEntered > 0) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.22),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${_tr('Converted')} ($cardCur):',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11.5),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      _fmtTxMoney(convertedAmount, cardCur),
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: hasError
                                            ? Colors.red.shade200
                                            : _buttonGreen,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (isInsufficient) ...[
                          const SizedBox(height: 10),
                          _warningBanner(
                            '${_tr('Insufficient balance. Available')}: ${_fmtTxMoney(sourceWallet.displayBalance, cardCur)}',
                          ),
                        ] else if (isExceedsDailyLimit) ...[
                          const SizedBox(height: 10),
                          _warningBanner(
                            '${_tr('Daily limit is')} ${_fmtTxMoney(dailyLimitDisplay, inputCur)}/${_tr('day')} (00:00–23:59 ${_tr('Phnom Penh')}). ${_tr('Remaining today')}: ${_fmtTxMoney(remainingDisplay, inputCur)}.',
                          ),
                        ] else if (isTooSmall) ...[
                          const SizedBox(height: 10),
                          _warningBanner(
                              _tr('Minimum 40 KHR (\$0.01) required.')),
                        ],
                        const SizedBox(height: 14),

                        _topSpanLabel('Category'),
                        _buildCategoryDropdown(),

                        if (_isOtherSelected) ...[
                          const SizedBox(height: 12),
                          _topSpanLabel('Custom Category'),
                          _buildTextField(
                            controller: _customCategoryCtrl,
                            label: _tr('Type your category…'),
                            icon: Icons.edit_outlined,
                          ),
                        ],
                        const SizedBox(height: 14),

                        _topSpanLabel('Description / Purpose'),
                        _buildTextField(
                          controller: _desc,
                          label: _tr('e.g. Lunch, monthly salary...'),
                          icon: Icons.description_outlined,
                        ),

                        if (widget.kind == TxKind.expense) ...[
                          const SizedBox(height: 14),
                          _topSpanLabel('Recipient Name (Optional)'),
                          _buildTextField(
                            controller: _recipient,
                            label: _tr('Recipient name'),
                            icon: Icons.person_outline,
                          ),
                          const SizedBox(height: 14),
                          _topSpanLabel('Recipient Phone (Optional)'),
                          _buildTextField(
                            controller: _phone,
                            label: _tr('Recipient phone'),
                            icon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                          ),
                        ],

                        const SizedBox(height: 26),

                        FilledButton(
                          onPressed:
                          canReview ? () => _confirm(sourceWallet) : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: _buttonGreen,
                            disabledBackgroundColor:
                            Colors.white.withOpacity(0.18),
                            disabledForegroundColor: Colors.white54,
                            padding: const EdgeInsets.symmetric(
                                vertical: 16, horizontal: 18),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30)),
                            side: BorderSide(
                                color: canReview
                                    ? Colors.white
                                    : Colors.white38,
                                width: 1.5),
                            elevation: canReview ? 5 : 0,
                            shadowColor: _darkGreen,
                          ),
                          child: _loading
                              ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white),
                          )
                              : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: TrText(
                              isInsufficient
                                  ? 'Insufficient Balance'
                                  : isExceedsDailyLimit
                                  ? 'Exceeds Daily Limit'
                                  : 'Review ${_title.toLowerCase()}',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: canReview
                                    ? Colors.white
                                    : Colors.white60,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    final list = widget.kind == TxKind.income
        ? _incomeCategories
        : _expenseCategories;

    return _gradientField(
      child: DropdownButtonFormField<String>(
        value: _category,
        isExpanded: true,
        decoration: _cleanDecoration(_tr('Select a category'),
            icon: Icons.category_outlined),
        dropdownColor: _darkGreen,
        iconEnabledColor: Colors.white70,
        style:
        const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        hint: TrText(
          'Select a category',
          style: TextStyle(color: Colors.white.withOpacity(0.55)),
        ),
        items: [
          ...list.map(
                (c) => DropdownMenuItem(value: c, child: TrText(c)),
          ),
          const DropdownMenuItem(
            value: _otherValue,
            child: TrText(
              _otherLabel,
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          ),
        ],
        onChanged: (v) {
          setState(() {
            _category = v;
            if (v != _otherValue) {
              _customCategoryCtrl.clear();
            }
          });
        },
      ),
    );
  }

  String? _resolvedCategory() {
    if (_isOtherSelected) {
      final typed = _customCategoryCtrl.text.trim();
      return typed.isEmpty ? null : typed;
    }
    return (_category != null && _category!.isNotEmpty) ? _category : null;
  }

  // --- TRANSFER MONEY SCREEN ---
  Widget _buildTransferBody(
      BuildContext context, Wallet mainCard, List<TransactionItem> txns) {
    final List<_RecentRecipient> recents = [];
    final seenCardIds = <int>{};
    for (final t in txns) {
      final destId = t.destinationCardId;
      if (destId != null &&
          destId != mainCard.id &&
          (t.type == 'PAYMENT' || t.type == 'TRANSFER') &&
          !seenCardIds.contains(destId)) {
        seenCardIds.add(destId);
        final displayName =
        (t.recipientName != null && t.recipientName!.trim().isNotEmpty)
            ? t.recipientName!.trim()
            : (t.description ?? 'Account #$destId');
        recents.add(_RecentRecipient(cardId: destId, name: displayName));
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildGradientCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withOpacity(0.35)),
                      ),
                      child: const Icon(Icons.qr_code_scanner,
                          color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const TrText(
                            'Transfer by QR',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          TrText(
                            "Scan or upload a friend's QR image to send Salary, Bonus, Gift, or Refund",
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.75),
                                fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(14),
                    border:
                    Border.all(color: Colors.white.withOpacity(0.25)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${_tr('Card')}: ${_tr(mainCard.name)} (${mainCard.currency})',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _fmtTxMoney(
                                mainCard.displayBalance, mainCard.currency),
                            maxLines: 1,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const QrScannerScreen()),
                  ),
                  icon: const Icon(Icons.qr_code_2, color: Colors.white),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TrText(
                      'Transfer by QR (Scan / Upload)',
                      maxLines: 1,
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _buttonGreen,
                    padding: const EdgeInsets.symmetric(
                        vertical: 15, horizontal: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    side: const BorderSide(color: Colors.white, width: 1.5),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => MyQrScreen(walletId: mainCard.id)),
                  ),
                  icon: const Icon(Icons.share, color: Colors.white, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TrText(
                      'My QR Code (Share with Friends)',
                      maxLines: 1,
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        vertical: 13, horizontal: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    side: BorderSide(
                        color: Colors.white.withOpacity(0.55), width: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: TrText(
              'Recent Transfers',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _gradientStart.withOpacity(0.92),
                  _gradientEnd.withOpacity(0.92),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                  color: Colors.white.withOpacity(0.55), width: 1.2),
            ),
            child: _openingRecipient
                ? const SizedBox(
              height: 96,
              child: Center(
                  child:
                  CircularProgressIndicator(color: Colors.white)),
            )
                : recents.isEmpty
                ? SizedBox(
              height: 84,
              child: Center(
                child: TrText(
                  'No recent transfer accounts yet.\nTransfer by QR once to save recipients here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 13),
                ),
              ),
            )
                : SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recents.length,
                separatorBuilder: (_, __) =>
                const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final r = recents[index];
                  final bg =
                  _avatarColors[index % _avatarColors.length];
                  return GestureDetector(
                    onTap: () => _openRecentRecipient(r),
                    child: SizedBox(
                      width: 74,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: bg,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black
                                      .withOpacity(0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _initials(r.name),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            r.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openRecentRecipient(_RecentRecipient r) async {
    setState(() => _openingRecipient = true);
    try {
      final qrRepo = await ref.read(qrRepositoryProvider.future);
      final info = await qrRepo.resolveByCardId(r.cardId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => QrPaymentScreen(info: info)),
      );
    } catch (e) {
      if (mounted) {
        _snack(e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _openingRecipient = false);
    }
  }

  String _initials(String name) {
    final parts =
    name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  String get _title => switch (widget.kind) {
    TxKind.income => 'Add Income',
    TxKind.expense => 'Add Expense',
    TxKind.transfer => 'Transfer Money',
  };

  Widget _buildGradientCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 25,
            offset: const Offset(0, 15),
          )
        ],
      ),
      child: child,
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return _gradientField(
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style:
        const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        decoration: _cleanDecoration(label, icon: icon),
      ),
    );
  }

  Widget _buildWalletDropdown(List<Wallet> wallets, Wallet? value,
      ValueChanged<Wallet?> onChanged) {
    return _gradientField(
      child: DropdownButtonFormField<Wallet>(
        value: value,
        isExpanded: true,
        decoration: _cleanDecoration(_tr('Card'), icon: Icons.wallet),
        dropdownColor: _darkGreen,
        iconEnabledColor: Colors.white70,
        style:
        const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        items: wallets
            .map((w) => DropdownMenuItem(
          value: w,
          child: Text(
            '${_tr(w.name)} · ${w.currency} (${_fmtTxMoney(w.displayBalance, w.currency)})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Future<void> _confirm(Wallet source) async {
    final cleaned = _amount.text.trim().replaceAll(',', '');
    final rawAmount = double.tryParse(cleaned);
    if (rawAmount == null || rawAmount <= 0) {
      return _snack('Enter a valid amount');
    }

    final cardCur = source.currency.toUpperCase();
    final inputCur = _effectiveInputCurrency(source);
    final convertedAmount = _resolveCardAmount(rawAmount, inputCur, cardCur);

    if (inputCur == 'KHR' && cardCur == 'USD' && convertedAmount < 0.01) {
      return _snack('Minimum 40 KHR (\$0.01) required');
    }

    if (widget.kind == TxKind.expense &&
        convertedAmount > source.displayBalance + 0.0001) {
      return _snack('Insufficient balance');
    }

    final effectiveCategory = _resolvedCategory();
    if (_isOtherSelected && effectiveCategory == null) {
      return _snack('Please type a category name');
    }

    final previewNewBalance = widget.kind == TxKind.income
        ? source.displayBalance + convertedAmount
        : source.displayBalance - convertedAmount;

    final rawNote = _desc.text.trim();
    final String? note = (inputCur != cardCur)
        ? (rawNote.isEmpty
        ? 'Converted from ${_fmtTxMoney(rawAmount, inputCur)}'
        : '$rawNote (${_fmtTxMoney(rawAmount, inputCur)})')
        : (rawNote.isEmpty ? null : rawNote);

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: _gradientStart,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Colors.white, width: 1.3),
        ),
        title: const TrText('Confirm', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _line('Type', _title),
            _line(widget.kind == TxKind.income ? 'To' : 'From', source.name),
            _line(
              'Amount',
              inputCur != cardCur
                  ? '${_fmtTxMoney(rawAmount, inputCur)} (≈ ${_fmtTxMoney(convertedAmount, cardCur)})'
                  : '${_fmtTxMoney(convertedAmount, cardCur)} ($cardCur)',
              translateValue: false,
            ),
            if (effectiveCategory != null)
              _line('Category', effectiveCategory),
            if (note != null) _line('Note', note),
            _line(
              'New balance',
              _fmtTxMoney(previewNewBalance, cardCur),
              translateValue: false,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const TrText('Cancel',
                style: TextStyle(color: Colors.white70)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _buttonGreen),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const TrText('Confirm',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final repo = await ref.read(transactionRepositoryProvider.future);
      final clientId = _uuid.v4();
      final confirmedAt = DateTime.now();

      if (widget.kind == TxKind.income) {
        await repo.createIncome(
          cardId: source.id,
          amount: convertedAmount,
          currency: source.currency,
          category: effectiveCategory ?? 'Income',
          description: note,
          clientTxnId: clientId,
        );
      } else if (widget.kind == TxKind.expense) {
        await repo.createExpense(
          cardId: source.id,
          amount: convertedAmount,
          currency: source.currency,
          category: effectiveCategory ?? 'Other',
          description: note,
          recipientName:
          _recipient.text.trim().isEmpty ? null : _recipient.text.trim(),
          recipientPhone:
          _phone.text.trim().isEmpty ? null : _phone.text.trim(),
          clientTxnId: clientId,
        );
      }

      ref.invalidate(walletsProvider);
      ref.invalidate(transactionsProvider);
      ref.invalidate(budgetsProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadCountProvider);

      ref.read(notificationVoiceServiceProvider).announceIfEnabled(
        ref.read(voiceSettingsProvider),
        title: widget.kind == TxKind.income ? 'Income' : 'Expense',
        body: _fmtTxMoney(convertedAmount, source.currency),
      );

      if (!mounted) return;
      setState(() => _loading = false);

      final shortRef = '#TXN-${clientId.substring(0, 8).toUpperCase()}';
      await _showTransactionSuccessSheet(
        wallet: source,
        kind: widget.kind,
        transactionId: shortRef,
        amount: convertedAmount,
        currency: cardCur,
        newBalance: previewNewBalance,
        category: effectiveCategory ??
            (widget.kind == TxKind.income ? 'Income' : 'Other'),
        description: note,
        txnDate: confirmedAt,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _showTransactionSuccessSheet({
    required Wallet wallet,
    required TxKind kind,
    required String transactionId,
    required double amount,
    required String currency,
    required double newBalance,
    required String category,
    String? description,
    required DateTime txnDate,
  }) async {
    const emerald = Color(0xFF009966);
    const emeraldGlow = Color(0xFF10B981);
    const textPrimary = Color(0xFF111827);
    const textMuted = Color(0xFF6B7280);

    final subtitleText = switch (kind) {
      TxKind.income => 'Your income has been\nrecorded securely.',
      TxKind.expense => 'Your expense has been\nrecorded securely.',
      TxKind.transfer => 'Your transfer has been\nprocessed securely.',
    };

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final locale =
            sheetRef.watch(localeProvider).languageCode == 'km'
                ? 'km'
                : 'en_US';
            final dateStr =
            DateFormat('MMM dd, yyyy · hh:mm a', locale).format(txnDate);

            void finishToHome() {
              Navigator.of(sheetCtx).pop();
              if (mounted) Navigator.of(context).pop(true);
            }

            void openCardDetails() {
              final nav = Navigator.of(context);
              Navigator.of(sheetCtx).pop();
              if (mounted) {
                nav.pop(true);
                nav.push(
                  MaterialPageRoute(
                    builder: (_) => WalletDetailScreen(walletId: wallet.id),
                  ),
                );
              }
            }

            return Container(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 24,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: finishToHome,
                          icon: const Icon(Icons.close_rounded,
                              color: textMuted, size: 22),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 36, minHeight: 36),
                          splashRadius: 20,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: emerald,
                          boxShadow: [
                            BoxShadow(
                              color: emeraldGlow.withOpacity(0.28),
                              blurRadius: 28,
                              spreadRadius: 10,
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.check_circle_outline_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const TrText(
                        'Success!',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TrText(
                          subtitleText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: textMuted,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _receiptRow(
                              'Transaction ID',
                              transactionId,
                              boldValue: true,
                              translateValue: false,
                            ),
                            const Divider(height: 20, color: Color(0xFFEEEEEE)),
                            _receiptRow('Card', wallet.name),
                            const Divider(height: 20, color: Color(0xFFEEEEEE)),
                            _receiptRow('Category', category),
                            const Divider(height: 20, color: Color(0xFFEEEEEE)),
                            _receiptRow(
                              'Amount',
                              '${kind == TxKind.expense ? '-' : '+'}${_fmtTxMoney(amount, currency)} ($currency)',
                              boldValue: true,
                              translateValue: false,
                              valueColor: kind == TxKind.expense
                                  ? const Color(0xFFC62828)
                                  : emerald,
                            ),
                            const Divider(height: 20, color: Color(0xFFEEEEEE)),
                            _receiptRow(
                              'New Balance',
                              _fmtTxMoney(newBalance, currency),
                              boldValue: true,
                              translateValue: false,
                            ),
                            const Divider(height: 20, color: Color(0xFFEEEEEE)),
                            _receiptRow(
                              'Date & Time',
                              dateStr,
                              translateValue: false,
                            ),
                            if (description != null &&
                                description.trim().isNotEmpty) ...[
                              const Divider(
                                  height: 20, color: Color(0xFFEEEEEE)),
                              _receiptRow('Description', description),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: emerald.withOpacity(0.28),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: FilledButton(
                          onPressed: finishToHome,
                          style: FilledButton.styleFrom(
                            backgroundColor: emerald,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 0,
                          ),
                          child: const TrText(
                            'Continue',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: openCardDetails,
                        icon: const Icon(
                          Icons.receipt_long_outlined,
                          size: 17,
                          color: textMuted,
                        ),
                        label: const TrText(
                          'View Card Details',
                          style: TextStyle(
                            color: textMuted,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _receiptRow(
      String label,
      String value, {
        bool boldValue = false,
        bool translateValue = true,
        Color? valueColor,
      }) {
    final style = TextStyle(
      fontSize: 13.5,
      color: valueColor ?? const Color(0xFF111827),
      fontWeight: boldValue ? FontWeight.w700 : FontWeight.w600,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TrText(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF6B7280),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: translateValue
              ? TrText(value, textAlign: TextAlign.right, style: style)
              : Text(value, textAlign: TextAlign.right, style: style),
        ),
      ],
    );
  }

  Widget _line(String label, String value, {bool translateValue = true}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 100,
              child: TrText(label,
                  style: const TextStyle(color: Colors.white60)),
            ),
            Expanded(
              child: translateValue
                  ? TrText(value,
                  style: const TextStyle(color: Colors.white))
                  : Text(value, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );

  void _snack(String s) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: TrText(s), backgroundColor: Colors.redAccent),
  );
}

class _RecentRecipient {
  final int cardId;
  final String name;
  _RecentRecipient({required this.cardId, required this.name});
}