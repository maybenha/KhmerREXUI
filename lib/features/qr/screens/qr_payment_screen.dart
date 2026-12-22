import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/services/notification_voice_service.dart';
import '../../transaction/providers/transaction_providers.dart';
import '../../wallet/models/wallet_model.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../data/qr_repository.dart';
import '../models/qr_models.dart';

const double _qrKhrPerUsd = 4000.0;

String _fmtQrMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

double _convertQrMoney(double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) {
    return to == 'KHR'
        ? amount.roundToDouble()
        : double.parse(amount.toStringAsFixed(2));
  }
  if (from == 'KHR' && to == 'USD') {
    return double.parse((amount / _qrKhrPerUsd).toStringAsFixed(2));
  }
  if (from == 'USD' && to == 'KHR') {
    return (amount * _qrKhrPerUsd).roundToDouble();
  }
  return amount;
}

class QrPaymentScreen extends ConsumerStatefulWidget {
  final WalletQrInfo info;
  const QrPaymentScreen({super.key, required this.info});

  @override
  ConsumerState<QrPaymentScreen> createState() => _QrPaymentScreenState();
}

class _QrPaymentScreenState extends ConsumerState<QrPaymentScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  // Soft warning palette
  final Color _softRedBg = const Color(0xFF5A2D2D);
  final Color _softRedBorder = const Color(0xFFE5989B);
  final Color _softRedText = const Color(0xFFFBE4E4);
  final Color _softRedMuted = const Color(0xFFF2C6C8);

  static const _transferCategories = [
    'Salary',
    'Bonus',
    'Gift',
    'Refund',
    'Shopping',
    'Food',
    'Other',
  ];

  final _amount = TextEditingController();
  final _desc = TextEditingController();
  Wallet? _source;
  String _category = 'Gift';
  late String _inputCurrency;
  bool _loading = false;
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    final recipientCur = widget.info.currency.toUpperCase();
    _inputCurrency = recipientCur == 'KHR' ? 'KHR' : 'USD';
  }

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    super.dispose();
  }

  String get _recipientCur =>
      widget.info.currency.toUpperCase() == 'KHR' ? 'KHR' : 'USD';

  Widget _topSpanLabel(String text, {String? rightTag}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2, right: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (rightTag != null) ...[
            const SizedBox(width: 8),
            Text(
              rightTag,
              style: TextStyle(
                color: _buttonGreen,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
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

  Widget _conversionRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11.5),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: valueColor,
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final wallets = walletsAsync.valueOrNull ?? const <Wallet>[];
    final eligible =
    wallets.where((w) => w.status.toUpperCase() == 'ACTIVE').toList();

    final bool isOwnQr = wallets.any((w) => w.id == widget.info.cardId);

    _source = eligible.where((w) => w.id == _source?.id).firstOrNull ??
        (eligible.isNotEmpty ? eligible.first : null);

    final rawEntered =
        double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0.0;
    final recipientCur = _recipientCur;
    final recipientAmount =
    _convertQrMoney(rawEntered, _inputCurrency, recipientCur);
    final sourceCur = _source?.currency.toUpperCase() ?? recipientCur;
    final senderDebitAmount =
    _convertQrMoney(rawEntered, _inputCurrency, sourceCur);

    final bool isInsufficient = _source != null &&
        rawEntered > 0 &&
        senderDebitAmount > _source!.displayBalance + 0.0001;

    final bool isTooSmall = rawEntered > 0 &&
        ((recipientCur == 'USD' && recipientAmount < 0.01) ||
            (sourceCur == 'USD' && senderDebitAmount < 0.01));

    final bool canSubmit = !_loading &&
        !isOwnQr &&
        _source != null &&
        rawEntered > 0 &&
        !isInsufficient &&
        !isTooSmall;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Transfer via QR',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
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
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                // SOFT RED WARNING SPAN FIRST IF OWN QR
                if (isOwnQr) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: _softRedBg.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _softRedBorder.withOpacity(0.55),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: _softRedMuted,
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Own QR Detected',
                                style: TextStyle(
                                  color: _softRedText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'You cannot transfer to your own card. Please scan another QR code.',
                                style: TextStyle(
                                  color: _softRedMuted,
                                  fontSize: 12.5,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Recipient Info Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_gradientStart, _gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isOwnQr
                          ? _softRedBorder.withOpacity(0.65)
                          : Colors.white.withOpacity(0.85),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      if (isOwnQr) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: _softRedBorder.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _softRedBorder.withOpacity(0.55),
                            ),
                          ),
                          child: Text(
                            'YOUR OWN QR',
                            style: TextStyle(
                              color: _softRedMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: isOwnQr
                            ? _softRedBorder.withOpacity(0.22)
                            : _buttonGreen.withOpacity(0.28),
                        child: Text(
                          _initials(widget.info.ownerDisplayName),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.info.ownerDisplayName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.info.cardName} · ${widget.info.maskedCardNumber} ($recipientCur)',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Input Form Card
                Container(
                  padding: const EdgeInsets.all(20),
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
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (walletsAsync.isLoading && eligible.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 14),
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        )
                      else if (eligible.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Text(
                            'No active main card available to pay from.',
                            style: TextStyle(color: _softRedMuted, fontSize: 13),
                          ),
                        )
                      else ...[
                          _topSpanLabel(
                            'Pay From',
                            rightTag: sourceCur != recipientCur
                                ? '$sourceCur → $recipientCur'
                                : null,
                          ),
                          _gradientField(
                            child: DropdownButtonFormField<Wallet>(
                              value: _source,
                              isExpanded: true,
                              dropdownColor: _darkGreen,
                              iconEnabledColor: Colors.white70,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: _cleanDecoration(
                                'Select card',
                                icon: Icons.account_balance_wallet,
                              ),
                              items: eligible
                                  .map((w) => DropdownMenuItem(
                                value: w,
                                child: Text(
                                  '${w.name} · ${_fmtQrMoney(w.displayBalance, w.currency)} (${w.currency.toUpperCase()})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                                  .toList(),
                              onChanged: (w) => setState(() => _source = w),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                      // Amount + Input Currency Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _topSpanLabel('Transfer Amount'),
                                _gradientField(
                                  borderColor: (isInsufficient || isTooSmall)
                                      ? _softRedBorder.withOpacity(0.8)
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
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: (isInsufficient || isTooSmall)
                                          ? _softRedMuted
                                          : Colors.white,
                                    ),
                                    decoration: _cleanDecoration(
                                      _inputCurrency == 'KHR'
                                          ? 'e.g. 40000'
                                          : 'e.g. 10.00',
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
                                    value: _inputCurrency,
                                    dropdownColor: _darkGreen,
                                    iconEnabledColor: Colors.white70,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    isExpanded: true,
                                    decoration: _cleanDecoration('Currency'),
                                    items: const [
                                      DropdownMenuItem(
                                          value: 'USD', child: Text('USD')),
                                      DropdownMenuItem(
                                          value: 'KHR', child: Text('KHR')),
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

                      // Automatic Live Conversion Preview
                      if (_inputCurrency != recipientCur ||
                          (_source != null && _inputCurrency != sourceCur)) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.24),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isInsufficient
                                  ? _softRedBorder.withOpacity(0.65)
                                  : _buttonGreen.withOpacity(0.7),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_inputCurrency != recipientCur)
                                _conversionRow(
                                  'Recipient receives ($recipientCur):',
                                  _fmtQrMoney(recipientAmount, recipientCur),
                                  _buttonGreen,
                                ),
                              if (_source != null &&
                                  _inputCurrency != sourceCur) ...[
                                if (_inputCurrency != recipientCur)
                                  const SizedBox(height: 6),
                                _conversionRow(
                                  'Deducted from card ($sourceCur):',
                                  _fmtQrMoney(senderDebitAmount, sourceCur),
                                  isInsufficient ? _softRedMuted : Colors.white,
                                ),
                              ],
                              const SizedBox(height: 4),
                              Text(
                                'Rate: 4,000 KHR = \$1.00',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.55),
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Soft Insufficient Balance / Minimum Amount Warning Banner
                      if (isInsufficient) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: _softRedBg.withOpacity(0.50),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _softRedBorder.withOpacity(0.60)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline_rounded,
                                  color: _softRedMuted, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _inputCurrency == sourceCur
                                      ? 'Insufficient balance. Available: ${_fmtQrMoney(_source!.displayBalance, sourceCur)}'
                                      : 'Insufficient balance. Available: ${_fmtQrMoney(_source!.displayBalance, sourceCur)} (max ${_fmtQrMoney(_convertQrMoney(_source!.displayBalance, sourceCur, _inputCurrency), _inputCurrency)})',
                                  style: TextStyle(
                                    color: _softRedText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (isTooSmall) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade900.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: Colors.amber.shade200.withOpacity(0.65)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: Colors.amber.shade100, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Minimum 40 KHR when converting to USD.',
                                  style: TextStyle(
                                    color: Colors.amber.shade50,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      _topSpanLabel('Category'),
                      _gradientField(
                        child: DropdownButtonFormField<String>(
                          value: _category,
                          isExpanded: true,
                          dropdownColor: _darkGreen,
                          iconEnabledColor: Colors.white70,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: _cleanDecoration(
                            'Category',
                            icon: Icons.category_outlined,
                          ),
                          items: _transferCategories
                              .map((c) =>
                              DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _category = v);
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      _topSpanLabel('Note / Description (Optional)'),
                      _gradientField(
                        child: TextField(
                          controller: _desc,
                          style: const TextStyle(color: Colors.white),
                          decoration: _cleanDecoration(
                            'e.g. Lunch split, gift...',
                            icon: Icons.description_outlined,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                FilledButton(
                  onPressed: canSubmit ? _confirm : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: _buttonGreen,
                    disabledBackgroundColor: isOwnQr
                        ? _softRedBg.withOpacity(0.45)
                        : Colors.white.withOpacity(0.18),
                    disabledForegroundColor:
                    isOwnQr ? _softRedMuted : Colors.white54,
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 18),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    side: BorderSide(
                      color: isOwnQr
                          ? _softRedBorder.withOpacity(0.50)
                          : (canSubmit ? Colors.white : Colors.white38),
                      width: 1.4,
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                      : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isOwnQr
                          ? 'Cannot Transfer to Own QR'
                          : isInsufficient
                          ? 'Insufficient Balance'
                          : (rawEntered > 0
                          ? 'Confirm & Transfer (${_fmtQrMoney(recipientAmount, recipientCur)})'
                          : 'Confirm & Transfer ($recipientCur)'),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isOwnQr
                            ? _softRedMuted
                            : (canSubmit ? Colors.white : Colors.white60),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirm() async {
    final wallets = ref.read(walletsProvider).valueOrNull ?? const <Wallet>[];
    if (wallets.any((w) => w.id == widget.info.cardId)) {
      return _snack('You cannot transfer to your own card');
    }

    final cleaned = _amount.text.trim().replaceAll(',', '');
    final entered = double.tryParse(cleaned);
    if (entered == null || entered <= 0) return _snack('Enter a valid amount');
    if (_source == null) return _snack('No active card available');

    final recipientCur = _recipientCur;
    final sourceCur = _source!.currency.toUpperCase();
    final recipientAmount =
    _convertQrMoney(entered, _inputCurrency, recipientCur);
    final senderDebitAmount =
    _convertQrMoney(entered, _inputCurrency, sourceCur);

    if ((recipientCur == 'USD' && recipientAmount < 0.01) ||
        (sourceCur == 'USD' && senderDebitAmount < 0.01)) {
      return _snack('Minimum 40 KHR when converting to USD');
    }

    if (senderDebitAmount > _source!.displayBalance + 0.0001) {
      return _snack('Insufficient balance');
    }

    final userDesc = _desc.text.trim();
    final String? resolvedDesc;
    if (_inputCurrency != recipientCur) {
      final tag = _fmtQrMoney(entered, _inputCurrency);
      resolvedDesc =
      userDesc.isEmpty ? 'Converted from $tag' : '$userDesc ($tag)';
    } else {
      resolvedDesc = userDesc.isEmpty ? null : userDesc;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _gradientStart,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: Colors.white.withOpacity(0.75)),
        ),
        title: const Text('Confirm Transfer',
            style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _line('To', widget.info.ownerDisplayName),
            _line('To Card', '${widget.info.maskedCardNumber} ($recipientCur)'),
            _line('Pay From', '${_source!.name} ($sourceCur)'),
            _line('Category', _category),
            if (_inputCurrency != recipientCur || _inputCurrency != sourceCur)
              _line('Entered', _fmtQrMoney(entered, _inputCurrency)),
            _line('Receives',
                '${_fmtQrMoney(recipientAmount, recipientCur)} ($recipientCur)'),
            _line('Deducted',
                '${_fmtQrMoney(senderDebitAmount, sourceCur)} ($sourceCur)'),
            if (resolvedDesc != null) _line('Note', resolvedDesc),
            _line(
              'New balance',
              _fmtQrMoney(
                _source!.displayBalance - senderDebitAmount,
                sourceCur,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
            const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _buttonGreen),
            onPressed: () => Navigator.pop(ctx, true),
            child:
            const Text('Send Now', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _loading = true);
    final clientTxnId = _uuid.v4();
    try {
      final repo = await ref.read(qrRepositoryProvider.future);
      final resMap = await repo.pay(
        clientTxnId: clientTxnId,
        recipientQrToken: widget.info.qrToken,
        sourceCardId: _source!.id,
        amount: entered,
        currency: _inputCurrency,
        category: _category,
        description: resolvedDesc,
      );

      ref.invalidate(walletsProvider);
      ref.invalidate(transactionsProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadCountProvider);
      ref.read(notificationVoiceServiceProvider).announceIfEnabled(
        ref.read(voiceSettingsProvider),
        title: 'Transfer Sent',
        body: _fmtQrMoney(recipientAmount, recipientCur),
      );

      if (!mounted) return;

      final reference = (resMap?['reference'] as String?) ??
          'KHRX-${clientTxnId.substring(0, 8).toUpperCase()}';

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withOpacity(0.72),
        builder: (_) => _TransferReceiptDialog(
          reference: reference,
          recipientName: widget.info.ownerDisplayName,
          recipientCard: '${widget.info.maskedCardNumber} ($recipientCur)',
          fromWallet: '${_source!.name} ($sourceCur)',
          receivedAmountText: _fmtQrMoney(recipientAmount, recipientCur),
          deductedAmountText: '-${_fmtQrMoney(senderDebitAmount, sourceCur)}',
          category: _category,
          description: resolvedDesc,
          txnDate: DateTime.now(),
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(
            width: 96,
            child:
            Text(label, style: const TextStyle(color: Colors.white60))),
        Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600))),
      ],
    ),
  );

  void _snack(String s) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(s), backgroundColor: Colors.redAccent),
  );
}

/// Ticket-style receipt popup shown after a successful transfer
class _TransferReceiptDialog extends StatefulWidget {
  final String reference;
  final String recipientName;
  final String recipientCard;
  final String fromWallet;
  final String receivedAmountText;
  final String deductedAmountText;
  final String category;
  final String? description;
  final DateTime txnDate;

  const _TransferReceiptDialog({
    required this.reference,
    required this.recipientName,
    required this.recipientCard,
    required this.fromWallet,
    required this.receivedAmountText,
    required this.deductedAmountText,
    required this.category,
    required this.description,
    required this.txnDate,
  });

  @override
  State<_TransferReceiptDialog> createState() => _TransferReceiptDialogState();
}

class _TransferReceiptDialogState extends State<_TransferReceiptDialog> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _accentGold = const Color(0xFFD4AF37);
  final GlobalKey _receiptKey = GlobalKey();
  bool _isSaving = false;
  bool _isSharing = false;

  Future<Uint8List?> _captureReceiptPngBytes() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary = _receiptKey.currentContext?.findRenderObject()
    as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 4.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return byteData?.buffer.asUint8List();
  }

  Future<void> _saveReceipt() async {
    if (_isSaving || _isSharing) return;
    setState(() => _isSaving = true);
    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gallery permission is required to save receipt'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }

      final pngBytes = await _captureReceiptPngBytes();
      if (pngBytes == null) throw Exception('Could not render receipt image');

      final safeRef =
      widget.reference.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      await Gal.putImageBytes(pngBytes, name: 'KhmerREX_Receipt_$safeRef');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Receipt saved to gallery'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _shareReceipt() async {
    if (_isSaving || _isSharing) return;
    setState(() => _isSharing = true);
    try {
      final pngBytes = await _captureReceiptPngBytes();
      if (pngBytes == null) throw Exception('Could not render receipt image');

      final safeRef =
      widget.reference.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final XFile xFile;
      if (kIsWeb) {
        xFile = XFile.fromData(
          pngBytes,
          mimeType: 'image/png',
          name: 'KhmerREX_Receipt_$safeRef.png',
        );
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/KhmerREX_Receipt_$safeRef.png');
        await file.writeAsBytes(pngBytes, flush: true);
        xFile = XFile(file.path, mimeType: 'image/png');
      }

      await Share.shareXFiles(
        [xFile],
        text:
        'KhmerREX Receipt · Ref: ${widget.reference} · ${widget.receivedAmountText}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Share failed: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _copyRef() {
    Clipboard.setData(ClipboardData(text: widget.reference));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied reference: ${widget.reference}'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _darkGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: RepaintBoundary(
                  key: _receiptKey,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 10),
                    child: Stack(
                      alignment: Alignment.topCenter,
                      clipBehavior: Clip.none,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 36),
                          child: _PopupTicketCard(
                            topSection: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(5),
                                      child: Image.asset(
                                        'assets/images/logo.png',
                                        width: 18,
                                        height: 18,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => Icon(
                                          Icons.eco_rounded,
                                          size: 16,
                                          color: _darkGreen,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'KhmerREX',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _darkGreen.withOpacity(0.85),
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Success',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1A222C),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F6F8),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 54,
                                        height: 54,
                                        decoration: BoxDecoration(
                                          color: _darkGreen,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.arrow_upward_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'QR Transfer · ${widget.category}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: Color(0xFF5A6577),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              widget.recipientName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF1A222C),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              widget.receivedAmountText,
                                              style: const TextStyle(
                                                fontSize: 21,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFFC62828),
                                                letterSpacing: -0.5,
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
                            bottomSection: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.bottomCenter,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(bottom: 18),
                                  padding: const EdgeInsets.fromLTRB(
                                      14, 14, 14, 24),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F6F8),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    children: [
                                      _row(
                                        'Reference',
                                        widget.reference,
                                        trailing: InkWell(
                                          onTap: _copyRef,
                                          child: Padding(
                                            padding: const EdgeInsets.all(3),
                                            child: Icon(
                                              Icons.copy_rounded,
                                              size: 16,
                                              color:
                                              _darkGreen.withOpacity(0.75),
                                            ),
                                          ),
                                        ),
                                      ),
                                      _row(
                                        'Date & Time',
                                        DateFormat('dd MMM yyyy | hh:mm a')
                                            .format(widget.txnDate),
                                      ),
                                      _row('Status', 'COMPLETED'),
                                      _innerDash(),
                                      _row('From Account', widget.fromWallet),
                                      _row(
                                        'Deducted',
                                        widget.deductedAmountText,
                                        valueColor: const Color(0xFFC62828),
                                        bold: true,
                                      ),
                                      _innerDash(),
                                      _row('To Account', widget.recipientName),
                                      _row('To Card', widget.recipientCard),
                                      if (widget.description != null)
                                        _row('Note', widget.description!),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.favorite_border_rounded,
                                      color: _accentGold,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: _darkGreen,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.22),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.verified_rounded,
                            color: _accentGold,
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.30),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _popupBtn(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Done',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      _popupBtn(
                        icon: Icons.download_rounded,
                        label: 'Save',
                        loading: _isSaving,
                        onTap: _saveReceipt,
                      ),
                      _popupBtn(
                        icon: Icons.share_rounded,
                        label: 'Share',
                        loading: _isSharing,
                        onTap: _shareReceipt,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _popupBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool loading = false,
  }) {
    return InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: loading
                  ? const CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              )
                  : Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
      String label,
      String value, {
        Color? valueColor,
        bool bold = false,
        Widget? trailing,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(color: Color(0xFF6B7280), fontSize: 12.5),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? const Color(0xFF1F2937),
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _innerDash() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: CustomPaint(
        size: const Size(double.infinity, 1),
        painter: _PopupDashedLinePainter(color: const Color(0xFFD1D5DB)),
      ),
    );
  }
}

class _PopupTicketCard extends StatefulWidget {
  final Widget topSection;
  final Widget bottomSection;

  const _PopupTicketCard({
    required this.topSection,
    required this.bottomSection,
  });

  @override
  State<_PopupTicketCard> createState() => _PopupTicketCardState();
}

class _PopupTicketCardState extends State<_PopupTicketCard> {
  final GlobalKey _cardKey = GlobalKey();
  final GlobalKey _dividerKey = GlobalKey();
  double _notchY = 210.0;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void didUpdateWidget(covariant _PopupTicketCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _measure();
  }

  void _measure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cardBox = _cardKey.currentContext?.findRenderObject() as RenderBox?;
      final divBox =
      _dividerKey.currentContext?.findRenderObject() as RenderBox?;
      if (cardBox != null &&
          divBox != null &&
          cardBox.hasSize &&
          divBox.hasSize) {
        final offset = divBox.localToGlobal(Offset.zero, ancestor: cardBox);
        final y = offset.dy + divBox.size.height / 2;
        if ((y - _notchY).abs() > 0.5) {
          setState(() => _notchY = y);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final clipper = _PopupTicketClipper(notchY: _notchY);
    return CustomPaint(
      painter: _PopupTicketShadowPainter(clipper: clipper),
      child: ClipPath(
        key: _cardKey,
        clipper: clipper,
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 44, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              widget.topSection,
              Padding(
                key: _dividerKey,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: CustomPaint(
                  size: const Size(double.infinity, 1.5),
                  painter: _PopupDashedLinePainter(
                    color: const Color(0xFFD1D5DB),
                    strokeWidth: 1.5,
                  ),
                ),
              ),
              widget.bottomSection,
            ],
          ),
        ),
      ),
    );
  }
}

class _PopupTicketClipper extends CustomClipper<Path> {
  final double notchY;
  _PopupTicketClipper({required this.notchY});

  @override
  Path getClip(Size size) {
    const topRadius = 22.0;
    const notchRadius = 11.0;
    const scallopRadius = 6.5;

    final path = Path();
    final safeNotchY = notchY.clamp(
      topRadius + notchRadius + 4,
      size.height - notchRadius - 20,
    );

    path.moveTo(0, topRadius);
    path.quadraticBezierTo(0, 0, topRadius, 0);
    path.lineTo(size.width - topRadius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, topRadius);

    path.lineTo(size.width, safeNotchY - notchRadius);
    path.arcToPoint(
      Offset(size.width, safeNotchY + notchRadius),
      radius: const Radius.circular(notchRadius),
      clockwise: false,
    );
    path.lineTo(size.width, size.height);

    const sideMargin = 14.0;
    final usableWidth = size.width - sideMargin * 2;
    const minGap = 9.0;
    final count =
    (usableWidth / (scallopRadius * 2 + minGap)).floor().clamp(4, 20);
    final step = usableWidth / count;

    for (int i = count - 1; i >= 0; i--) {
      final centerX = sideMargin + step * i + step / 2;
      path.lineTo(centerX + scallopRadius, size.height);
      path.arcToPoint(
        Offset(centerX - scallopRadius, size.height),
        radius: const Radius.circular(scallopRadius),
        clockwise: false,
      );
    }

    path.lineTo(0, size.height);
    path.lineTo(0, safeNotchY + notchRadius);
    path.arcToPoint(
      Offset(0, safeNotchY - notchRadius),
      radius: const Radius.circular(notchRadius),
      clockwise: false,
    );
    path.lineTo(0, topRadius);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _PopupTicketClipper oldClipper) =>
      oldClipper.notchY != notchY;
}

class _PopupTicketShadowPainter extends CustomPainter {
  final CustomClipper<Path> clipper;
  _PopupTicketShadowPainter({required this.clipper});

  @override
  void paint(Canvas canvas, Size size) {
    final path = clipper.getClip(size);
    canvas.drawShadow(path, Colors.black.withOpacity(0.28), 10, true);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black.withOpacity(0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _PopupTicketShadowPainter oldDelegate) => true;
}

class _PopupDashedLinePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  _PopupDashedLinePainter({required this.color, this.strokeWidth = 1});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth;
    double x = 0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + 5).clamp(0, size.width), y),
        paint,
      );
      x += 9;
    }
  }

  @override
  bool shouldRepaint(covariant _PopupDashedLinePainter oldDelegate) => false;
}