import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/translation_provider.dart';
import '../../transaction/models/transaction_model.dart';
import '../../transaction/providers/transaction_providers.dart';
import '../../transaction/screens/transaction_detail_screen.dart';
import '../../goal/data/goal_repository.dart';
import '../../goal/models/goal_model.dart';
import '../../budget/data/budget_repository.dart';
import '../../budget/models/budget_model.dart';
import '../../notifications/data/notification_repository.dart';
import '../models/wallet_model.dart';
import '../providers/wallet_provider.dart';
import '../widgets/wallet_card.dart';
import 'create_wallet_screen.dart';
import 'wallet_carousel.dart';
import '../../qr/screens/my_qr_screen.dart';

const double _detailKhrPerUsdRate = 4000.0;

String _fmtDetailMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

double _convertDetailMoney(
    double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) return amount;
  if (from == 'KHR' && to == 'USD') return amount / _detailKhrPerUsdRate;
  if (from == 'USD' && to == 'KHR') return amount * _detailKhrPerUsdRate;
  return amount;
}

class WalletDetailScreen extends ConsumerStatefulWidget {
  final int walletId;
  const WalletDetailScreen({super.key, required this.walletId});

  @override
  ConsumerState<WalletDetailScreen> createState() => _WalletDetailScreenState();
}

