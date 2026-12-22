import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/localization/translation_provider.dart';
import '../wallet/providers/wallet_provider.dart';
import '../wallet/data/wallet_repository.dart';
import '../wallet/screens/create_wallet_screen.dart';
import '../wallet/screens/wallet_detail_screen.dart';
import '../wallet/models/wallet_model.dart';
import '../wallet/widgets/wallet_card.dart';
import '../transaction/providers/transaction_providers.dart';
import '../goal/data/goal_repository.dart';
import '../wallet/screens/wallet_carousel.dart';
import '../budget/data/budget_repository.dart';
import '../notifications/data/notification_repository.dart';
import '../notifications/services/notification_voice_service.dart';

const double _khrPerUsdRate = 4000.0;

String _fmtMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

double _convertMoney(double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) return amount;
  if (from == 'KHR' && to == 'USD') return amount / _khrPerUsdRate;
  if (from == 'USD' && to == 'KHR') return amount * _khrPerUsdRate;
  return amount;
}

class CardScreen extends ConsumerStatefulWidget {
  const CardScreen({super.key});

  @override
  ConsumerState<CardScreen> createState() => _CardScreenState();
}

class _CardScreenState extends ConsumerState<CardScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  Widget _currencyPill({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: isActive
              ? Colors.white.withOpacity(0.92)
              : Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive ? Colors.white : Colors.white.withOpacity(0.35),
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? _darkGreen : Colors.white70,
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(walletsProvider);
    final goals = ref.watch(goalsProvider).valueOrNull ?? const [];
    final budgets = ref.watch(budgetsProvider).valueOrNull ?? const [];
    final isBalanceVisible = ref.watch(homeBalanceVisibleProvider);
    final selectedDisplayCur = ref.watch(homeDisplayCurrencyProvider);
    final scrollBottomPadding =
    math.max(110.0, MediaQuery.of(context).padding.bottom + 24.0);

    return Scaffold(
      backgroundColor: _darkGreen,
      resizeToAvoidBottomInset: false,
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
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: async.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              error: (e, _) => Center(
                child: Text(
                  '${_tr('Failed')}: $e',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (wallets) {
                if (wallets.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.credit_card_off,
                          size: 60,
                          color: Colors.white54,
                        ),
                        const SizedBox(height: 16),
                        const TrText(
                          'No main card yet',
                          style: TextStyle(color: Colors.white70, fontSize: 18),
                        ),
                        const SizedBox(height: 24),
                        _buildPrimaryButton(
                          label: 'Create Main Card',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CreateWalletScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final mainCard = wallets.first;
                final cardCurrency = mainCard.currency.toUpperCase();
                final viewCurrency =
                (selectedDisplayCur ?? cardCurrency).toUpperCase();
                final hiddenSymbol = viewCurrency == 'KHR' ? 'KHR' : '\$';
                final displayedBalance = _convertMoney(
                  mainCard.displayBalance,
                  cardCurrency,
                  viewCurrency,
                );

                final totalGoalsSaved = goals
                    .where((g) => g.isCountedInSaved)
                    .fold<double>(
                  0,
                      (s, g) =>
                  s +
                      _convertMoney(
                        g.currentAmount,
                        g.currency,
                        viewCurrency,
                      ),
                );
                final totalGoalsRemaining = goals
                    .where((g) => g.status == 'ACTIVE')
                    .fold<double>(
                  0,
                      (s, g) =>
                  s +
                      _convertMoney(
                        (g.targetAmount - g.currentAmount)
                            .clamp(0, g.targetAmount),
                        g.currency,
                        viewCurrency,
                      ),
                );
                final totalBudgets = budgets.fold<double>(
                  0,
                      (s, b) =>
                  s +
                      _convertMoney(b.monthlyLimit, b.currency, viewCurrency),
                );

                return RefreshIndicator(
                  color: _darkGreen,
                  onRefresh: () async {
                    ref.invalidate(walletsProvider);
                    ref.invalidate(goalsProvider);
                    ref.invalidate(budgetsProvider);
                    ref.invalidate(transactionsProvider);
                    ref.invalidate(notificationsProvider);
                    ref.invalidate(unreadCountProvider);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 10,
                      bottom: scrollBottomPadding,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_gradientStart, _gradientEnd],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.8),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WalletCard(
                            wallet: mainCard,
                            selected: true,
                            hideBalance: !isBalanceVisible,
                            displayCurrency: viewCurrency,
                            onDisplayCurrencyChanged: (cur) {
                              ref
                                  .read(homeDisplayCurrencyProvider.notifier)
                                  .state = cur;
                            },
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    WalletDetailScreen(walletId: mainCard.id),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CreateWalletScreen(wallet: mainCard),
                                    ),
                                  ),
                                  icon: Icon(
                                    Icons.edit,
                                    color: _buttonGreen,
                                    size: 18,
                                  ),
                                  label: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: TrText(
                                      'Edit Card',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: _buttonGreen,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    backgroundColor:
                                    Colors.white.withOpacity(0.1),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                      side: BorderSide(
                                        color: _buttonGreen.withOpacity(0.5),
                                        width: 1,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => WalletDetailScreen(
                                        walletId: mainCard.id,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.receipt_long,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  label: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: TrText(
                                      'Card Details',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    backgroundColor:
                                    Colors.white.withOpacity(0.1),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                      side: BorderSide(
                                        color: Colors.white.withOpacity(0.4),
                                        width: 1,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: TrText(
                                  mainCard.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _currencyPill(
                                    label: '\$',
                                    isActive: viewCurrency == 'USD',
                                    onTap: () => ref
                                        .read(homeDisplayCurrencyProvider
                                        .notifier)
                                        .state = 'USD',
                                  ),
                                  const SizedBox(width: 6),
                                  _currencyPill(
                                    label: 'KHR',
                                    isActive: viewCurrency == 'KHR',
                                    onTap: () => ref
                                        .read(homeDisplayCurrencyProvider
                                        .notifier)
                                        .state = 'KHR',
                                  ),
                                  const SizedBox(width: 10),
                                  GestureDetector(
                                    onTap: () => toggleHomeBalanceVisibility(
                                        context, ref),
                                    child: Icon(
                                      isBalanceVisible
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: Colors.white.withOpacity(0.85),
                                      size: 22,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              isBalanceVisible
                                  ? _fmtMoney(displayedBalance, viewCurrency)
                                  : '$hiddenSymbol ••••••',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            viewCurrency == cardCurrency
                                ? '${_tr('Saving, Daily Expense, Goals & Budgets all use this card')} ($cardCurrency)'
                                : '${_tr('Card currency')}: $cardCurrency · ${_tr('Viewing in')} $viewCurrency (4,000 KHR = \$1)',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.65),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            child: Column(
                              children: [
                                _breakdownRow(
                                  'Goals Funded (Deducted)',
                                  isBalanceVisible
                                      ? _fmtMoney(
                                      totalGoalsSaved, viewCurrency)
                                      : '$hiddenSymbol ••••',
                                  Colors.lightBlue.shade200,
                                ),
                                const SizedBox(height: 8),
                                _breakdownRow(
                                  'Budgets Set (Plan)',
                                  isBalanceVisible
                                      ? _fmtMoney(totalBudgets, viewCurrency)
                                      : '$hiddenSymbol ••••',
                                  Colors.amber.shade200,
                                ),
                                const SizedBox(height: 8),
                                _breakdownRow(
                                  'Goal Targets Remaining',
                                  isBalanceVisible
                                      ? _fmtMoney(
                                    totalGoalsRemaining,
                                    viewCurrency,
                                  )
                                      : '$hiddenSymbol ••••',
                                  Colors.white70,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.add,
                                  label: 'Deposit',
                                  onTap: () => _showAddBalanceSheet(
                                    context,
                                    mainCard,
                                    isWithdraw: false,
                                    isBalanceVisible: isBalanceVisible,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.outbox_outlined,
                                  label: 'Withdraw',
                                  onTap: () => _showAddBalanceSheet(
                                    context,
                                    mainCard,
                                    isWithdraw: true,
                                    isBalanceVisible: isBalanceVisible,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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

  Widget _breakdownRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: TrText(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.2),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: TrText(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: _buttonGreen,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        side: const BorderSide(color: Colors.white, width: 1.5),
      ),
      child: TrText(
        label,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  void _showAddBalanceSheet(
      BuildContext context,
      Wallet wallet, {
        required bool isWithdraw,
        required bool isBalanceVisible,
      }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BalanceActionSheet(
        wallet: wallet,
        isWithdraw: isWithdraw,
        isBalanceVisible: isBalanceVisible,
        buttonGreen: _buttonGreen,
        gradientStart: _gradientStart,
        gradientEnd: _gradientEnd,
      ),
    );
  }
}

class _BalanceActionSuccessData {
  final String transactionId;
  final double amount;
  final String currency;
  final DateTime txnDate;
  final String description;

  const _BalanceActionSuccessData({
    required this.transactionId,
    required this.amount,
    required this.currency,
    required this.txnDate,
    required this.description,
  });
}

class _BalanceActionSheet extends ConsumerStatefulWidget {
  final Wallet wallet;
  final bool isWithdraw;
  final bool isBalanceVisible;
  final Color buttonGreen;
  final Color gradientStart;
  final Color gradientEnd;

  const _BalanceActionSheet({
    required this.wallet,
    required this.isWithdraw,
    required this.isBalanceVisible,
    required this.buttonGreen,
    required this.gradientStart,
    required this.gradientEnd,
  });

  @override
  ConsumerState<_BalanceActionSheet> createState() =>
      _BalanceActionSheetState();
}

class _BalanceActionSheetState extends ConsumerState<_BalanceActionSheet> {
  static const double _maxDailyDepositUsd = 10000.0;
  static const double _maxDailyWithdrawUsd = 5000.0;

  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  late final TextEditingController _dateCtrl;
  late Timer _clockTimer;
  bool _isLoading = false;
  _BalanceActionSuccessData? _successData;

  late String _inputCurrency;

  static final DateFormat _dateTimeFmt =
  DateFormat('MMM dd, yyyy · hh:mm:ss a');

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  @override
  void initState() {
    super.initState();
    _inputCurrency =
    widget.wallet.currency.toUpperCase() == 'KHR' ? 'KHR' : 'USD';
    _dateCtrl = TextEditingController(text: _dateTimeFmt.format(DateTime.now()));
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _successData != null) return;
      _dateCtrl.text = _dateTimeFmt.format(DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _amountCtrl.dispose();
    _descriptionCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  String get _walletCur =>
      widget.wallet.currency.toUpperCase() == 'KHR' ? 'KHR' : 'USD';

  double get _maxDailyUsd =>
      widget.isWithdraw ? _maxDailyWithdrawUsd : _maxDailyDepositUsd;

  DateTime _toPhnomPenh(DateTime dt) =>
      dt.toUtc().add(const Duration(hours: 7));

  double _usedTodayUsd() {
    final txns = ref.watch(transactionsProvider).valueOrNull ?? const [];
    final ppNow = _toPhnomPenh(DateTime.now());
    final targetType = widget.isWithdraw ? 'WITHDRAWAL' : 'DEPOSIT';

    double usedInWalletCur = 0.0;
    for (final t in txns) {
      if (t.type.toUpperCase() != targetType) continue;
      final ppTxn = _toPhnomPenh(t.txnDate);
      if (ppTxn.year == ppNow.year &&
          ppTxn.month == ppNow.month &&
          ppTxn.day == ppNow.day) {
        usedInWalletCur += t.amount;
      }
    }
    return _convertMoney(usedInWalletCur, _walletCur, 'USD');
  }

  double _computeCardAmount(double entered) {
    final converted = _convertMoney(entered, _inputCurrency, _walletCur);
    return _walletCur == 'USD'
        ? double.parse(converted.toStringAsFixed(2))
        : converted.roundToDouble();
  }

  Widget _topSpanLabel(String text, {String? rightTag}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2, right: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: TrText(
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
                color: widget.buttonGreen,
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
            widget.gradientStart.withOpacity(0.95),
            widget.gradientEnd.withOpacity(0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: child,
    );
  }

  InputDecoration _cleanDecoration(String hint, {Widget? prefixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
      counterStyle: const TextStyle(color: Colors.white54),
      prefixIcon: prefixIcon,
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
        Flexible(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            overflow: TextOverflow.ellipsis,
          ),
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

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final entered = double.tryParse(_amountCtrl.text.trim());
    if (entered == null || entered <= 0) return;

    final finalAmount = _computeCardAmount(entered);
    final finalCurrency = _walletCur;

    final userDesc = _descriptionCtrl.text.trim();
    final String? resolvedDesc;
    if (_inputCurrency != _walletCur) {
      final tag = _fmtMoney(entered, _inputCurrency);
      resolvedDesc =
      userDesc.isEmpty ? 'Converted from $tag' : '$userDesc ($tag)';
    } else {
      resolvedDesc = userDesc.isEmpty ? null : userDesc;
    }

    final confirmedAt = DateTime.now();

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final repo = await ref.read(walletRepositoryProvider.future);
      final Map<String, dynamic> txData = widget.isWithdraw
          ? await repo.recordCardWithdrawal(
        cardId: widget.wallet.id,
        amount: finalAmount,
        currency: finalCurrency,
        description: resolvedDesc,
        txnDate: confirmedAt,
      )
          : await repo.recordCardDeposit(
        cardId: widget.wallet.id,
        amount: finalAmount,
        currency: finalCurrency,
        description: resolvedDesc,
        txnDate: confirmedAt,
      );

      ref.invalidate(walletsProvider);
      ref.invalidate(transactionsProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadCountProvider);
      ref.read(notificationVoiceServiceProvider).announceIfEnabled(
        ref.read(voiceSettingsProvider),
        title: widget.isWithdraw
            ? 'Withdrawal Successful'
            : 'Deposit Successful',
        body: _fmtMoney(finalAmount, finalCurrency),
      );

      if (!mounted) return;
      final reference = (txData['reference'] ??
          txData['clientTxnId'] ??
          'TXN-${confirmedAt.millisecondsSinceEpoch}')
          .toString();
      final displayDesc = resolvedDesc ??
          (widget.isWithdraw ? 'Card Withdrawal' : 'Card Deposit');

      setState(() {
        _isLoading = false;
        _successData = _BalanceActionSuccessData(
          transactionId: '#$reference',
          amount: finalAmount,
          currency: finalCurrency,
          txnDate: confirmedAt,
          description: displayDesc,
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSuccess = _successData != null;

    return Padding(
      padding:
      EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.fromLTRB(22, isSuccess ? 18 : 16, 22, 26),
        decoration: isSuccess
            ? const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 24,
              offset: Offset(0, -6),
            ),
          ],
        )
            : BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [widget.gradientStart, widget.gradientEnd],
          ),
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(30)),
          border: Border.all(
            color: Colors.white,
            width: 1.5,
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: isSuccess
              ? _buildSuccessView(_successData!)
              : _buildFormView(),
        ),
      ),
    );
  }

  Widget _buildSuccessView(_BalanceActionSuccessData data) {
    const emerald = Color(0xFF009966);
    const emeraldGlow = Color(0xFF10B981);
    const textPrimary = Color(0xFF111827);
    const textMuted = Color(0xFF6B7280);
    final dateStr = DateFormat('MMM dd, yyyy · hh:mm a').format(data.txnDate);
    final subtitleText = widget.isWithdraw
        ? 'Your withdrawal has been\nprocessed securely.'
        : 'Your deposit has been\nprocessed securely.';

    return SingleChildScrollView(
      key: const ValueKey('success-view'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: textMuted, size: 22),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              splashRadius: 20,
            ),
          ),
          const SizedBox(height: 8),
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
          const SizedBox(height: 22),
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
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
                _summaryRow('Transaction ID', data.transactionId,
                    boldValue: true, translateValue: false),
                const Divider(height: 22, color: Color(0xFFEEEEEE)),
                _summaryRow(
                  'Amount',
                  '${_fmtMoney(data.amount, data.currency)} (${data.currency})',
                  boldValue: true,
                  translateValue: false,
                ),
                const Divider(height: 22, color: Color(0xFFEEEEEE)),
                _summaryRow('Date & Time', dateStr, translateValue: false),
                const Divider(height: 22, color: Color(0xFFEEEEEE)),
                _summaryRow('Description', data.description),
              ],
            ),
          ),
          const SizedBox(height: 28),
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
              onPressed: () => Navigator.of(context).pop(),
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
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () {
              final navigator = Navigator.of(context);
              navigator.pop();
              navigator.push(
                MaterialPageRoute(
                  builder: (_) =>
                      WalletDetailScreen(walletId: widget.wallet.id),
                ),
              );
            },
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
    );
  }

  Widget _summaryRow(
      String label,
      String value, {
        bool boldValue = false,
        bool translateValue = true,
      }) {
    const valueStyle = TextStyle(
      fontSize: 13.5,
      color: Color(0xFF111827),
    );
    final effectiveValueStyle = valueStyle.copyWith(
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
              ? TrText(
            value,
            textAlign: TextAlign.right,
            style: effectiveValueStyle,
          )
              : Text(
            value,
            textAlign: TextAlign.right,
            style: effectiveValueStyle,
          ),
        ),
      ],
    );
  }

  Widget _buildFormView() {
    final Color actionColor =
    widget.isWithdraw ? Colors.red.shade700 : widget.buttonGreen;

    final rawEntered = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final walletCur = _walletCur;
    final convertedToCard = _computeCardAmount(rawEntered);
    final otherCur = walletCur == 'KHR' ? 'USD' : 'KHR';
    final equivalentOther = _convertMoney(rawEntered, _inputCurrency, otherCur);
    final hiddenSymbol = walletCur == 'KHR' ? 'KHR' : '\$';

    final usedTodayUsd = _usedTodayUsd();
    final remainingTodayUsd = math.max(0.0, _maxDailyUsd - usedTodayUsd);
    final enteredUsd = _convertMoney(rawEntered, _inputCurrency, 'USD');

    final bool isInsufficient = widget.isWithdraw &&
        rawEntered > 0 &&
        convertedToCard > widget.wallet.displayBalance + 0.0001;
    final bool isExceedsDailyLimit =
        rawEntered > 0 && enteredUsd > remainingTodayUsd + 0.0001;
    final bool isTooSmall = rawEntered > 0 &&
        ((walletCur == 'USD' && convertedToCard < 0.01) ||
            convertedToCard <= 0);
    final bool hasError = isInsufficient || isExceedsDailyLimit || isTooSmall;
    final bool canSubmit = !_isLoading && rawEntered > 0 && !hasError;

    final remainingDisplay =
    _convertMoney(remainingTodayUsd, 'USD', _inputCurrency);
    final dailyLimitDisplay = _convertMoney(_maxDailyUsd, 'USD', _inputCurrency);

    final headerTitlePrefix =
    _tr(widget.isWithdraw ? 'Withdraw from' : 'Deposit to');
    final cardNameTranslated = _tr(widget.wallet.name);
    final confirmPrefix =
    _tr(widget.isWithdraw ? 'Confirm Withdraw' : 'Confirm Deposit');

    return SingleChildScrollView(
      key: const ValueKey('form-view'),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white38,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: actionColor.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.4)),
                  ),
                  child: Icon(
                    widget.isWithdraw
                        ? Icons.outbox_outlined
                        : Icons.add_circle_outline,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$headerTitlePrefix $cardNameTranslated',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_tr('Available')}: ${widget.isBalanceVisible ? _fmtMoney(widget.wallet.displayBalance, walletCur) : '$hiddenSymbol ••••••'}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Daily Limit Info Pill (00:00–23:59 Phnom Penh)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.22)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      '${_tr('Daily max')}: ${_fmtMoney(_maxDailyUsd, 'USD')}',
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
                        '${_tr('Left today')}: ${_fmtMoney(remainingDisplay, _inputCurrency)}',
                        maxLines: 1,
                        style: TextStyle(
                          color: remainingTodayUsd <= 0
                              ? Colors.red.shade200
                              : widget.buttonGreen,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Amount + Currency Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _topSpanLabel('Amount'),
                      _gradientField(
                        borderColor:
                        hasError ? Colors.redAccent : Colors.white,
                        child: TextFormField(
                          controller: _amountCtrl,
                          autofocus: true,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d+\.?\d{0,2}')),
                          ],
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: hasError
                                ? Colors.red.shade200
                                : Colors.white,
                          ),
                          validator: (val) {
                            final parsed = double.tryParse(val?.trim() ?? '');
                            if (parsed == null || parsed <= 0) {
                              return _tr('Enter > 0');
                            }
                            final cardAmt = _computeCardAmount(parsed);
                            if (walletCur == 'USD' && cardAmt < 0.01) {
                              return _tr('Min 40 KHR');
                            }
                            if (cardAmt <= 0) {
                              return _tr('Amount too small');
                            }
                            if (widget.isWithdraw &&
                                cardAmt >
                                    widget.wallet.displayBalance + 0.0001) {
                              return _tr('Insufficient balance');
                            }
                            final reqUsd =
                            _convertMoney(parsed, _inputCurrency, 'USD');
                            if (reqUsd > remainingTodayUsd + 0.0001) {
                              return _tr('Exceeds daily limit');
                            }
                            return null;
                          },
                          decoration: _cleanDecoration(
                            _inputCurrency == 'KHR'
                                ? '${_tr('e.g.')} 40000'
                                : '${_tr('e.g.')} 25.00',
                            prefixIcon: Padding(
                              padding: EdgeInsets.only(
                                left: 14,
                                right: 6,
                                top: _inputCurrency == 'KHR' ? 15 : 12,
                              ),
                              child: Text(
                                _inputCurrency == 'KHR' ? 'KHR' : '\$',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: _inputCurrency == 'KHR' ? 13 : 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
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
                          dropdownColor: const Color(0xFF1B3A1B),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down,
                              color: Colors.white70),
                          decoration: _cleanDecoration(_tr('Currency')),
                          items: const [
                            DropdownMenuItem(value: 'USD', child: Text('USD')),
                            DropdownMenuItem(value: 'KHR', child: Text('KHR')),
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

            // Live Conversion Preview (Responsive, zero overflow)
            if (_inputCurrency != walletCur) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.24),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasError
                        ? Colors.redAccent.withOpacity(0.75)
                        : widget.buttonGreen.withOpacity(0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _conversionRow(
                      '${_tr('Converted to')} $walletCur (${_tr('Card')}):',
                      _fmtMoney(convertedToCard, walletCur),
                      hasError ? Colors.red.shade200 : widget.buttonGreen,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_tr('Rate')}: 4,000 KHR = \$1.00 USD',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (rawEntered > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _conversionRow(
                  '${_tr('Equivalent in')} $otherCur:',
                  _fmtMoney(equivalentOther, otherCur),
                  Colors.white,
                ),
              ),
            ],

            // Warning Banners (Insufficient Balance / Daily Limit / Min Amount)
            if (isInsufficient) ...[
              const SizedBox(height: 10),
              _warningBanner(
                '${_tr('Insufficient balance. Available')}: ${_fmtMoney(widget.wallet.displayBalance, walletCur)}',
              ),
            ] else if (isExceedsDailyLimit) ...[
              const SizedBox(height: 10),
              _warningBanner(
                '${_tr(widget.isWithdraw ? 'Daily withdrawal limit is' : 'Daily deposit limit is')} ${_fmtMoney(dailyLimitDisplay, _inputCurrency)}/${_tr('day')} (00:00–23:59 ${_tr('Phnom Penh')}). ${_tr('Remaining today')}: ${_fmtMoney(remainingDisplay, _inputCurrency)}.',
              ),
            ] else if (isTooSmall) ...[
              const SizedBox(height: 10),
              _warningBanner(_tr('Minimum 40 KHR when converting to USD.')),
            ],
            const SizedBox(height: 12),

            // Date & Time (Real-Time)
            _topSpanLabel('Date & Time', rightTag: 'KhmerREX'),
            AbsorbPointer(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.24),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.45), width: 1.2),
                ),
                child: TextFormField(
                  controller: _dateCtrl,
                  readOnly: true,
                  canRequestFocus: false,
                  enableInteractiveSelection: false,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: _cleanDecoration(
                    _tr('Date & Time'),
                    prefixIcon: Icon(
                      Icons.schedule_rounded,
                      color: Colors.white.withOpacity(0.75),
                      size: 19,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Description
            _topSpanLabel('Description (Optional)'),
            _gradientField(
              child: TextFormField(
                controller: _descriptionCtrl,
                maxLines: 2,
                minLines: 1,
                maxLength: 255,
                textInputAction: TextInputAction.done,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _cleanDecoration(
                  _tr(widget.isWithdraw
                      ? 'e.g., ATM cash withdrawal, emergency cash...'
                      : 'e.g., Cash deposit, salary top-up...'),
                  prefixIcon: Icon(
                    Icons.notes_rounded,
                    color: Colors.white.withOpacity(0.75),
                    size: 19,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            FilledButton(
              onPressed: canSubmit ? _submit : null,
              style: FilledButton.styleFrom(
                backgroundColor: actionColor,
                disabledBackgroundColor: Colors.white.withOpacity(0.18),
                disabledForegroundColor: Colors.white54,
                padding:
                const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                side: BorderSide(
                  color: canSubmit ? Colors.white : Colors.white38,
                  width: 1.5,
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
                  : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  isInsufficient
                      ? _tr('Insufficient Balance')
                      : isExceedsDailyLimit
                      ? _tr('Exceeds Daily Limit')
                      : (rawEntered > 0
                      ? '$confirmPrefix (${_fmtMoney(convertedToCard, walletCur)})'
                      : '$confirmPrefix ($walletCur)'),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: canSubmit ? Colors.white : Colors.white60,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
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
}