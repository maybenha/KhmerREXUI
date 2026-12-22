import 'dart:async';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/translation_provider.dart';
import '../../../core/widget/no_internet_view.dart';
import '../data/budget_repository.dart';
import '../models/budget_model.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../transaction/providers/transaction_providers.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/services/notification_voice_service.dart';

const double _budgetKhrPerUsd = 4000.0;

String _fmtBudgetMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

double _convertBudgetMoney(
    double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) return amount;
  if (from == 'KHR' && to == 'USD') return amount / _budgetKhrPerUsd;
  if (from == 'USD' && to == 'KHR') return amount * _budgetKhrPerUsd;
  return amount;
}

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});
  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen>
    with WidgetsBindingObserver {
  final _darkGreen = const Color(0xFF1B3A1B);
  final _lightGreen = const Color(0xFF6BB558);
  final _buttonGreen = const Color(0xFF7AC35D);
  final _gradientStart = const Color(0xFF41592B);
  final _gradientEnd = const Color(0xFF334E32);

  DateTime _focusedMonth = DateTime.now();
  DateTime? _selectedDay = DateTime.now();
  String _periodFilter = 'ALL';
  Timer? _liveTimer;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  String get _dateLocale =>
      ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncLive();
    });

    _liveTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
      final isResumed =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      if (isCurrent && isResumed) {
        _syncLive();
      }
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _syncLive();
    }
  }

  Future<void> _syncLive() async {
    await ref.read(budgetsProvider.notifier).silentRefresh();
    if (!mounted) return;
    ref.refresh(walletsProvider.future).catchError((_) => const []);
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

  Widget _frostedGlassCard({
    required Widget child,
    double radius = 24,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(_gradientStart, Colors.white, 0.14)!
                    .withOpacity(0.55),
                _gradientEnd.withOpacity(0.68),
              ],
            ),
            border: Border.all(
              color: Colors.white.withOpacity(0.42),
              width: 1.25,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _frostedPopupShell({
    required Widget child,
    double radius = 26,
    EdgeInsetsGeometry padding = const EdgeInsets.all(20),
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(_gradientStart, Colors.white, 0.10)!
                    .withOpacity(0.88),
                _gradientEnd.withOpacity(0.94),
              ],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withOpacity(0.55),
              width: 1.35,
            ),
            boxShadow: [
              BoxShadow(
                color: _buttonGreen.withOpacity(0.18),
                blurRadius: 28,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 26,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _greenActionButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
    IconData? icon,
  }) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _buttonGreen,
        disabledBackgroundColor: _buttonGreen.withOpacity(0.5),
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        side: BorderSide(color: Colors.white.withOpacity(0.88), width: 1.3),
      ),
      child: loading
          ? const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Colors.white,
        ),
      )
          : Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TrText(
                label,
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _outlinedStrokeButton({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
        side: BorderSide(color: Colors.white.withOpacity(0.60), width: 1.35),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TrText(
                label,
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gradientField({required Widget child, double radius = 12}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withOpacity(0.45), width: 1.15),
      ),
      child: child,
    );
  }

  Widget _topSpanLabel(String text, {String? rightTag, bool translate = true}) {
    final style = TextStyle(
      color: Colors.white.withOpacity(0.9),
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2, right: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: translate
                ? TrText(text, style: style, overflow: TextOverflow.ellipsis)
                : Text(text, style: style, overflow: TextOverflow.ellipsis),
          ),
          if (rightTag != null) ...[
            const SizedBox(width: 8),
            TrText(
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

  String _budgetTitle(Budget b) =>
      b.category == 'Overall' ? _tr('Overall Budget') : _tr(b.category);

  DateTime _computeEndDate(DateTime start, String periodType) {
    final s = DateUtils.dateOnly(start);
    if (periodType == 'WEEK') return s.add(const Duration(days: 6));
    if (periodType == 'MONTH') return s.add(const Duration(days: 29));
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(budgetsProvider);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const [];
    final mainCard = wallets.isNotEmpty ? wallets.first : null;
    final cardCurrency = mainCard?.currency.toUpperCase() ?? 'USD';
    final viewCurrency =
    (ref.watch(homeDisplayCurrencyProvider) ?? cardCurrency).toUpperCase();
    final totalBalance = _convertBudgetMoney(
      mainCard?.displayBalance ?? 0.0,
      cardCurrency,
      viewCurrency,
    );

    return Scaffold(
      backgroundColor: _darkGreen,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Row(
          children: [
            const Flexible(
              child: TrText(
                'Budgets',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _buttonGreen.withOpacity(0.22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _buttonGreen.withOpacity(0.8)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _buttonGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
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
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddDialog(context, ref),
        backgroundColor: _buttonGreen,
        shape: const CircleBorder(
            side: BorderSide(color: Colors.white, width: 1.5)),
        elevation: 6,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/farm_background.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: _darkGreen)),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _darkGreen.withOpacity(0.90),
                  _darkGreen.withOpacity(0.74),
                  _lightGreen.withOpacity(0.42),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          IgnorePointer(
            child: Opacity(
              opacity: 0.22,
              child: CustomPaint(
                painter: _BudgetBeachWavePainter(),
                size: Size.infinite,
              ),
            ),
          ),
          SafeArea(
            child: async.when(
              skipLoadingOnRefresh: true,
              skipLoadingOnReload: true,
              loading: () => const Center(
                  child: CircularProgressIndicator(color: Colors.white)),
              error: (e, _) => isNetworkError(e)
                  ? NoInternetView(
                onRetry: () => ref.invalidate(budgetsProvider),
              )
                  : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          color: Colors.redAccent, size: 64),
                      const SizedBox(height: 16),
                      const TrText(
                        'Server Error',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      TrText(
                        friendlyErrorMessage(e),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 14),
                      ),
                      const SizedBox(height: 24),
                      _greenActionButton(
                        label: 'Try Again',
                        icon: Icons.refresh,
                        onPressed: () => ref.invalidate(budgetsProvider),
                      ),
                    ],
                  ),
                ),
              ),
              data: (budgets) {
                final filtered = _periodFilter == 'ALL'
                    ? budgets
                    : budgets
                    .where((b) => b.periodType == _periodFilter)
                    .toList();
                final totalPlanned =
                budgets.where((b) => !b.refunded).fold<double>(
                  0,
                      (s, b) =>
                  s +
                      _convertBudgetMoney(
                          b.monthlyLimit, b.currency, viewCurrency),
                );
                final totalSpent =
                budgets.where((b) => !b.refunded).fold<double>(
                  0,
                      (s, b) =>
                  s +
                      _convertBudgetMoney(
                          b.spentThisMonth, b.currency, viewCurrency),
                );

                return RefreshIndicator(
                  color: Colors.white,
                  backgroundColor: _darkGreen,
                  onRefresh: () async {
                    await _syncLive();
                    ref.invalidate(transactionsProvider);
                    ref.invalidate(notificationsProvider);
                    ref.invalidate(unreadCountProvider);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(
                        left: 12, right: 12, top: 10, bottom: 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _balanceBanner(totalBalance, totalPlanned, totalSpent,
                            viewCurrency),
                        const SizedBox(height: 12),
                        _calendarCard(budgets, viewCurrency),
                        const SizedBox(height: 12),
                        _filterChips(),
                        const SizedBox(height: 12),
                        if (filtered.isEmpty)
                          _emptyState(context, ref)
                        else
                          ...filtered.map((b) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _budgetTile(
                                  context, ref, b, viewCurrency))),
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

  Widget _balanceBanner(
      double total, double totalPlanned, double totalSpent, String currency) {
    return _frostedGlassCard(
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_tr('Main Card Available')} ($currency)',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _fmtBudgetMoney(total, currency),
                    maxLines: 1,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const TrText('Planned / Spent',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${_fmtBudgetMoney(totalPlanned, currency)} · ${_fmtBudgetMoney(totalSpent, currency)}',
                    maxLines: 1,
                    style: TextStyle(
                        color: Colors.amber.shade200,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendarCard(List<Budget> budgets, String viewCurrency) {
    final locale = _dateLocale;
    // Mon Jan 1 2024..Sun Jan 7 2024 for localized short weekday labels
    final weekdayLabels = List.generate(7, (i) {
      if (locale == 'km') {
        return DateFormat.E('km').format(DateTime(2024, 1, 1 + i));
      }
      return const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i];
    });

    return _frostedGlassCard(
      radius: 24,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Colors.white),
                onPressed: () => setState(() => _focusedMonth =
                    DateTime(_focusedMonth.year, _focusedMonth.month - 1)),
              ),
              Text(DateFormat('MMMM yyyy', locale).format(_focusedMonth),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: Colors.white),
                onPressed: () => setState(() => _focusedMonth =
                    DateTime(_focusedMonth.year, _focusedMonth.month + 1)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: weekdayLabels
                .map((d) => Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(d,
                      maxLines: 1,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ))
                .toList(),
          ),
          const SizedBox(height: 6),
          _calendarGrid(budgets, viewCurrency),
        ],
      ),
    );
  }

  Widget _calendarGrid(List<Budget> budgets, String viewCurrency) {
    final first = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leading = (first.weekday - 1) % 7;
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();
    final today = DateTime.now();

    return Column(
      children: List.generate(rows, (r) {
        return Row(
          children: List.generate(7, (c) {
            final idx = r * 7 + c;
            final dayNum = idx - leading + 1;
            if (dayNum < 1 || dayNum > daysInMonth) {
              return const Expanded(child: SizedBox(height: 64));
            }
            final date =
            DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);

            final dayBudgets = budgets
                .where((b) =>
            !date.isBefore(DateUtils.dateOnly(b.periodStart)) &&
                !date.isAfter(DateUtils.dateOnly(b.periodEnd)))
                .toList();

            final isSelected = _selectedDay != null &&
                DateUtils.isSameDay(_selectedDay, date);
            final isToday = DateUtils.isSameDay(today, date);
            final anyOver = dayBudgets.any((b) => b.isOver);
            final totalOver = dayBudgets.fold<double>(
              0,
                  (s, b) =>
              s + _convertBudgetMoney(b.overBy, b.currency, viewCurrency),
            );

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() => _selectedDay = date);
                  if (dayBudgets.isNotEmpty) {
                    _showDayBudgetsDetail(
                        context, ref, date, dayBudgets, viewCurrency);
                  }
                },
                child: Container(
                  height: 64,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _buttonGreen.withOpacity(0.45)
                        : isToday
                        ? Colors.white.withOpacity(0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? Border.all(color: Colors.white, width: 1.5)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$dayNum',
                          style: TextStyle(
                              color: isToday ? _buttonGreen : Colors.white,
                              fontWeight: isToday
                                  ? FontWeight.w900
                                  : FontWeight.w500,
                              fontSize: 14)),
                      if (dayBudgets.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(
                              top: 4, left: 2, right: 2),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: anyOver
                                  ? Colors.red.shade700.withOpacity(0.85)
                                  : _buttonGreen.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              anyOver
                                  ? '+${_fmtBudgetMoney(totalOver, viewCurrency)} ${_tr('over')}'
                                  : (dayBudgets.length > 1
                                  ? '${_tr(dayBudgets.first.periodType)} +${dayBudgets.length - 1}'
                                  : _tr(dayBudgets.first.periodType)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: anyOver
                                      ? Colors.red.shade100
                                      : Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  Widget _filterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ['ALL', 'DAY', 'WEEK', 'MONTH'].map((f) {
          final sel = _periodFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: TrText(f),
              selected: sel,
              onSelected: (_) => setState(() => _periodFilter = f),
              backgroundColor: _darkGreen,
              selectedColor: Colors.white,
              labelStyle: TextStyle(
                  color: sel ? _darkGreen : Colors.white,
                  fontWeight: sel ? FontWeight.bold : FontWeight.normal),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.white.withOpacity(0.5)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _deleteBudget(WidgetRef ref, Budget b) async {
    await ref.read(budgetsProvider.notifier).deleteBudget(b.id);
    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadCountProvider);
    ref.read(notificationVoiceServiceProvider).announceIfEnabled(
      ref.read(voiceSettingsProvider),
      type: 'BUDGET',
      title: 'Budget Deleted',
      body:
      'Removed ${_budgetTitle(b)} (${_fmtBudgetMoney(b.monthlyLimit, b.currency)})',
    );
  }

  Widget _budgetTile(
      BuildContext context, WidgetRef ref, Budget b, String viewCurrency) {
    final pct = b.displayPercent;
    final over = _convertBudgetMoney(b.overBy, b.currency, viewCurrency);
    final limitDisplay =
    _convertBudgetMoney(b.monthlyLimit, b.currency, viewCurrency);
    final spentDisplay =
    _convertBudgetMoney(b.spentThisMonth, b.currency, viewCurrency);

    final color = b.isOver
        ? Colors.red.shade300
        : b.effectivePercentage >= 90
        ? Colors.orange.shade300
        : b.effectivePercentage >= 75
        ? Colors.amber.shade300
        : Colors.green.shade300;

    final periodLabel = _formatPeriodLabel(b);

    return Dismissible(
      key: ValueKey(b.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context, b),
      background: Container(
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
            color: Colors.red.shade700,
            borderRadius: BorderRadius.circular(24)),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) async {
        try {
          await _deleteBudget(ref, b);
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: TrText(
                      'Failed to delete: ${friendlyErrorMessage(e)}')),
            );
          }
        }
      },
      child: GestureDetector(
        onTap: () => _showDetailSheet(context, ref, b),
        child: _frostedGlassCard(
          radius: 24,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(
                            child: Text(_budgetTitle(b),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: TrText(b.periodType,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold)),
                          ),
                          if (b.isComplete) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (b.isOver
                                      ? Colors.red.shade300
                                      : Colors.green.shade300)
                                      .withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: b.isOver
                                        ? Colors.red.shade300
                                        : Colors.green.shade300,
                                  ),
                                ),
                                child: Text(
                                    b.isOver
                                        ? '${_tr('OVER BY')} ${_fmtBudgetMoney(over, viewCurrency)}'
                                        : _tr('COMPLETE'),
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: b.isOver
                                            ? Colors.red.shade300
                                            : Colors.green.shade300,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 2),
                        Text(periodLabel,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.65),
                                fontSize: 12)),
                        if (b.description != null &&
                            b.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          TrText(
                            b.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.78),
                                fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color.withOpacity(0.5)),
                    ),
                    child: Text(
                        '${(b.displayPercent * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: pct.toDouble(),
                  backgroundColor: Colors.white.withOpacity(0.12),
                  color: color,
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        b.isOver
                            ? '${_fmtBudgetMoney(limitDisplay, viewCurrency)} + ${_fmtBudgetMoney(over, viewCurrency)} ${_tr('over')}'
                            : _fmtBudgetMoney(spentDisplay, viewCurrency),
                        maxLines: 1,
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${_tr('of')} ${_fmtBudgetMoney(limitDisplay, viewCurrency)}',
                        maxLines: 1,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.65),
                            fontSize: 13),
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
  }

  String _formatPeriodLabel(Budget b) {
    final locale = _dateLocale;
    if (b.periodType == 'DAY') {
      return DateFormat('dd MMM yyyy', locale).format(b.periodStart);
    }
    if (b.periodType == 'WEEK') {
      return '${DateFormat('dd MMM', locale).format(b.periodStart)} – ${DateFormat('dd MMM yyyy', locale).format(b.periodEnd)} (7 ${_tr('days')})';
    }
    return '${DateFormat('dd MMM', locale).format(b.periodStart)} – ${DateFormat('dd MMM yyyy', locale).format(b.periodEnd)} (30 ${_tr('days')})';
  }

  Widget _emptyState(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: _frostedGlassCard(
        radius: 24,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.pie_chart_outline,
                size: 48, color: Colors.white54),
            const SizedBox(height: 12),
            const TrText('No budgets yet',
                style: TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 16),
            _greenActionButton(
              label: 'Create budget',
              icon: Icons.add,
              onPressed: () => _openAddDialog(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  void _showDayBudgetsDetail(
      BuildContext context,
      WidgetRef ref,
      DateTime date,
      List<Budget> budgets,
      String viewCurrency,
      ) {
    final locale = _dateLocale;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      isScrollControlled: true,
      barrierColor: Colors.black54,
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: _frostedPopupShell(
            radius: 28,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: Colors.white38,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${_tr('Budgets on')} ${DateFormat('dd MMM yyyy', locale).format(date)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: SingleChildScrollView(
                    child: Column(
                      children: budgets.map((b) {
                        final over = _convertBudgetMoney(
                            b.overBy, b.currency, viewCurrency);
                        final limitDisplay = _convertBudgetMoney(
                            b.monthlyLimit, b.currency, viewCurrency);
                        final spentDisplay = _convertBudgetMoney(
                            b.spentThisMonth, b.currency, viewCurrency);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.11),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: b.isOver
                                    ? Colors.red.shade300
                                    : Colors.white.withOpacity(0.32)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                        '${_budgetTitle(b)} (${_tr(b.periodType)})',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  if (b.isComplete)
                                    Text(
                                        b.isOver
                                            ? '${_tr('OVER')} ${_fmtBudgetMoney(over, viewCurrency)}'
                                            : _tr('COMPLETE'),
                                        style: TextStyle(
                                            color: b.isOver
                                                ? Colors.red.shade300
                                                : Colors.green.shade300,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold)),
                                ],
                              ),
                              if (b.description != null &&
                                  b.description!.isNotEmpty)
                                TrText(b.description!,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12)),
                              const SizedBox(height: 6),
                              Text(
                                  '${_tr('Limit')}: ${_fmtBudgetMoney(limitDisplay, viewCurrency)}',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13)),
                              Text(
                                  '${_tr('Spent')}: ${_fmtBudgetMoney(spentDisplay, viewCurrency)}',
                                  style: TextStyle(
                                      color: b.isOver
                                          ? Colors.red.shade300
                                          : Colors.orangeAccent,
                                      fontSize: 13)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _outlinedStrokeButton(
                        label: 'Close',
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: _greenActionButton(
                        label: 'Add Budget',
                        icon: Icons.add,
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _openAddDialog(context, ref, initialDate: date);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openAddDialog(
      BuildContext context,
      WidgetRef ref, {
        DateTime? initialDate,
      }) async {
    final formKey = GlobalKey<FormState>();
    final limitCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    String periodType = 'MONTH';
    String currency = 'USD';
    bool convertToUsd = true;
    DateTime periodStart =
    DateUtils.dateOnly(initialDate ?? _selectedDay ?? DateTime.now());
    bool saving = false;
    String? errorMsg;

    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Consumer(
              builder: (ctx, dialogRef, _) {
                String dTr(String t) =>
                    dialogRef.watch(translatedTextProvider(t)).valueOrNull ?? t;
                final locale =
                dialogRef.watch(localeProvider).languageCode == 'km'
                    ? 'km'
                    : 'en_US';
                final periodEnd = _computeEndDate(periodStart, periodType);
                final rawEntered = double.tryParse(limitCtrl.text.trim()) ?? 0.0;
                final convertedUsd = rawEntered / _budgetKhrPerUsd;

                return Dialog(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  insetPadding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 20),
                  child: _frostedPopupShell(
                    radius: 26,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const TrText('New Budget',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20)),
                          const SizedBox(height: 4),
                          const TrText(
                            'Set an overall spending limit (no card deduction). KHR amounts can be converted to USD or kept in KHR.',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 11.5),
                          ),
                          const SizedBox(height: 16),
                          Form(
                            key: formKey,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          _topSpanLabel('Limit Money'),
                                          _gradientField(
                                            child: TextFormField(
                                              controller: limitCtrl,
                                              onChanged: (_) =>
                                                  setDialogState(() {}),
                                              keyboardType: const TextInputType
                                                  .numberWithOptions(
                                                  decimal: true),
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .allow(RegExp(
                                                    r'^\d+\.?\d{0,2}')),
                                              ],
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold),
                                              decoration: _inputDecoration(
                                                currency == 'KHR'
                                                    ? '${dTr('e.g.')} 400000'
                                                    : '${dTr('e.g.')} 100.00',
                                              ),
                                              validator: (v) {
                                                final parsed = double.tryParse(
                                                    v?.trim() ?? '');
                                                if (parsed == null ||
                                                    parsed <= 0) {
                                                  return dTr('Enter > 0');
                                                }
                                                if (currency == 'KHR' &&
                                                    convertToUsd &&
                                                    (parsed /
                                                        _budgetKhrPerUsd) <
                                                        0.01) {
                                                  return dTr('Min 40 KHR');
                                                }
                                                return null;
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          _topSpanLabel('Currency'),
                                          _gradientField(
                                            child: DropdownButtonFormField<
                                                String>(
                                              value: currency,
                                              dropdownColor: _darkGreen,
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold),
                                              isExpanded: true,
                                              icon: const Icon(
                                                  Icons.arrow_drop_down,
                                                  color: Colors.white70),
                                              decoration: _inputDecoration(
                                                  dTr('Currency')),
                                              items: ['USD', 'KHR']
                                                  .map((c) => DropdownMenuItem(
                                                  value: c,
                                                  child: Text(c,
                                                      overflow: TextOverflow
                                                          .ellipsis)))
                                                  .toList(),
                                              onChanged: (v) {
                                                if (v != null) {
                                                  setDialogState(
                                                          () => currency = v);
                                                }
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (currency == 'KHR') ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.24),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color:
                                          _buttonGreen.withOpacity(0.65)),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Flexible(
                                              child: TrText(
                                                'Converted to USD (4,000 KHR = \$1):',
                                                style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 11),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment:
                                                Alignment.centerRight,
                                                child: Text(
                                                  _fmtBudgetMoney(
                                                      convertedUsd, 'USD'),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: _buttonGreen,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _budgetChoicePill(
                                                label: 'Convert to USD',
                                                selected: convertToUsd,
                                                onTap: () => setDialogState(
                                                        () => convertToUsd = true),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _budgetChoicePill(
                                                label: 'Keep in KHR',
                                                selected: !convertToUsd,
                                                onTap: () => setDialogState(
                                                        () => convertToUsd = false),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                _topSpanLabel(
                                    'Budget Period (Daily / Weekly / Monthly)'),
                                _gradientField(
                                  child: DropdownButtonFormField<String>(
                                    value: periodType,
                                    dropdownColor: _darkGreen,
                                    style: const TextStyle(color: Colors.white),
                                    isExpanded: true,
                                    icon: const Icon(Icons.arrow_drop_down,
                                        color: Colors.white70),
                                    decoration:
                                    _inputDecoration(dTr('Period')),
                                    items: const [
                                      DropdownMenuItem(
                                          value: 'DAY',
                                          child: TrText('Daily (1 Day)')),
                                      DropdownMenuItem(
                                          value: 'WEEK',
                                          child: TrText('Weekly (7 Days)')),
                                      DropdownMenuItem(
                                          value: 'MONTH',
                                          child: TrText('Monthly (30 Days)')),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) {
                                        setDialogState(() => periodType = v);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (periodType == 'DAY') ...[
                                  _topSpanLabel('Budget Date',
                                      rightTag: '1 Day'),
                                  _gradientField(
                                    child: InkWell(
                                      onTap: () async {
                                        final picked = await showDatePicker(
                                          context: ctx,
                                          initialDate: periodStart,
                                          firstDate: DateTime(2020),
                                          lastDate: DateTime(2100),
                                        );
                                        if (picked != null) {
                                          setDialogState(() => periodStart =
                                              DateUtils.dateOnly(picked));
                                        }
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 14),
                                        child: Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              DateFormat('dd MMM yyyy', locale)
                                                  .format(periodStart),
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600),
                                            ),
                                            const Icon(Icons.calendar_today,
                                                color: Colors.white70,
                                                size: 18),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  Row(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            _topSpanLabel('Start Date'),
                                            _gradientField(
                                              child: InkWell(
                                                onTap: () async {
                                                  final picked =
                                                  await showDatePicker(
                                                    context: ctx,
                                                    initialDate: periodStart,
                                                    firstDate: DateTime(2020),
                                                    lastDate: DateTime(2100),
                                                  );
                                                  if (picked != null) {
                                                    setDialogState(() =>
                                                    periodStart =
                                                        DateUtils.dateOnly(
                                                            picked));
                                                  }
                                                },
                                                child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 12,
                                                      vertical: 14),
                                                  child: Row(
                                                    mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          DateFormat(
                                                              'dd MMM yyyy',
                                                              locale)
                                                              .format(
                                                              periodStart),
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style:
                                                          const TextStyle(
                                                              color: Colors
                                                                  .white,
                                                              fontSize: 13,
                                                              fontWeight:
                                                              FontWeight
                                                                  .w600),
                                                        ),
                                                      ),
                                                      const Icon(
                                                          Icons.calendar_today,
                                                          color: Colors.white70,
                                                          size: 16),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            _topSpanLabel(
                                              'End Date',
                                              rightTag: periodType == 'WEEK'
                                                  ? '7 Days'
                                                  : '30 Days',
                                            ),
                                            Container(
                                              padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 14),
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withOpacity(0.24),
                                                borderRadius:
                                                BorderRadius.circular(12),
                                                border: Border.all(
                                                    color: Colors.white
                                                        .withOpacity(0.45),
                                                    width: 1.2),
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                MainAxisAlignment
                                                    .spaceBetween,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      DateFormat('dd MMM yyyy',
                                                          locale)
                                                          .format(periodEnd),
                                                      overflow:
                                                      TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withOpacity(0.9),
                                                        fontSize: 13,
                                                        fontWeight:
                                                        FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                  Icon(Icons.lock_outline,
                                                      color: Colors.white
                                                          .withOpacity(0.65),
                                                      size: 16),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 12),
                                _topSpanLabel('Description (Optional)'),
                                _gradientField(
                                  child: TextFormField(
                                    controller: descCtrl,
                                    maxLength: 255,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: _inputDecoration(
                                        dTr('e.g. Monthly living budget')),
                                  ),
                                ),
                                if (errorMsg != null) ...[
                                  const SizedBox(height: 8),
                                  TrText(errorMsg!,
                                      style: TextStyle(
                                          color: Colors.red.shade300,
                                          fontSize: 12)),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _outlinedStrokeButton(
                                  label: 'Cancel',
                                  onPressed:
                                  saving ? null : () => Navigator.pop(ctx),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _greenActionButton(
                                  label: 'Confirm',
                                  loading: saving,
                                  onPressed: saving
                                      ? null
                                      : () async {
                                    if (!formKey.currentState!
                                        .validate()) {
                                      return;
                                    }
                                    setDialogState(() {
                                      saving = true;
                                      errorMsg = null;
                                    });
                                    try {
                                      final entered = double.parse(
                                          limitCtrl.text.trim());
                                      final resolvedCurrency =
                                      (currency == 'KHR' &&
                                          !convertToUsd)
                                          ? 'KHR'
                                          : 'USD';
                                      final resolvedLimit = (currency ==
                                          'KHR' &&
                                          convertToUsd)
                                          ? double.parse((entered /
                                          _budgetKhrPerUsd)
                                          .toStringAsFixed(2))
                                          : entered;

                                      final desc = descCtrl.text.trim();
                                      final resolvedDesc = (currency ==
                                          'KHR' &&
                                          convertToUsd)
                                          ? (desc.isEmpty
                                          ? 'Converted from ${NumberFormat('#,##0').format(entered)} KHR'
                                          : '$desc (${NumberFormat('#,##0').format(entered)} KHR)')
                                          : (desc.isEmpty ? null : desc);

                                      await ref
                                          .read(budgetsProvider.notifier)
                                          .createBudget(
                                        category: 'Overall',
                                        description: resolvedDesc,
                                        limit: resolvedLimit,
                                        currency: resolvedCurrency,
                                        periodType: periodType,
                                        periodStart: periodStart,
                                      );

                                      ref.invalidate(
                                          notificationsProvider);
                                      ref.invalidate(unreadCountProvider);
                                      ref
                                          .read(
                                          notificationVoiceServiceProvider)
                                          .announceIfEnabled(
                                        ref.read(
                                            voiceSettingsProvider),
                                        type: 'BUDGET',
                                        title: 'Budget Planned',
                                        body:
                                        'Overall ${_fmtBudgetMoney(resolvedLimit, resolvedCurrency)}',
                                      );
                                      if (ctx.mounted) Navigator.pop(ctx);
                                    } catch (e) {
                                      String msg =
                                      friendlyErrorMessage(e);
                                      if (e is DioException &&
                                          e.response?.data is Map &&
                                          (e.response!.data
                                          as Map)['error'] !=
                                              null) {
                                        msg = (e.response!.data
                                        as Map)['error']
                                            .toString();
                                      }
                                      setDialogState(() {
                                        saving = false;
                                        errorMsg = msg;
                                      });
                                    }
                                  },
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
            );
          },
        );
      },
    );
  }

  Widget _budgetChoicePill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _buttonGreen : Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? Colors.white : Colors.white.withOpacity(0.35),
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: TrText(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDetailSheet(
      BuildContext context, WidgetRef ref, Budget b) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      isScrollControlled: true,
      barrierColor: Colors.black54,
      builder: (sheetCtx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            String sTr(String t) =>
                sheetRef.watch(translatedTextProvider(t)).valueOrNull ?? t;

            final liveList = sheetRef.watch(budgetsProvider).valueOrNull ??
                const <Budget>[];
            final liveBudget =
                liveList.where((item) => item.id == b.id).firstOrNull ?? b;
            final wallets =
                sheetRef.watch(walletsProvider).valueOrNull ?? const [];
            final mainCardCur = wallets.isNotEmpty
                ? wallets.first.currency.toUpperCase()
                : liveBudget.currency.toUpperCase();
            final viewCurrency =
            (sheetRef.watch(homeDisplayCurrencyProvider) ?? mainCardCur)
                .toUpperCase();

            final limitDisplay = _convertBudgetMoney(
                liveBudget.monthlyLimit, liveBudget.currency, viewCurrency);
            final spentDisplay = _convertBudgetMoney(
                liveBudget.spentThisMonth, liveBudget.currency, viewCurrency);
            final remainingDisplay = limitDisplay - spentDisplay;
            final overDisplay = _convertBudgetMoney(
                liveBudget.overBy, liveBudget.currency, viewCurrency);

            final pct = liveBudget.displayPercent;
            final statusColor = liveBudget.isOver
                ? Colors.red.shade300
                : liveBudget.effectivePercentage >= 90
                ? Colors.orange.shade300
                : liveBudget.effectivePercentage >= 75
                ? Colors.amber.shade300
                : Colors.green.shade300;

            final titleText = liveBudget.category == 'Overall'
                ? sTr('Overall Budget')
                : sTr(liveBudget.category);

            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: _frostedPopupShell(
                radius: 28,
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: Colors.white38,
                            borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(titleText,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(
                                '${sTr(liveBudget.periodType)} · ${_formatPeriodLabel(liveBudget)}'
                                    '${liveBudget.isComplete ? (liveBudget.isOver ? ' · ${sTr('OVER BUDGET')}' : ' · ${sTr('COMPLETE')}') : ''}',
                                style: TextStyle(
                                    color: liveBudget.isOver
                                        ? Colors.red.shade300
                                        : Colors.white70,
                                    fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: statusColor),
                          ),
                          child: Text(
                              '${(liveBudget.displayPercent * 100).toStringAsFixed(0)}%',
                              style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    if (liveBudget.description != null &&
                        liveBudget.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      TrText(liveBudget.description!,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13)),
                    ],
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: pct.toDouble(),
                        backgroundColor: Colors.white12,
                        color: statusColor,
                        minHeight: 12,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: _statItem(
                              'Spent',
                              _fmtBudgetMoney(spentDisplay, viewCurrency),
                              statusColor),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _statItem(
                              'Limit',
                              _fmtBudgetMoney(limitDisplay, viewCurrency),
                              Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _statItem(
                            overDisplay > 0 ? 'Over by' : 'Remaining',
                            _fmtBudgetMoney(
                                overDisplay > 0
                                    ? overDisplay
                                    : remainingDisplay,
                                viewCurrency),
                            overDisplay > 0
                                ? Colors.red.shade300
                                : Colors.green.shade300,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        if (!liveBudget.refunded)
                          Expanded(
                            child: _outlinedStrokeButton(
                              label: 'Edit',
                              icon: Icons.edit,
                              onPressed: () {
                                Navigator.pop(sheetCtx);
                                _openEditDialog(context, ref, liveBudget);
                              },
                            ),
                          ),
                        if (!liveBudget.refunded) const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            icon: const Icon(Icons.delete, color: Colors.white),
                            label: const TrText('Delete',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.red.shade700,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              side: BorderSide(
                                  color: Colors.white.withOpacity(0.85),
                                  width: 1.2),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: () async {
                              final ok =
                              await _confirmDelete(sheetCtx, liveBudget);
                              if (ok == true) {
                                await _deleteBudget(ref, liveBudget);
                                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              }
                            },
                          ),
                        ),
                      ],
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

  Widget _statItem(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TrText(label,
            style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              maxLines: 1,
              style: TextStyle(
                  color: valueColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
        ),
      ],
    );
  }

  Future<void> _openEditDialog(
      BuildContext context, WidgetRef ref, Budget b) async {
    final formKey = GlobalKey<FormState>();
    final isKhrBudget = b.currency.toUpperCase() == 'KHR';
    final limitCtrl = TextEditingController(
      text: isKhrBudget
          ? b.monthlyLimit.toStringAsFixed(0)
          : b.monthlyLimit.toStringAsFixed(2),
    );
    final descCtrl = TextEditingController(text: b.description ?? '');
    bool saving = false;
    String? errorMsg;

    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Consumer(
            builder: (ctx, dialogRef, _) {
              String dTr(String t) =>
                  dialogRef.watch(translatedTextProvider(t)).valueOrNull ?? t;

              final rawLimit = double.tryParse(limitCtrl.text.trim()) ?? 0.0;
              final otherEquiv = isKhrBudget
                  ? _fmtBudgetMoney(rawLimit / _budgetKhrPerUsd, 'USD')
                  : _fmtBudgetMoney(rawLimit * _budgetKhrPerUsd, 'KHR');
              final titleName = b.category == 'Overall'
                  ? dTr('Overall Budget')
                  : dTr(b.category);

              return Dialog(
                backgroundColor: Colors.transparent,
                elevation: 0,
                insetPadding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: _frostedPopupShell(
                  radius: 26,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('${dTr('Edit')} $titleName',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 20)),
                        const SizedBox(height: 16),
                        Form(
                          key: formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _topSpanLabel('${dTr('Limit')} (${b.currency})',
                                  translate: false),
                              _gradientField(
                                child: TextFormField(
                                  controller: limitCtrl,
                                  onChanged: (_) => setDialogState(() {}),
                                  keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d+\.?\d{0,2}')),
                                  ],
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold),
                                  decoration: _inputDecoration(
                                      '${dTr('Limit')} (${b.currency})'),
                                  validator: (v) {
                                    final parsed = double.tryParse(v ?? '');
                                    if (parsed == null || parsed <= 0) {
                                      return dTr('Enter > 0');
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              if (rawLimit > 0) ...[
                                const SizedBox(height: 6),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${dTr('Equivalent')}: $otherEquiv',
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: _buttonGreen,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              _topSpanLabel('Description'),
                              _gradientField(
                                child: TextFormField(
                                  controller: descCtrl,
                                  maxLength: 255,
                                  style: const TextStyle(color: Colors.white),
                                  decoration:
                                  _inputDecoration(dTr('Description')),
                                ),
                              ),
                              if (errorMsg != null) ...[
                                const SizedBox(height: 6),
                                TrText(errorMsg!,
                                    style: TextStyle(
                                        color: Colors.red.shade300,
                                        fontSize: 12)),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _outlinedStrokeButton(
                                label: 'Cancel',
                                onPressed:
                                saving ? null : () => Navigator.pop(ctx),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _greenActionButton(
                                label: 'Confirm',
                                loading: saving,
                                onPressed: saving
                                    ? null
                                    : () async {
                                  if (!formKey.currentState!.validate()) {
                                    return;
                                  }
                                  setDialogState(() {
                                    saving = true;
                                    errorMsg = null;
                                  });
                                  try {
                                    final newLimit = double.parse(
                                        limitCtrl.text.trim());

                                    await ref
                                        .read(budgetsProvider.notifier)
                                        .updateBudget(
                                      b.id,
                                      limit: newLimit,
                                      description:
                                      descCtrl.text.trim(),
                                    );
                                    ref.invalidate(notificationsProvider);
                                    ref.invalidate(unreadCountProvider);
                                    ref
                                        .read(
                                        notificationVoiceServiceProvider)
                                        .announceIfEnabled(
                                      ref.read(voiceSettingsProvider),
                                      type: 'BUDGET',
                                      title: 'Budget Updated',
                                      body:
                                      '${_budgetTitle(b)} ${_fmtBudgetMoney(newLimit, b.currency)}',
                                    );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                  } catch (e) {
                                    setDialogState(() {
                                      saving = false;
                                      errorMsg = friendlyErrorMessage(e);
                                    });
                                  }
                                },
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
          );
        },
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, Budget b) {
    return showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: _frostedPopupShell(
          radius: 24,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TrText('Delete budget?',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18)),
              const SizedBox(height: 10),
              Text(
                  '${_tr('Remove')} "${_budgetTitle(b)}" (${_formatPeriodLabel(b)})?',
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _outlinedStrokeButton(
                      label: 'Cancel',
                      onPressed: () => Navigator.pop(ctx, false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red.shade700,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        side: BorderSide(
                            color: Colors.white.withOpacity(0.85), width: 1.2),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const TrText('Delete',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
      counterStyle: const TextStyle(color: Colors.white54),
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
}

class _BudgetBeachWavePainter extends CustomPainter {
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