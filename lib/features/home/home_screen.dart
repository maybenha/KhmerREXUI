import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/localization/translation_provider.dart';
import '../wallet/providers/wallet_provider.dart';
import '../wallet/screens/wallet_carousel.dart';
import '../wallet/screens/wallet_detail_screen.dart';
import '../transaction/providers/transaction_providers.dart';
import '../transaction/models/transaction_model.dart';
import '../transaction/screens/create_transaction_screen.dart';
import '../transaction/screens/transaction_detail_screen.dart';
import '../goal/data/goal_repository.dart';
import '../goal/screens/goal_screen.dart';
import '../budget/data/budget_repository.dart';
import '../budget/models/budget_model.dart';
import '../budget/screens/budget_screen.dart';
import '../analytics/screens/analytics_screen.dart';
import '../notifications/data/notification_repository.dart';
import '../notifications/services/notification_voice_service.dart';
import 'panha_screen.dart';
import '../ads/providers/ad_provider.dart';
import '../ads/widgets/ad_carousel_section.dart';

const double _homeKhrPerUsdRate = 4000.0;

String _fmtHomeMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

double _convertHomeMoney(
    double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) return amount;
  if (from == 'KHR' && to == 'USD') return amount / _homeKhrPerUsdRate;
  if (from == 'USD' && to == 'KHR') return amount * _homeKhrPerUsdRate;
  return amount;
}