class _WalletDetailScreenState extends ConsumerState<WalletDetailScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  static const List<String> _txFilters = [
    'All',
    'Deposit',
    'Withdraw',
    'Goal',
    'Budget',
    'Returned',
    'Transfer',
  ];

  String _selectedTxFilter = 'All';

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  bool _matchesTxFilter(TransactionItem t, String filter) {
    final type = t.type.toUpperCase();
    final cat = (t.category ?? '').trim().toLowerCase();
    final desc = (t.description ?? '').trim().toLowerCase();

    switch (filter) {
      case 'Deposit':
        return type == 'DEPOSIT' || cat == 'deposit';
      case 'Withdraw':
        return type == 'WITHDRAWAL' || cat == 'withdrawal';
      case 'Goal':
        return cat == 'saving goal';
      case 'Budget':
        return cat == 'budget' || desc.startsWith('budget:');
      case 'Returned':
        return cat == 'goal refund' ||
            cat == 'budget refund' ||
            desc.contains('returned') ||
            desc.contains('refund');
      case 'Transfer':
        return t.isTransfer ||
            type == 'TRANSFER' ||
            type == 'PAYMENT' ||
            cat.contains('transfer');
      case 'All':
      default:
        return true;
    }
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive
              ? Colors.white.withOpacity(0.92)
              : Colors.black.withOpacity(0.28),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive ? Colors.white : Colors.white.withOpacity(0.4),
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
    final walletAsync = ref.watch(walletsProvider);
    final wallets = walletAsync.valueOrNull ?? const <Wallet>[];
    final currentWallet =
        wallets.where((w) => w.id == widget.walletId).firstOrNull ??
            (wallets.isNotEmpty ? wallets.first : null);
    final nativeCurrency = currentWallet?.currency.toUpperCase() ?? 'USD';
    final viewCurrency =
    (ref.watch(homeDisplayCurrencyProvider) ?? nativeCurrency)
        .toUpperCase();

    final goals = ref.watch(goalsProvider).valueOrNull ?? const <SavingGoal>[];
    final budgets = ref.watch(budgetsProvider).valueOrNull ?? const <Budget>[];
    final isBalanceVisible = ref.watch(homeBalanceVisibleProvider);
    final currentLang = ref.watch(localeProvider).languageCode;
    final dateLocale = currentLang == 'km' ? 'km' : 'en_US';

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const TrText(
          'Card Details',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _currencyPill(
                  label: '\$',
                  isActive: viewCurrency == 'USD',
                  onTap: () => ref
                      .read(homeDisplayCurrencyProvider.notifier)
                      .state = 'USD',
                ),
                const SizedBox(width: 6),
                _currencyPill(
                  label: 'KHR',
                  isActive: viewCurrency == 'KHR',
                  onTap: () => ref
                      .read(homeDisplayCurrencyProvider.notifier)
                      .state = 'KHR',
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => toggleHomeBalanceVisibility(context, ref),
            icon: Icon(
              isBalanceVisible
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: Colors.white,
            ),
            tooltip: _tr(isBalanceVisible ? 'Hide Balance' : 'Show Balance'),
          ),
        ],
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
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: walletAsync.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(color: Colors.white)),
              error: (e, _) => Center(
                  child: Text('${_tr('Failed')}: $e',
                      style: const TextStyle(color: Colors.white))),
              data: (wallets) {
                final wallet =
                    wallets.where((w) => w.id == widget.walletId).firstOrNull ??
                        (wallets.isNotEmpty ? wallets.first : null);
                if (wallet == null) {
                  return const Center(
                    child: TrText('Card not found',
                        style: TextStyle(color: Colors.white)),
                  );
                }

                final cardCurrency = wallet.currency.toUpperCase();

                return RefreshIndicator(
                  color: _darkGreen,
                  onRefresh: () async {
                    ref.invalidate(walletsProvider);
                    ref.invalidate(transactionsProvider);
                    ref.invalidate(goalsProvider);
                    ref.invalidate(budgetsProvider);
                    ref.invalidate(notificationsProvider);
                    ref.invalidate(unreadCountProvider);
                  },
                  child: ListView(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, top: 10, bottom: 40),
                    children: [
                      _buildGradientSectionContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: WalletCard(
                                wallet: wallet,
                                selected: true,
                                hideBalance: !isBalanceVisible,
                                displayCurrency: viewCurrency,
                                onDisplayCurrencyChanged: (cur) {
                                  ref
                                      .read(
                                      homeDisplayCurrencyProvider.notifier)
                                      .state = cur;
                                },
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildPrimaryButton(
                                    icon: Icons.qr_code_2,
                                    label: 'Show QR',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            MyQrScreen(walletId: wallet.id),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            CreateWalletScreen(wallet: wallet),
                                      ),
                                    ),
                                    icon: const Icon(Icons.edit,
                                        color: Colors.white, size: 20),
                                    label: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: TrText(
                                        'Edit Card',
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14, horizontal: 16),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(30)),
                                      side: const BorderSide(
                                          color: Colors.white, width: 1.5),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _buildTotalsSection(
                              ref,
                              wallet.id,
                              cardCurrency,
                              viewCurrency,
                              isBalanceVisible,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildGradientSectionContainer(
                        child: _buildPreparationSection(
                          wallet.displayBalance,
                          cardCurrency,
                          viewCurrency,
                          goals,
                          budgets,
                          isBalanceVisible,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildGradientSectionContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: TrText(
                                    'Transaction History',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.2),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.35),
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.history,
                                    color: Colors.white.withOpacity(0.85),
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildFilterBar(
                              ref
                                  .watch(transactionsProvider)
                                  .valueOrNull
                                  ?.where((t) =>
                              t.sourceCardId == wallet.id ||
                                  t.destinationCardId == wallet.id)
                                  .toList() ??
                                  const [],
                            ),
                            const SizedBox(height: 14),
                            _buildTransactionList(
                              context,
                              ref,
                              wallet.id,
                              cardCurrency,
                              viewCurrency,
                              isBalanceVisible,
                              dateLocale,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(List<TransactionItem> cardTxns) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _txFilters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final label = _txFilters[i];
          final selected = _selectedTxFilter == label;
          final count =
              cardTxns.where((t) => _matchesTxFilter(t, label)).length;

          return GestureDetector(
            onTap: () => setState(() => _selectedTxFilter = label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? _buttonGreen : Colors.black.withOpacity(0.24),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? Colors.white
                      : Colors.white.withOpacity(0.35),
                  width: selected ? 1.4 : 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TrText(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight:
                      selected ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(selected ? 0.22 : 0.28),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPreparationSection(
      double cardBalance,
      String cardCurrency,
      String viewCurrency,
      List<SavingGoal> goals,
      List<Budget> budgets,
      bool isBalanceVisible,
      ) {
    final hiddenSymbol = viewCurrency == 'KHR' ? 'KHR' : '\$';
    final displayCardBalance =
    _convertDetailMoney(cardBalance, cardCurrency, viewCurrency);
    final activeGoals = goals.where((g) => !g.isCancelled).toList();
    final totalGoalsFunded = activeGoals
        .where((g) => g.isCountedInSaved)
        .fold<double>(
      0,
          (s, g) =>
      s + _convertDetailMoney(g.currentAmount, g.currency, viewCurrency),
    );
    final totalGoalsRemaining = activeGoals
        .where((g) => g.isPending)
        .fold<double>(
      0,
          (s, g) =>
      s +
          _convertDetailMoney(
            (g.targetAmount - g.currentAmount).clamp(0, g.targetAmount),
            g.currency,
            viewCurrency,
          ),
    );
    final totalBudgets = budgets.fold<double>(
      0,
          (s, b) =>
      s + _convertDetailMoney(b.monthlyLimit, b.currency, viewCurrency),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: TrText(
                'Goals & Budgets Prepared',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              viewCurrency,
              style: TextStyle(
                color: _buttonGreen,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.22),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
          ),
          child: Column(
            children: [
              _prepRow(
                'Main Card Balance',
                isBalanceVisible
                    ? _fmtDetailMoney(displayCardBalance, viewCurrency)
                    : '$hiddenSymbol ••••••',
                Colors.white,
              ),
              const SizedBox(height: 8),
              _prepRow(
                'Funded to Goals (Frozen)',
                isBalanceVisible
                    ? _fmtDetailMoney(totalGoalsFunded, viewCurrency)
                    : '$hiddenSymbol ••••••',
                Colors.lightBlue.shade200,
              ),
              const SizedBox(height: 8),
              _prepRow(
                'Allocated to Budgets (Plan)',
                isBalanceVisible
                    ? _fmtDetailMoney(totalBudgets, viewCurrency)
                    : '$hiddenSymbol ••••••',
                Colors.amber.shade200,
              ),
              const SizedBox(height: 8),
              _prepRow(
                'Still Needed for Active Goals',
                isBalanceVisible
                    ? _fmtDetailMoney(totalGoalsRemaining, viewCurrency)
                    : '$hiddenSymbol ••••••',
                Colors.white70,
              ),
            ],
          ),
        ),
        if (activeGoals.isNotEmpty) ...[
          const SizedBox(height: 14),
          const TrText(
            'Saving Goals',
            style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...activeGoals.map((g) {
            final curAmount =
            _convertDetailMoney(g.currentAmount, g.currency, viewCurrency);
            final tgtAmount =
            _convertDetailMoney(g.targetAmount, g.currency, viewCurrency);
            final goalName = _tr(g.name);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      g.returnedToWallet
                          ? Icons.check_circle_rounded
                          : Icons.flag_rounded,
                      color: g.returnedToWallet
                          ? _buttonGreen
                          : Colors.lightBlueAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        g.returnedToWallet
                            ? '$goalName (${_tr('Returned')})'
                            : goalName,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isBalanceVisible
                              ? '${_fmtDetailMoney(curAmount, viewCurrency)} / ${_fmtDetailMoney(tgtAmount, viewCurrency)}'
                              : '$hiddenSymbol •••• / $hiddenSymbol ••••',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        if (budgets.isNotEmpty) ...[
          const SizedBox(height: 10),
          const TrText(
            'Budgets',
            style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...budgets.map((b) {
            final limitAmt =
            _convertDetailMoney(b.monthlyLimit, b.currency, viewCurrency);
            final catLabel = b.category == 'Overall'
                ? _tr('Overall Budget')
                : _tr(b.category);
            final periodLabel = _tr(b.periodType);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.pie_chart_rounded,
                        color: Colors.amberAccent, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$catLabel ($periodLabel)',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isBalanceVisible
                          ? _fmtDetailMoney(limitAmt, viewCurrency)
                          : '$hiddenSymbol ••••',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _prepRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TrText(
            label,
            style:
            TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 13),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
              color: valueColor, fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildGradientSectionContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildPrimaryButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: Colors.white, size: 20),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: TrText(
          label,
          maxLines: 1,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: _buttonGreen,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        side: const BorderSide(color: Colors.white, width: 1.5),
        elevation: 0,
      ),
    );
  }

  Widget _buildTotalsSection(
      WidgetRef ref,
      int walletId,
      String cardCurrency,
      String viewCurrency,
      bool isBalanceVisible,
      ) {
    final async = ref.watch(transactionsProvider);
    final items = async.valueOrNull ?? const <TransactionItem>[];
    final hiddenSymbol = viewCurrency == 'KHR' ? 'KHR' : '\$';

    double income = 0, expense = 0;
    for (final t in items) {
      if (t.destinationCardId == walletId && t.isIncome) income += t.amount;
      if (t.sourceCardId == walletId && t.isExpense) expense += t.amount;
    }

    final displayIncome =
    _convertDetailMoney(income, cardCurrency, viewCurrency);
    final displayExpense =
    _convertDetailMoney(expense, cardCurrency, viewCurrency);

    return Row(
      children: [
        _buildStatCard(
          'Income',
          isBalanceVisible
              ? _fmtDetailMoney(displayIncome, viewCurrency)
              : '$hiddenSymbol ••••',
          const Color(0xFF8CE06C),
          Icons.arrow_downward_rounded,
        ),
        const SizedBox(width: 12),
        _buildStatCard(
          'Expense',
          isBalanceVisible
              ? _fmtDetailMoney(displayExpense, viewCurrency)
              : '$hiddenSymbol ••••',
          const Color(0xFFFF7B7B),
          Icons.arrow_upward_rounded,
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String amount, Color accentColor, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.22),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.35), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 14, color: accentColor),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: TrText(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                amount,
                style: TextStyle(
                  color: accentColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionList(
      BuildContext context,
      WidgetRef ref,
      int walletId,
      String cardCurrency,
      String viewCurrency,
      bool isBalanceVisible,
      String dateLocale,
      ) {
    final async = ref.watch(transactionsProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      ),
      error: (e, _) =>
          Text('${_tr('Failed')}: $e', style: const TextStyle(color: Colors.white)),
      data: (items) {
        final list = items
            .where((t) =>
        (t.sourceCardId == walletId ||
            t.destinationCardId == walletId) &&
            _matchesTxFilter(t, _selectedTxFilter))
            .toList();

        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Column(
                children: [
                  Icon(Icons.receipt_long,
                      size: 48, color: Colors.white.withOpacity(0.35)),
                  const SizedBox(height: 12),
                  TrText(
                    _selectedTxFilter == 'All'
                        ? 'No transactions yet.'
                        : 'No $_selectedTxFilter transactions.',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.7), fontSize: 15),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final t = list[index];
            return _buildTxTile(
              context,
              t,
              walletId,
              cardCurrency,
              viewCurrency,
              isBalanceVisible,
              dateLocale,
            );
          },
        );
      },
    );
  }

  Widget _buildTxTile(
      BuildContext context,
      TransactionItem t,
      int walletId,
      String cardCurrency,
      String viewCurrency,
      bool isBalanceVisible,
      String dateLocale,
      ) {
    final isDebit = t.sourceCardId == walletId;
    final hiddenSymbol = viewCurrency == 'KHR' ? 'KHR' : '\$';
    final sign = isDebit ? '-' : '+';
    final displayAmount =
    _convertDetailMoney(t.amount, cardCurrency, viewCurrency);
    final accentColor =
    isDebit ? const Color(0xFFFF7B7B) : const Color(0xFF8CE06C);
    final type = t.type.toUpperCase();
    final cat = (t.category ?? '').toLowerCase();

    final IconData tileIcon = cat == 'saving goal'
        ? Icons.flag_rounded
        : (cat == 'goal refund' || cat == 'budget refund')
        ? Icons.keyboard_return_rounded
        : cat == 'budget'
        ? Icons.pie_chart_rounded
        : type == 'DEPOSIT'
        ? Icons.add_circle_outline_rounded
        : type == 'WITHDRAWAL'
        ? Icons.outbox_outlined
        : (t.isTransfer ||
        type == 'TRANSFER' ||
        type == 'PAYMENT')
        ? Icons.swap_horiz_rounded
        : (isDebit
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded);

    final catLabel = _tr(t.category ?? t.type);

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TransactionDetailScreen(transactionId: t.id),
        ),
      ),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.22),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.16),
                shape: BoxShape.circle,
                border:
                Border.all(color: accentColor.withOpacity(0.4), width: 1),
              ),
              child: Icon(
                tileIcon,
                color: accentColor,
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TrText(
                    t.description ?? t.category ?? t.type,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$catLabel · ${DateFormat('dd MMM yyyy · HH:mm', dateLocale).format(t.txnDate)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.65),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              isBalanceVisible
                  ? '$sign${_fmtDetailMoney(displayAmount, viewCurrency)}'
                  : '$sign$hiddenSymbol ••••',
              style: TextStyle(
                color: accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}