Widget _homeCurrencyPill({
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
          color: isActive ? const Color(0xFF1B3A1B) : Colors.white70,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

/// Bubbles up to MainShell when the user clicks or scrolls HomeScreen content.
class CollapseSongPopupNotification extends Notification {
  const CollapseSongPopupNotification();
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  final Set<int> _knownOverBudgetIds = {};
  List<Budget> _pendingOverBudgets = [];
  bool _initialised = false;
  bool _isOverPopupOpen = false;

  late final AnimationController _glassTwinkleCtrl;

  @override
  void initState() {
    super.initState();
    _glassTwinkleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6500),
    )..repeat();
  }

  @override
  void dispose() {
    _glassTwinkleCtrl.dispose();
    super.dispose();
  }

  void _collapseSongPopupIfOpen() {
    const CollapseSongPopupNotification().dispatch(context);
  }

  Future<void> _pushScreen(Widget page) async {
    _collapseSongPopupIfOpen();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
    if (!mounted) return;

    if (_pendingOverBudgets.isNotEmpty && !_isOverPopupOpen) {
      final pending = List<Budget>.from(_pendingOverBudgets);
      _pendingOverBudgets.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _isOverPopupOpen) return;
        if (ModalRoute.of(context)?.isCurrent == true) {
          _showBudgetOverPopup(pending);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const [];
    final txns =
        ref.watch(transactionsProvider).valueOrNull ?? const <TransactionItem>[];
    final goals = ref.watch(goalsProvider).valueOrNull ?? const [];
    final budgetsAsync = ref.watch(budgetsProvider);
    final budgets = budgetsAsync.valueOrNull ?? const <Budget>[];
    final isBalanceVisible = ref.watch(homeBalanceVisibleProvider);

    ref.listen<AsyncValue<List<Budget>>>(budgetsProvider, (prev, next) {
      final list = next.valueOrNull;
      if (list == null) return;

      if (!_initialised) {
        _initialised = true;
        _knownOverBudgetIds.addAll(list.where((b) => b.isOver).map((b) => b.id));
        return;
      }

      final newlyOver = list
          .where((b) => b.isOver && !_knownOverBudgetIds.contains(b.id))
          .toList();

      _knownOverBudgetIds
          .removeWhere((id) => list.every((b) => b.id != id || !b.isOver));

      if (newlyOver.isNotEmpty) {
        for (final b in newlyOver) {
          _knownOverBudgetIds.add(b.id);
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _isOverPopupOpen) return;
          if (ModalRoute.of(context)?.isCurrent != true) {
            _pendingOverBudgets = newlyOver;
            return;
          }
          _showBudgetOverPopup(newlyOver);
        });
      }
    });

    final mainCard = wallets.isNotEmpty ? wallets.first : null;
    final cardCurrency = mainCard?.currency.toUpperCase() ?? 'USD';
    final viewCurrency =
    (ref.watch(homeDisplayCurrencyProvider) ?? cardCurrency).toUpperCase();
    final hiddenSymbol = viewCurrency == 'KHR' ? 'KHR' : '\$';
    final totalBalance = _convertHomeMoney(
      mainCard?.displayBalance ?? 0.0,
      cardCurrency,
      viewCurrency,
    );

    final now = DateTime.now();
    final monthTxns = txns
        .where((t) => t.txnDate.year == now.year && t.txnDate.month == now.month)
        .toList();
    final monthIncome = _convertHomeMoney(
      monthTxns
          .where((t) => t.isIncome)
          .fold<double>(0, (s, t) => s + t.amount),
      cardCurrency,
      viewCurrency,
    );
    final monthExpense = _convertHomeMoney(
      monthTxns
          .where((t) => t.isExpense)
          .fold<double>(0, (s, t) => s + t.amount),
      cardCurrency,
      viewCurrency,
    );

    final totalGoalsFunded = goals
        .where((g) => g.isCountedInSaved)
        .fold<double>(
      0,
          (s, g) => s + _convertHomeMoney(g.currentAmount, g.currency, viewCurrency),
    );
    final totalBudgetsSet = budgets.fold<double>(
      0,
          (s, b) => s + _convertHomeMoney(b.monthlyLimit, b.currency, viewCurrency),
    );
    final totalOver = budgets.fold<double>(
      0,
          (s, b) => s + _convertHomeMoney(b.overBy, b.currency, viewCurrency),
    );
    final scrollBottomPadding =
    math.max(110.0, MediaQuery.of(context).padding.bottom + 24.0);

    final balanceTitlePrefix =
        ref.watch(translatedTextProvider('Main Card Balance')).valueOrNull ??
            'Main Card Balance';
    final overBudgetPrefix =
        ref.watch(translatedTextProvider('Over budget by')).valueOrNull ??
            'Over budget by';

    return Scaffold(
      backgroundColor: _darkGreen,
      resizeToAvoidBottomInset: false,
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _collapseSongPopupIfOpen(),
        child: Stack(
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
                    _darkGreen.withOpacity(0.88),
                    _darkGreen.withOpacity(0.70),
                    _lightGreen.withOpacity(0.40),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
            IgnorePointer(
              child: Opacity(
                opacity: 0.24,
                child: CustomPaint(
                  painter: _BeachWavePainter(),
                  size: Size.infinite,
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(walletsProvider);
                  ref.invalidate(transactionsProvider);
                  ref.invalidate(goalsProvider);
                  ref.invalidate(budgetsProvider);
                  ref.invalidate(notificationsProvider);
                  ref.invalidate(unreadCountProvider);
                  ref.invalidate(activeAdsProvider);
                },
                color: _darkGreen,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.depth == 0 &&
                        ((notification is ScrollStartNotification &&
                            notification.dragDetails != null) ||
                            (notification is ScrollUpdateNotification &&
                                (notification.scrollDelta ?? 0).abs() > 1.0))) {
                      _collapseSongPopupIfOpen();
                    }
                    return false;
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 10,
                      bottom: scrollBottomPadding,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    _gradientStart.withOpacity(0.92),
                                    _gradientEnd.withOpacity(0.92),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: 0.26,
                                child: CustomPaint(
                                  painter: _BeachWavePainter(),
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.82),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.28),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                )
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const WalletCarousel(),
                                const SizedBox(height: 20),

                                _TwinkleGlassCard(
                                  animation: _glassTwinkleCtrl,
                                  phaseOffset: 0.0,
                                  borderRadius: 22,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 14,
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _quick(
                                            context,
                                            imagePath:
                                            'assets/images/income.png',
                                            label: 'Income',
                                            orbPhase: 0.05,
                                            fallbackIcon: Icons.add,
                                            fallbackColor:
                                            Colors.green.shade300,
                                            onTap: () =>
                                                _go(context, TxKind.income),
                                          ),
                                          _quick(
                                            context,
                                            imagePath:
                                            'assets/images/expense.png',
                                            label: 'Expense',
                                            orbPhase: 0.20,
                                            fallbackIcon: Icons.remove,
                                            fallbackColor: Colors.red.shade300,
                                            onTap: () =>
                                                _go(context, TxKind.expense),
                                          ),
                                          _quick(
                                            context,
                                            imagePath:
                                            'assets/images/transfer.png',
                                            label: 'Transfer',
                                            orbPhase: 0.35,
                                            fallbackIcon: Icons.swap_horiz,
                                            fallbackColor: Colors.blue.shade300,
                                            onTap: () =>
                                                _go(context, TxKind.transfer),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _quick(
                                            context,
                                            imagePath:
                                            'assets/images/budget.png',
                                            label: 'Budget',
                                            subtitle: 'Set daily budget',
                                            orbPhase: 0.50,
                                            fallbackIcon:
                                            Icons.pie_chart_outline,
                                            fallbackColor:
                                            Colors.amber.shade300,
                                            onTap: () => _pushScreen(
                                              const BudgetScreen(),
                                            ),
                                          ),
                                          _quick(
                                            context,
                                            imagePath:
                                            'assets/images/saving_goal.png',
                                            label: 'Saving Goal',
                                            orbPhase: 0.65,
                                            fallbackIcon: Icons.flag_outlined,
                                            fallbackColor: Colors.teal.shade300,
                                            onTap: () => _pushScreen(
                                              const GoalScreen(),
                                            ),
                                          ),
                                          _quick(
                                            context,
                                            imagePath:
                                            'assets/images/analytic.png',
                                            label: 'Analytic',
                                            orbPhase: 0.80,
                                            fallbackIcon: Icons.insights,
                                            fallbackColor:
                                            Colors.purple.shade200,
                                            onTap: () => _pushScreen(
                                              const AnalyticsScreen(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),

                                _TwinkleGlassCard(
                                  animation: _glassTwinkleCtrl,
                                  phaseOffset: 0.38,
                                  borderRadius: 22,
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '$balanceTitlePrefix ($viewCurrency)',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color: Colors.white70,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _homeCurrencyPill(
                                                label: '\$',
                                                isActive: viewCurrency == 'USD',
                                                onTap: () => ref
                                                    .read(homeDisplayCurrencyProvider
                                                    .notifier)
                                                    .state = 'USD',
                                              ),
                                              const SizedBox(width: 6),
                                              _homeCurrencyPill(
                                                label: 'KHR',
                                                isActive: viewCurrency == 'KHR',
                                                onTap: () => ref
                                                    .read(homeDisplayCurrencyProvider
                                                    .notifier)
                                                    .state = 'KHR',
                                              ),
                                              const SizedBox(width: 10),
                                              GestureDetector(
                                                onTap: () =>
                                                    toggleHomeBalanceVisibility(
                                                        context, ref),
                                                child: Icon(
                                                  isBalanceVisible
                                                      ? Icons.visibility_outlined
                                                      : Icons
                                                      .visibility_off_outlined,
                                                  color: Colors.white
                                                      .withOpacity(0.85),
                                                  size: 20,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          isBalanceVisible
                                              ? _fmtHomeMoney(
                                              totalBalance, viewCurrency)
                                              : '$hiddenSymbol ••••••',
                                          style: const TextStyle(
                                            fontSize: 32,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _allocationPill(
                                              Icons.flag_outlined,
                                              'Goals Funded',
                                              isBalanceVisible
                                                  ? _fmtHomeMoney(
                                                  totalGoalsFunded,
                                                  viewCurrency)
                                                  : '$hiddenSymbol ••••',
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: _allocationPill(
                                              Icons.pie_chart_outline,
                                              'Budgets Set',
                                              isBalanceVisible
                                                  ? _fmtHomeMoney(
                                                  totalBudgetsSet,
                                                  viewCurrency)
                                                  : '$hiddenSymbol ••••',
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (totalOver > 0) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade700
                                                .withOpacity(0.25),
                                            borderRadius:
                                            BorderRadius.circular(10),
                                            border: Border.all(
                                                color: Colors.red.shade300
                                                    .withOpacity(0.75)),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.warning_amber_rounded,
                                                  size: 16,
                                                  color: Colors.red.shade300),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  isBalanceVisible
                                                      ? '$overBudgetPrefix ${_fmtHomeMoney(totalOver, viewCurrency)}'
                                                      : '$overBudgetPrefix $hiddenSymbol ••••',
                                                  style: TextStyle(
                                                    color: Colors.red.shade200,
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
                                      Divider(
                                          color: Colors.white.withOpacity(0.22),
                                          height: 1),
                                      const SizedBox(height: 14),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildSummaryItem(
                                              'Income',
                                              isBalanceVisible
                                                  ? _fmtHomeMoney(
                                                  monthIncome, viewCurrency)
                                                  : '$hiddenSymbol ••••',
                                              Colors.green.shade300,
                                              Icons.arrow_downward_rounded,
                                            ),
                                          ),
                                          Container(
                                              width: 1,
                                              height: 40,
                                              color: Colors.white
                                                  .withOpacity(0.2)),
                                          Expanded(
                                            child: _buildSummaryItem(
                                              'Expense',
                                              isBalanceVisible
                                                  ? _fmtHomeMoney(
                                                  monthExpense, viewCurrency)
                                                  : '$hiddenSymbol ••••',
                                              Colors.red.shade300,
                                              Icons.arrow_upward_rounded,
                                              alignEnd: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const AdCarouselSection(),
                                const SizedBox(height: 16),

                                _buildInnerSection(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Flexible(
                                            child: TrText(
                                              'Recent Transactions',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (mainCard != null)
                                            GestureDetector(
                                              onTap: () => _pushScreen(
                                                WalletDetailScreen(
                                                    walletId: mainCard.id),
                                              ),
                                              child: TrText(
                                                'See All',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: _buttonGreen,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      if (txns.isEmpty)
                                        const Padding(
                                          padding: EdgeInsets.symmetric(
                                              vertical: 20),
                                          child: Center(
                                            child: TrText(
                                              'No transactions yet',
                                              style: TextStyle(
                                                  color: Colors.white54),
                                            ),
                                          ),
                                        )
                                      else
                                        ...txns.take(5).map((t) {
                                          final isDebit = t.isExpense ||
                                              (mainCard != null &&
                                                  t.sourceCardId ==
                                                      mainCard.id &&
                                                  t.destinationCardId == null);
                                          final color = isDebit
                                              ? Colors.red.shade300
                                              : Colors.green.shade300;
                                          final sign = isDebit ? '-' : '+';
                                          final icon = t.category ==
                                              'Saving Goal'
                                              ? Icons.flag_rounded
                                              : t.category == 'Budget'
                                              ? Icons.pie_chart_rounded
                                              : (isDebit
                                              ? Icons
                                              .arrow_upward_rounded
                                              : Icons
                                              .arrow_downward_rounded);
                                          final catLabel = ref
                                              .watch(translatedTextProvider(
                                              t.category ?? t.type))
                                              .valueOrNull ??
                                              (t.category ?? t.type);
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 12),
                                            child: InkWell(
                                              onTap: () => _pushScreen(
                                                TransactionDetailScreen(
                                                    transactionId: t.id),
                                              ),
                                              borderRadius:
                                              BorderRadius.circular(12),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    padding:
                                                    const EdgeInsets.all(
                                                        10),
                                                    decoration: BoxDecoration(
                                                      color: color
                                                          .withOpacity(0.15),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Icon(icon,
                                                        color: color, size: 20),
                                                  ),
                                                  const SizedBox(width: 14),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .start,
                                                      children: [
                                                        TrText(
                                                          t.description ??
                                                              t.category ??
                                                              t.type,
                                                          style:
                                                          const TextStyle(
                                                            fontWeight:
                                                            FontWeight.w600,
                                                            fontSize: 14,
                                                            color: Colors.white,
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text(
                                                          '$catLabel · ${DateFormat('dd MMM, HH:mm').format(t.txnDate)}',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: Colors.white
                                                                .withOpacity(
                                                                0.6),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Text(
                                                    isBalanceVisible
                                                        ? '$sign${_fmtHomeMoney(_convertHomeMoney(t.amount, cardCurrency, viewCurrency), viewCurrency)}'
                                                        : '$sign$hiddenSymbol ••••',
                                                    style: TextStyle(
                                                      color: color,
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            _AnimatedPanhaButton(
              darkGreen: _darkGreen,
              lightGreen: _lightGreen,
              buttonGreen: _buttonGreen,
              onTap: () => _pushScreen(const PanhaScreen()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showBudgetOverPopup(List<Budget> overs) async {
    if (_isOverPopupOpen) return;
    _isOverPopupOpen = true;

    final first = overs.first;
    final over = first.overBy;

    ref.read(notificationVoiceServiceProvider).announceIfEnabled(
      ref.read(voiceSettingsProvider),
      title: 'Over budget',
      body: '${first.category} ${_fmtHomeMoney(over, first.currency)} over',
    );

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierColor: Colors.black.withOpacity(0.55),
        builder: (ctx) => _BudgetOverPopup(
          budgets: overs,
          gradientStart: _gradientStart,
          gradientEnd: _gradientEnd,
          buttonGreen: _buttonGreen,
        ),
      );
    } finally {
      _isOverPopupOpen = false;
    }
  }

  Widget _allocationPill(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.28)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  label,
                  style: const TextStyle(color: Colors.white60, fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInnerSection({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.24),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.22), width: 1.0),
      ),
      child: child,
    );
  }

  Widget _quick(
      BuildContext context, {
        required String imagePath,
        required String label,
        String? subtitle,
        required double orbPhase,
        required IconData fallbackIcon,
        required Color fallbackColor,
        required VoidCallback onTap,
      }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _GlassTwinkleOrb(
                animation: _glassTwinkleCtrl,
                phaseOffset: orbPhase,
                size: 66,
                child: Image.asset(
                  imagePath,
                  width: 34,
                  height: 34,
                  errorBuilder: (_, __, ___) =>
                      Icon(fallbackIcon, color: fallbackColor, size: 34),
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: TrText(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.28),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.75),
                      width: 0.95,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TrText(
                      subtitle,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItem(
      String label, String amount, Color color, IconData icon,
      {bool alignEnd = false}) {
    return Column(
      crossAxisAlignment:
      alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment:
          alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: TrText(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            amount,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  void _go(BuildContext context, TxKind kind) {
    _pushScreen(CreateTransactionScreen(kind: kind));
  }
}

class _BeachWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          Color(0xFF0A7D82),
          Color(0xFF2FA877),
          Color(0xFF7AD46A),
          Color(0xFFEEF7B8),
        ],
        stops: [0.0, 0.36, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    final wave1 = Path()
      ..moveTo(0, size.height * 0.14)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.10,
        size.width * 0.18,
        size.height * 0.78,
        size.width * 0.68,
        size.height * 0.90,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      wave1,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            const Color(0xFF056B74).withOpacity(0.55),
            const Color(0xFF3CC184).withOpacity(0.25),
          ],
        ).createShader(rect),
    );

    final wave2 = Path()
      ..moveTo(size.width * 0.08, 0)
      ..cubicTo(
        size.width * 0.48,
        size.height * 0.04,
        size.width * 0.24,
        size.height * 0.74,
        size.width * 0.88,
        size.height * 0.92,
      )
      ..lineTo(size.width, size.height * 0.96)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      wave2,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF8BE272).withOpacity(0.32),
            const Color(0xFF1A9686).withOpacity(0.38),
          ],
        ).createShader(rect),
    );

    final wave3 = Path()
      ..moveTo(size.width * 0.32, 0)
      ..cubicTo(
        size.width * 0.86,
        size.height * 0.06,
        size.width * 0.72,
        size.height * 0.62,
        size.width,
        size.height * 0.76,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      wave3,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            const Color(0xFFF6FBC4).withOpacity(0.52),
            const Color(0xFF9DE67E).withOpacity(0.18),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TwinkleGlassCard extends StatelessWidget {
  final Animation<double> animation;
  final double phaseOffset;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const _TwinkleGlassCard({
    required this.animation,
    required this.phaseOffset,
    required this.borderRadius,
    required this.padding,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, innerChild) {
            final t = (animation.value + phaseOffset) % 1.0;
            final glowPulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(borderRadius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.15),
                    Colors.black.withOpacity(0.22),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withOpacity(0.32 + 0.16 * glowPulse),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.04 + 0.05 * glowPulse),
                    blurRadius: 14,
                    spreadRadius: 0.5,
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _PopupTwinkleSheenPainter(progress: t),
                foregroundPainter: _PopupTwinkleRimPainter(
                  progress: t,
                  borderRadius: borderRadius,
                ),
                child: Padding(
                  padding: padding,
                  child: innerChild,
                ),
              ),
            );
          },
          child: child,
        ),
      ),
    );
  }
}

class _GlassTwinkleOrb extends StatelessWidget {
  final Animation<double> animation;
  final double phaseOffset;
  final double size;
  final Widget child;

  const _GlassTwinkleOrb({
    required this.animation,
    required this.phaseOffset,
    required this.size,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, innerChild) {
        final t = (animation.value + phaseOffset) % 1.0;
        final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);
        final sweep = t < 0.42 ? Curves.easeInOut.transform(t / 0.42) : -1.0;

        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.28 + 0.08 * pulse),
                Colors.white.withOpacity(0.08),
              ],
            ),
            border: Border.all(
              color: Colors.white.withOpacity(0.45 + 0.35 * pulse),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withOpacity(0.08 + 0.14 * pulse),
                blurRadius: 10 + 4 * pulse,
                spreadRadius: 0.5,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 0,
                  left: 6,
                  right: 6,
                  height: size * 0.44,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(size),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withOpacity(0.28),
                          Colors.white.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                if (sweep >= 0.0)
                  Positioned.fill(
                    child: Transform.translate(
                      offset: Offset(-size + sweep * size * 2.2, 0),
                      child: Transform.rotate(
                        angle: -0.45,
                        child: Container(
                          width: 18,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.0),
                                Colors.white.withOpacity(0.28),
                                Colors.white.withOpacity(0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 9,
                  right: 11,
                  child: Opacity(
                    opacity: 0.25 + 0.65 * pulse,
                    child: Container(
                      width: 4.5,
                      height: 4.5,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                innerChild!,
              ],
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _BudgetOverPopup extends ConsumerStatefulWidget {
  final List<Budget> budgets;
  final Color gradientStart;
  final Color gradientEnd;
  final Color buttonGreen;

  const _BudgetOverPopup({
    required this.budgets,
    required this.gradientStart,
    required this.gradientEnd,
    required this.buttonGreen,
  });

  @override
  ConsumerState<_BudgetOverPopup> createState() => _BudgetOverPopupState();
}

class _BudgetOverPopupState extends ConsumerState<_BudgetOverPopup>
    with TickerProviderStateMixin {
  static const _totalSeconds = 10;
  static const String _badgeAsset = 'assets/images/KhmerREX.png';

  late final AnimationController _pulse;
  late final AnimationController _twinkle;
  Timer? _autoClose;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _twinkle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();

    _autoClose = Timer(const Duration(seconds: _totalSeconds), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _autoClose?.cancel();
    _pulse.dispose();
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double panelRadius = 28.0;
    final limitLabel =
        ref.watch(translatedTextProvider('Limit')).valueOrNull ?? 'Limit';
    final spentLabel =
        ref.watch(translatedTextProvider('Spent')).valueOrNull ?? 'Spent';
    final autoClosesLabel =
        ref.watch(translatedTextProvider('Auto-closes in')).valueOrNull ??
            'Auto-closes in';
    final secondsLabel =
        ref.watch(translatedTextProvider('seconds')).valueOrNull ?? 'seconds';

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 34),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(panelRadius),
              boxShadow: [
                BoxShadow(
                  color: widget.buttonGreen.withOpacity(0.24),
                  blurRadius: 34,
                  spreadRadius: 2,
                  offset: const Offset(0, 12),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.40),
                  blurRadius: 30,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(panelRadius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: AnimatedBuilder(
                  animation: _twinkle,
                  builder: (context, innerChild) {
                    final t = _twinkle.value;
                    final glowPulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);

                    return Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(panelRadius),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.lerp(widget.gradientStart, Colors.white, 0.10)!
                                .withOpacity(0.88),
                            widget.gradientEnd.withOpacity(0.94),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white
                              .withOpacity(0.45 + 0.22 * glowPulse),
                          width: 1.35,
                        ),
                      ),
                      child: CustomPaint(
                        painter: _PopupTwinkleSheenPainter(progress: t),
                        foregroundPainter: _PopupTwinkleRimPainter(
                          progress: t,
                          borderRadius: panelRadius,
                        ),
                        child: innerChild,
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 46, 20, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: TrText(
                            'Notification',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Center(
                          child: TrText(
                            'You have gone past the plan. Please spend within your limit.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.82),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 220),
                          child: SingleChildScrollView(
                            child: Column(
                              children: widget.budgets.map((b) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.11),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.28),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.pie_chart_rounded,
                                          color: Colors.amber.shade200,
                                          size: 22),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            TrText(
                                              b.category,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '$limitLabel ${_fmtHomeMoney(b.monthlyLimit, b.currency)} · $spentLabel ${_fmtHomeMoney(b.spentThisMonth, b.currency)}',
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withOpacity(0.75),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade600
                                              .withOpacity(0.85),
                                          borderRadius:
                                          BorderRadius.circular(8),
                                          border: Border.all(
                                            color:
                                            Colors.white.withOpacity(0.45),
                                            width: 0.9,
                                          ),
                                        ),
                                        child: Text(
                                          '+${_fmtHomeMoney(b.overBy, b.currency)}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _confirmButton(
                                label: 'Confirm',
                                onTap: () => Navigator.of(context).maybePop(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _closeOutlinedButton(
                                label: 'Close',
                                onTap: () => Navigator.of(context).maybePop(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '$autoClosesLabel $_totalSeconds $secondsLabel',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final scale = 0.96 + (_pulse.value * 0.08);
                final glow = 0.30 + (_pulse.value * 0.35);
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [
                          Colors.white,
                          Color(0xFFE9F8E2),
                        ],
                      ),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.95), width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: widget.buttonGreen.withOpacity(glow),
                          blurRadius: 22,
                          spreadRadius: 4,
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Image.asset(
                          _badgeAsset,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.notifications_active_rounded,
                            color: widget.gradientEnd,
                            size: 30,
                          ),
                        ),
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

  Widget _confirmButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.buttonGreen,
            borderRadius: BorderRadius.circular(18),
            border:
            Border.all(color: Colors.white.withOpacity(0.9), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: widget.buttonGreen.withOpacity(0.40),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: TrText(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }

  Widget _closeOutlinedButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border:
            Border.all(color: Colors.white.withOpacity(0.60), width: 1.4),
          ),
          child: TrText(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

class _PopupTwinkleSheenPainter extends CustomPainter {
  final double progress;

  const _PopupTwinkleSheenPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final frostPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.14),
          Colors.white.withOpacity(0.03),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, frostPaint);

    if (progress < 0.55) {
      final eased = Curves.easeInOut.transform(progress / 0.55);
      final sweepPos = -1.6 + eased * 3.2;
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment(sweepPos - 0.75, -1.0),
          end: Alignment(sweepPos + 0.75, 1.0),
          colors: [
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.10),
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.0),
          ],
          stops: const [0.0, 0.22, 0.5, 0.78, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, sheenPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PopupTwinkleSheenPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _PopupTwinkleRimPainter extends CustomPainter {
  final double progress;
  final double borderRadius;

  const _PopupTwinkleRimPainter({
    required this.progress,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.65),
      Radius.circular(borderRadius - 0.65),
    );
    final angle = progress * 2 * math.pi;

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(angle),
        colors: [
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.62),
          const Color(0xFFD6FFBF).withOpacity(0.42),
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.35),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.09, 0.17, 0.28, 0.54, 0.66, 0.78],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _PopupTwinkleRimPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class _AnimatedPanhaButton extends StatefulWidget {
  final Color darkGreen;
  final Color lightGreen;
  final Color buttonGreen;
  final VoidCallback onTap;

  const _AnimatedPanhaButton({
    required this.darkGreen,
    required this.lightGreen,
    required this.buttonGreen,
    required this.onTap,
  });

  @override
  State<_AnimatedPanhaButton> createState() => _AnimatedPanhaButtonState();
}

class _AnimatedPanhaButtonState extends State<_AnimatedPanhaButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final ValueNotifier<Offset> _pos =
  ValueNotifier<Offset>(const Offset(16.0, 114.0));

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4800),
    )..repeat();
  }

  @override
  void dispose() {
    _pos.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final minBottom = math.max(108.0, media.padding.bottom + 10.0);
    final maxBottom = math.max(minBottom, size.height - 210.0);

    return ValueListenableBuilder<Offset>(
      valueListenable: _pos,
      builder: (context, pos, child) {
        final effectiveRight = pos.dx.clamp(8.0, size.width - 94.0);
        final effectiveBottom = pos.dy.clamp(minBottom, maxBottom);

        return Positioned(
          right: effectiveRight,
          bottom: effectiveBottom,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTap: widget.onTap,
            onPanUpdate: (details) {
              final nextRight =
              (_pos.value.dx - details.delta.dx).clamp(8.0, size.width - 94.0);
              final nextBottom =
              (_pos.value.dy - details.delta.dy).clamp(minBottom, maxBottom);
              _pos.value = Offset(nextRight, nextBottom);
            },
            child: child,
          ),
        );
      },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = _ctrl.value;
          final floatY = -4.0 * math.sin(t * 2 * math.pi);
          final waveAngle = 0.05 * math.sin(t * 2 * math.pi);
          final glow = 0.5 + 0.5 * math.cos(t * 2 * math.pi);

          return Transform.translate(
            offset: Offset(0, floatY),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: waveAngle,
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.green, width: 2.2),
                      boxShadow: [
                        BoxShadow(
                          color: widget.buttonGreen
                              .withOpacity(0.35 + 0.25 * glow),
                          blurRadius: 12 + 6 * glow,
                          spreadRadius: 1 + 2 * glow,
                          blurStyle: BlurStyle.outer,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
                        child: Image.asset(
                          'assets/images/KhmerREX.png',
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomCenter,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.smart_toy_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
                  decoration: BoxDecoration(
                    color: widget.darkGreen.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.85), width: 1.1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Panha',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}