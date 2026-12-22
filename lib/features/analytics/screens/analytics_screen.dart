import 'dart:async';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/translation_provider.dart';
import '../data/analytics_repository.dart';
import '../models/analytics_models.dart';
import '../../transaction/providers/transaction_providers.dart';
import '../../transaction/models/transaction_model.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../goal/data/goal_repository.dart';
import '../../goal/models/goal_model.dart';
import '../../budget/data/budget_repository.dart';
import '../../budget/models/budget_model.dart';
import 'report_detail_screen.dart';

const double _anKhrPerUsd = 4000.0;

String _fmtAnMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

String _fmtAnCompact(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    if (amount.abs() >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M KHR';
    }
    if (amount.abs() >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}K KHR';
    }
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.compactCurrency(symbol: '\$', decimalDigits: 1)
      .format(amount);
}

double _convertAnMoney(double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) return amount;
  if (from == 'KHR' && to == 'USD') return amount / _anKhrPerUsd;
  if (from == 'USD' && to == 'KHR') return amount * _anKhrPerUsd;
  return amount;
}

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen>
    with WidgetsBindingObserver {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  static const _piePalette = [
    Color(0xFFFF7B7B),
    Color(0xFFFFB74D),
    Color(0xFF64B5F6),
    Color(0xFFBA68C8),
    Color(0xFF4DB6AC),
    Color(0xFFFFD54F),
    Color(0xFFA1887F),
  ];

  static const _incomePalette = [
    Color(0xFF8CE06C),
    Color(0xFF4DD0E1),
    Color(0xFF81C784),
    Color(0xFFAED581),
    Color(0xFF64B5F6),
    Color(0xFFFFD54F),
  ];

  Timer? _autoRefreshTimer;
  DateTime _lastUpdated = DateTime.now();
  ReportPeriod _selectedDownloadPeriod = ReportPeriod.month;
  ReportPeriod? _historyFilter; // null = All

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  String get _dateLocale =>
      ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (mounted) {
        _refreshAll(includeReports: true);
      }
    });
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        _refreshAll();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshAll(includeReports: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _refreshAll({bool includeReports = false}) {
    ref.invalidate(transactionsProvider);
    ref.invalidate(walletsProvider);
    ref.invalidate(goalsProvider);
    ref.invalidate(budgetsProvider);
    ref.invalidate(analyticsBundleProvider);
    if (includeReports) {
      ref.read(downloadedReportsProvider.notifier).loadReports();
    }
  }

  bool _isGoalCategory(String? category) {
    if (category == null) return false;
    final c = category.trim().toLowerCase();
    return c == 'saving goal' || c == 'goal refund';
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
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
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
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(analyticsBundleProvider, (_, next) {
      if (next.hasValue && mounted) {
        setState(() => _lastUpdated = DateTime.now());
      }
    });

    final async = ref.watch(analyticsBundleProvider);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const [];
    final goals = ref.watch(goalsProvider).valueOrNull ?? const <SavingGoal>[];
    final budgets = ref.watch(budgetsProvider).valueOrNull ?? const <Budget>[];
    final downloadedReports = ref.watch(downloadedReportsProvider);

    final mainCard = wallets.isNotEmpty ? wallets.first : null;
    final cardCurrency = mainCard?.currency.toUpperCase() ?? 'USD';
    final viewCurrency =
    (ref.watch(homeDisplayCurrencyProvider) ?? cardCurrency).toUpperCase();

    final liveMainBalance = mainCard != null
        ? _convertAnMoney(mainCard.displayBalance, cardCurrency, viewCurrency)
        : null;
    final goalsFunded = goals.where((g) => g.isCountedInSaved).fold<double>(
        0,
            (s, g) =>
        s + _convertAnMoney(g.currentAmount, g.currency, viewCurrency));
    final activeGoalsCount = goals.where((g) => g.isPending).length;
    final budgetsPlanned = budgets.where((b) => !b.refunded).fold<double>(
        0,
            (s, b) =>
        s + _convertAnMoney(b.monthlyLimit, b.currency, viewCurrency));
    final budgetsSpent = budgets.where((b) => !b.refunded).fold<double>(
        0,
            (s, b) =>
        s + _convertAnMoney(b.spentThisMonth, b.currency, viewCurrency));

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Row(
          children: [
            const Flexible(
              child: TrText(
                'Analytics',
                overflow: TextOverflow.ellipsis,
                style:
                TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: _buttonGreen.withOpacity(0.28),
                borderRadius: BorderRadius.circular(10),
                border:
                Border.all(color: Colors.white.withOpacity(0.55), width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: async.isRefreshing
                          ? Colors.amberAccent
                          : const Color(0xFF8CE06C),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'LIVE · ${DateFormat('HH:mm').format(_lastUpdated)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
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
                const SizedBox(width: 5),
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
            tooltip: _tr('Refresh Analytics'),
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => _refreshAll(includeReports: true),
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
            child: async.when(
              skipLoadingOnReload: true,
              loading: () => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          color: Colors.redAccent, size: 56),
                      const SizedBox(height: 12),
                      Text(
                        '${_tr('Failed')}: $e',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => _refreshAll(includeReports: true),
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        label: const TrText('Retry',
                            style: TextStyle(color: Colors.white)),
                        style: FilledButton.styleFrom(
                            backgroundColor: _buttonGreen),
                      ),
                    ],
                  ),
                ),
              ),
              data: (bundle) => RefreshIndicator(
                onRefresh: () async {
                  _refreshAll(includeReports: true);
                  await ref.read(analyticsBundleProvider.future);
                },
                color: _darkGreen,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(
                      left: 14, right: 14, top: 10, bottom: 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSummaryCard(
                        bundle.summary,
                        cardCurrency: cardCurrency,
                        viewCurrency: viewCurrency,
                        liveBalanceOverride: liveMainBalance,
                        goalsFunded: goalsFunded,
                        activeGoalsCount: activeGoalsCount,
                        budgetsPlanned: budgetsPlanned,
                        budgetsSpent: budgetsSpent,
                      ),
                      const SizedBox(height: 20),

                      // DAILY BAR CHART
                      _buildPeriodChartCard(
                        title: 'Daily Cashflow (Last 30 Days)',
                        subtitle:
                        'Compares your daily income vs. expenses (excluding saving goal transfers). Scroll horizontally and tap any bar for exact details.',
                        data: bundle.daily,
                        kind: _PeriodKind.daily,
                        cardCurrency: cardCurrency,
                        viewCurrency: viewCurrency,
                      ),
                      const SizedBox(height: 20),

                      // MONTHLY BAR CHART
                      _buildPeriodChartCard(
                        title: 'Monthly Cashflow (Last 12 Months)',
                        subtitle:
                        'Month-by-month breakdown of money coming in and going out across the past year.',
                        data: bundle.monthly,
                        kind: _PeriodKind.monthly,
                        cardCurrency: cardCurrency,
                        viewCurrency: viewCurrency,
                      ),
                      const SizedBox(height: 20),

                      // YEARLY BAR CHART
                      _buildPeriodChartCard(
                        title: 'Yearly Cashflow (Last 5 Years)',
                        subtitle:
                        'Long-term annual overview of total earnings, spending, and net cashflow.',
                        data: bundle.yearly,
                        kind: _PeriodKind.yearly,
                        cardCurrency: cardCurrency,
                        viewCurrency: viewCurrency,
                      ),
                      const SizedBox(height: 20),

                      // EXPENSE BY CATEGORY
                      _buildCategoryCard(
                        title: 'Expense by Category',
                        emptyHint: 'No expenses recorded yet.',
                        data: bundle.expenseByCategory,
                        palette: _piePalette,
                        isExpense: true,
                        cardCurrency: cardCurrency,
                        viewCurrency: viewCurrency,
                      ),
                      const SizedBox(height: 20),

                      // INCOME BY CATEGORY
                      _buildCategoryCard(
                        title: 'Income by Category',
                        emptyHint: 'No income recorded yet.',
                        data: bundle.incomeByCategory,
                        palette: _incomePalette,
                        isExpense: false,
                        cardCurrency: cardCurrency,
                        viewCurrency: viewCurrency,
                      ),
                      const SizedBox(height: 20),

                      // BALANCE TREND
                      _buildGrowthCard(
                        bundle.walletGrowth,
                        cardCurrency: cardCurrency,
                        viewCurrency: viewCurrency,
                      ),
                      const SizedBox(height: 20),

                      // DOWNLOAD REPORT SECTION
                      _buildDownloadReportCard(bundle, cardCurrency),
                      const SizedBox(height: 20),

                      // DOWNLOADED REPORTS LIST (PERSISTENT)
                      _buildDownloadedReportsListCard(
                        downloadedReports,
                        cardCurrency,
                        viewCurrency,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadReportCard(AnalyticsBundle bundle, String cardCurrency) {
    return _buildGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TrText(
            'Download Report (A4 Paper)',
            style: TextStyle(
                color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          TrText(
            'Select a period to generate and save your formatted A4 financial statement permanently.',
            style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 12,
                height: 1.35),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (int i = 0; i < ReportPeriod.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(
                            () => _selectedDownloadPeriod = ReportPeriod.values[i]),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color:
                        _selectedDownloadPeriod == ReportPeriod.values[i]
                            ? _buttonGreen
                            : Colors.black.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                          _selectedDownloadPeriod == ReportPeriod.values[i]
                              ? Colors.white
                              : Colors.white.withOpacity(0.35),
                          width: 1.2,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: TrText(
                          ReportPeriod.values[i].label,
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight:
                            _selectedDownloadPeriod == ReportPeriod.values[i]
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _handleDownloadReport(
                  bundle, _selectedDownloadPeriod, cardCurrency),
              icon: const Icon(Icons.download_rounded, color: Colors.white),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${_tr('Download')} ${_tr(_selectedDownloadPeriod.label)} ${_tr('Report')}',
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),

              ),
              style: FilledButton.styleFrom(
                backgroundColor: _buttonGreen,
                padding:
                const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                side: const BorderSide(color: Colors.white, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadedReportsListCard(
      List<FinancialReportItem> allReports,
      String cardCurrency,
      String viewCurrency,
      ) {
    final filtered = _historyFilter == null
        ? allReports
        : allReports.where((r) => r.period == _historyFilter).toList();

    return _buildGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: TrText(
                  'Downloaded Reports',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: Text(
                  '${filtered.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _historyFilterChip(label: 'All', value: null),
                const SizedBox(width: 8),
                for (final p in ReportPeriod.values) ...[
                  _historyFilterChip(label: p.label, value: p),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 40,
                    color: Colors.white.withOpacity(0.45),
                  ),
                  const SizedBox(height: 8),
                  TrText(
                    'No downloaded reports yet.\nChoose Day, Week, Month, or Year above and tap Download.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (int i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildReportListTile(filtered[i], cardCurrency, viewCurrency),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _historyFilterChip(
      {required String label, required ReportPeriod? value}) {
    final isSelected = _historyFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _historyFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? _buttonGreen : Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white.withOpacity(0.35),
            width: 1.2,
          ),
        ),
        child: TrText(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildReportListTile(
      FinancialReportItem report,
      String cardCurrency,
      String viewCurrency,
      ) {
    return GestureDetector(
      onTap: () => showReportPaperPopup(
        context,
        report,
        isDownloadSuccess: false,
        sourceCurrency: cardCurrency,
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDADCE0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF1F2937),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_tr(report.period.label)} A4 · ${DateFormat('dd MMM yyyy, HH:mm', _dateLocale).format(report.generatedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF5F6368),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: 1,
              height: 76,
              color: const Color(0xFFE0E0E0),
            ),
            A4ReportThumbnail(
              report: report,
              sourceCurrency: cardCurrency,
              displayCurrency: viewCurrency,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleDownloadReport(
      AnalyticsBundle bundle, ReportPeriod period, String cardCurrency) async {
    final now = DateTime.now();
    final txns =
        ref.read(transactionsProvider).valueOrNull ?? const <TransactionItem>[];
    final wallets = ref.read(walletsProvider).valueOrNull ?? const [];
    final goals = ref.read(goalsProvider).valueOrNull ?? const [];
    final budgets = ref.read(budgetsProvider).valueOrNull ?? const [];

    final mainCard = wallets.isNotEmpty ? wallets.first : null;
    final cardBalance = mainCard?.displayBalance ?? bundle.summary.totalBalance;
    final cardName = mainCard?.name ?? 'Main Card';
    final goalsFunded = goals.where((g) => g.isCountedInSaved).fold<double>(
        0,
            (s, g) =>
        s + _convertAnMoney(g.currentAmount, g.currency, cardCurrency));
    final budgetsAllocated = budgets.where((b) => !b.refunded).fold<double>(
        0,
            (s, b) =>
        s + _convertAnMoney(b.monthlyLimit, b.currency, cardCurrency));

    late DateTime start;
    late String rangeLabel;
    late String fileSlug;
    final locale = _dateLocale;

    switch (period) {
      case ReportPeriod.day:
        start = DateTime(now.year, now.month, now.day);
        rangeLabel = DateFormat('dd MMM yyyy', locale).format(now);
        fileSlug = DateFormat('dd_MMM_yyyy').format(now);
        break;
      case ReportPeriod.week:
        final weekStart = now.subtract(const Duration(days: 6));
        start = DateTime(weekStart.year, weekStart.month, weekStart.day);
        rangeLabel =
        '${DateFormat('dd MMM', locale).format(start)} - ${DateFormat('dd MMM yyyy', locale).format(now)}';
        fileSlug =
        '${DateFormat('ddMMM').format(start)}_${DateFormat('ddMMMyyyy').format(now)}';
        break;
      case ReportPeriod.month:
        start = DateTime(now.year, now.month, 1);
        rangeLabel = DateFormat('MMMM yyyy', locale).format(now);
        fileSlug = DateFormat('MMM_yyyy').format(now);
        break;
      case ReportPeriod.year:
        start = DateTime(now.year, 1, 1);
        rangeLabel = '${_tr('Year')} ${now.year}';
        fileSlug = '${now.year}';
        break;
    }

    final periodTxns = txns
        .where((t) =>
    !_isGoalCategory(t.category) && !t.txnDate.toLocal().isBefore(start))
        .toList()
      ..sort((a, b) => b.txnDate.compareTo(a.txnDate));

    double pIncome = 0;
    double pExpense = 0;
    final Map<String, double> expMap = {};
    final Map<String, double> incMap = {};

    for (final t in periodTxns) {
      final cat = (t.category != null && t.category!.trim().isNotEmpty)
          ? t.category!.trim()
          : t.type;
      if (t.isIncome) {
        pIncome += t.amount;
        incMap[cat] = (incMap[cat] ?? 0) + t.amount;
      } else if (t.isExpense) {
        pExpense += t.amount;
        expMap[cat] = (expMap[cat] ?? 0) + t.amount;
      }
    }

    List<CategoryBreakdown> toBreakdowns(Map<String, double> map, double total) {
      if (map.isEmpty || total <= 0) return const [];
      final list = map.entries
          .map(
            (e) => CategoryBreakdown(
          category: e.key,
          amount: e.value,
          percentage: (e.value / total) * 100,
        ),
      )
          .toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));
      return list;
    }

    final report = FinancialReportItem(
      id: '${now.microsecondsSinceEpoch}',
      fileName: '${period.label}_Report_$fileSlug.pdf',
      period: period,
      periodRangeLabel: rangeLabel,
      generatedAt: now,
      cardName: cardName,
      cardBalance: cardBalance,
      goalsFunded: goalsFunded,
      budgetsAllocated: budgetsAllocated,
      periodIncome: pIncome,
      periodExpense: pExpense,
      periodNet: pIncome - pExpense,
      overallIncome: bundle.summary.totalIncome,
      overallExpense: bundle.summary.totalExpenses,
      overallNet: bundle.summary.net,
      periodTxnCount: periodTxns.length,
      overallTxnCount: bundle.summary.transactionCount,
      expenseCategories: periodTxns.isNotEmpty
          ? toBreakdowns(expMap, pExpense)
          : bundle.expenseByCategory,
      incomeCategories: periodTxns.isNotEmpty
          ? toBreakdowns(incMap, pIncome)
          : bundle.incomeByCategory,
      transactions: periodTxns
          .map(
            (t) => ReportTxnEntry(
          date: t.txnDate,
          title: t.description ?? t.category ?? t.type,
          category: t.category ?? t.type,
          type: t.type,
          amount: t.amount,
          isIncome: t.isIncome,
        ),
      )
          .toList(),
    );

    final saved =
    await ref.read(downloadedReportsProvider.notifier).addReport(report);
    if (!mounted) return;
    showReportPaperPopup(
      context,
      saved,
      isDownloadSuccess: true,
      sourceCurrency: cardCurrency,
    );
  }

  Widget _buildSummaryCard(
      AnalyticsSummary s, {
        required String cardCurrency,
        required String viewCurrency,
        double? liveBalanceOverride,
        required double goalsFunded,
        required int activeGoalsCount,
        required double budgetsPlanned,
        required double budgetsSpent,
      }) {
    final totalIncome = _convertAnMoney(s.totalIncome, cardCurrency, viewCurrency);
    final totalExpenses =
    _convertAnMoney(s.totalExpenses, cardCurrency, viewCurrency);
    final net = _convertAnMoney(s.net, cardCurrency, viewCurrency);
    final balance = liveBalanceOverride ??
        _convertAnMoney(s.totalBalance, cardCurrency, viewCurrency);

    final bool hasIncome = totalIncome > 0;
    final bool hasExpense = totalExpenses > 0;
    final bool isOverIncome = (!hasIncome && hasExpense) ||
        (hasIncome && totalExpenses > totalIncome + 0.004);
    final bool isEqualIncome =
        hasIncome && (totalExpenses - totalIncome).abs() <= 0.004;

    final double rawPct = hasIncome
        ? (totalExpenses / totalIncome) * 100.0
        : (hasExpense ? 100.0 : 0.0);
    final double cappedPct = rawPct.clamp(0.0, 100.0);
    final double barProgress = (isOverIncome || isEqualIncome)
        ? 1.0
        : (cappedPct / 100.0).clamp(0.0, 1.0);

    final spentWord = _tr('spent');
    final String pctText;
    if (!hasIncome && !hasExpense) {
      pctText = '0% $spentWord';
    } else if (isOverIncome || isEqualIncome) {
      pctText = '100% $spentWord';
    } else if (cappedPct > 0 && cappedPct < 1) {
      pctText = '${cappedPct.toStringAsFixed(1)}% $spentWord';
    } else {
      pctText = '${cappedPct.toStringAsFixed(0)}% $spentWord';
    }

    final double savingsRate = hasIncome
        ? ((net / totalIncome) * 100).clamp(-100.0, 100.0)
        : 0.0;

    final String insight;
    if (s.transactionCount == 0) {
      insight = _tr(
          'Start adding income or expenses to see financial insights here.');
    } else if (net >= 0 && hasIncome) {
      insight =
      '${_tr('You retained')} ${savingsRate.toStringAsFixed(1)}% ${_tr('of your total income')} (${_fmtAnMoney(net, viewCurrency)} ${_tr('net positive')}) ${_tr('across')} ${s.transactionCount} ${_tr('transactions')}.';
    } else {
      insight =
      '${_tr('Your total outflow exceeds income by')} ${_fmtAnMoney(net.abs(), viewCurrency)} ${_tr('across')} ${s.transactionCount} ${_tr('transactions')}.';
    }

    return _buildGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${_tr('Main Card Balance')} ($viewCurrency)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.25)),
                ),
                child: Text(
                  '${s.activeCardCount} ${_tr('Card')} · ${s.transactionCount} ${_tr('Txns')}',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _fmtAnMoney(balance, viewCurrency),
              maxLines: 1,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -1.0,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Live Goals & Budgets Status Pills
          Row(
            children: [
              Expanded(
                child: _liveStatusPill(
                  icon: Icons.flag_rounded,
                  iconColor: Colors.lightBlue.shade200,
                  label:
                  '${_tr('Goals Frozen')} ($activeGoalsCount ${_tr('active')})',
                  value: _fmtAnMoney(goalsFunded, viewCurrency),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _liveStatusPill(
                  icon: Icons.pie_chart_rounded,
                  iconColor: Colors.amber.shade200,
                  label:
                  '${_tr('Budgets')} (${_fmtAnMoney(budgetsSpent, viewCurrency)} $spentWord)',
                  value: _fmtAnMoney(budgetsPlanned, viewCurrency),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: TrText(
                        'Expense vs Income Ratio',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      pctText,
                      style: TextStyle(
                        color: isOverIncome
                            ? Colors.red.shade300
                            : isEqualIncome
                            ? Colors.amber.shade200
                            : _buttonGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: barProgress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    color: isOverIncome
                        ? Colors.red.shade400
                        : isEqualIncome
                        ? Colors.amber.shade300
                        : (cappedPct > 85
                        ? Colors.orange.shade300
                        : _buttonGreen),
                  ),
                ),
                if (isOverIncome) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red.shade900.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: Colors.red.shade300.withOpacity(0.7)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            color: Colors.red.shade300, size: 15),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${_tr('Spend more than income')} (${_fmtAnMoney((totalExpenses - totalIncome).abs(), viewCurrency)} ${_tr('over')})',
                            style: TextStyle(
                              color: Colors.red.shade200,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  insight,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.75),
                      fontSize: 12,
                      height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withOpacity(0.2), height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _metric(
                    'Total Income',
                    _fmtAnMoney(totalIncome, viewCurrency),
                    Colors.green.shade300,
                    Icons.arrow_downward_rounded),
              ),
              Container(
                  width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
              Expanded(
                child: _metric(
                    'Total Expense',
                    _fmtAnMoney(totalExpenses, viewCurrency),
                    Colors.red.shade300,
                    Icons.arrow_upward_rounded),
              ),
              Container(
                  width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
              Expanded(
                child: _metric(
                  'Net Cashflow',
                  _fmtAnMoney(net, viewCurrency),
                  net >= 0 ? Colors.green.shade300 : Colors.red.shade300,
                  Icons.trending_up_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _liveStatusPill({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.68),
                    fontSize: 10.5,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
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

  Widget _buildPeriodChartCard({
    required String title,
    required String subtitle,
    required List<PeriodPoint> data,
    required _PeriodKind kind,
    required String cardCurrency,
    required String viewCurrency,
  }) {
    final totalIncome = data.fold<double>(
        0, (s, p) => s + _convertAnMoney(p.income, cardCurrency, viewCurrency));
    final totalExpense = data.fold<double>(0,
            (s, p) => s + _convertAnMoney(p.expense, cardCurrency, viewCurrency));
    final activeCount = data.where((p) => p.income > 0 || p.expense > 0).length;
    final avgExpense = activeCount > 0 ? totalExpense / activeCount : 0.0;

    PeriodPoint? peakExpense;
    for (final p in data) {
      if (p.expense > 0 &&
          (peakExpense == null || p.expense > peakExpense.expense)) {
        peakExpense = p;
      }
    }

    double maxV = 0;
    for (final p in data) {
      final inc = _convertAnMoney(p.income, cardCurrency, viewCurrency);
      final exp = _convertAnMoney(p.expense, cardCurrency, viewCurrency);
      if (inc > maxV) maxV = inc;
      if (exp > maxV) maxV = exp;
    }
    if (maxV <= 0) maxV = viewCurrency == 'KHR' ? 400000 : 100;
    final maxY = maxV * 1.25;

    final double minChartWidth = kind == _PeriodKind.yearly
        ? 300
        : math.max(
        320, data.length * (kind == _PeriodKind.daily ? 48.0 : 56.0));

    return _buildGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(
            title,
            style: const TextStyle(
                color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          TrText(
            subtitle,
            style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
                height: 1.35),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _legendDot(Colors.green.shade300, 'Income'),
              const SizedBox(width: 16),
              _legendDot(Colors.red.shade300, 'Expense'),
              const Spacer(),
              if (kind != _PeriodKind.yearly)
                Row(
                  children: [
                    Icon(Icons.swipe,
                        size: 14, color: Colors.white.withOpacity(0.55)),
                    const SizedBox(width: 4),
                    TrText('Swipe',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 11)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (data.isEmpty)
            const SizedBox(
              height: 220,
              child: Center(
                  child: TrText('No data available',
                      style: TextStyle(color: Colors.white54))),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: kind == _PeriodKind.daily || kind == _PeriodKind.monthly,
              child: SizedBox(
                height: 300,
                width: minChartWidth,
                child: Padding(
                  padding: const EdgeInsets.only(top: 18, right: 16, left: 4),
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      alignment: BarChartAlignment.spaceAround,
                      borderData: FlBorderData(show: false),
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          maxContentWidth: 230,
                          fitInsideHorizontally: true,
                          fitInsideVertically: true,
                          tooltipMargin: 8,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final pt = data[group.x.toInt()];
                            final inc = _convertAnMoney(
                                pt.income, cardCurrency, viewCurrency);
                            final exp = _convertAnMoney(
                                pt.expense, cardCurrency, viewCurrency);
                            final net = _convertAnMoney(
                                pt.net, cardCurrency, viewCurrency);
                            final formattedDate =
                            _formatPeriodLabel(pt.label, kind, full: true);
                            return BarTooltipItem(
                              '$formattedDate\n'
                                  '${_tr('In')}: ${_fmtAnMoney(inc, viewCurrency)}\n'
                                  '${_tr('Out')}: ${_fmtAnMoney(exp, viewCurrency)}\n'
                                  '${_tr('Net')}: ${_fmtAnMoney(net, viewCurrency)}',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            );
                          },
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: maxY / 4,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: Colors.white.withOpacity(0.12),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: viewCurrency == 'KHR' ? 68 : 54,
                            interval: maxY / 4,
                            getTitlesWidget: (value, meta) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Text(
                                _fmtAnCompact(value, viewCurrency),
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.65),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= data.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _formatPeriodLabel(data[idx].label, kind),
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (int i = 0; i < data.length; i++)
                          BarChartGroupData(
                            x: i,
                            barsSpace: 4,
                            barRods: [
                              BarChartRodData(
                                toY: _convertAnMoney(
                                    data[i].income, cardCurrency, viewCurrency),
                                color: Colors.green.shade300,
                                width: kind == _PeriodKind.yearly ? 18 : 13,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5)),
                              ),
                              BarChartRodData(
                                toY: _convertAnMoney(data[i].expense,
                                    cardCurrency, viewCurrency),
                                color: Colors.red.shade300,
                                width: kind == _PeriodKind.yearly ? 18 : 13,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.15)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _miniStat(
                          'Period In',
                          _fmtAnMoney(totalIncome, viewCurrency),
                          Colors.green.shade300),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _miniStat(
                          'Period Out',
                          _fmtAnMoney(totalExpense, viewCurrency),
                          Colors.red.shade300),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _miniStat(
                          'Avg Out',
                          _fmtAnMoney(avgExpense, viewCurrency),
                          Colors.amber.shade200),
                    ),
                  ],
                ),
                if (peakExpense != null) ...[
                  const SizedBox(height: 8),
                  Divider(color: Colors.white.withOpacity(0.12), height: 1),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 14, color: Colors.white.withOpacity(0.7)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${_tr('Highest spending')}: ${_fmtAnMoney(_convertAnMoney(peakExpense.expense, cardCurrency, viewCurrency), viewCurrency)} ${_tr('on')} ${_formatPeriodLabel(peakExpense.label, kind, full: true)}',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard({
    required String title,
    required String emptyHint,
    required List<CategoryBreakdown> data,
    required List<Color> palette,
    required bool isExpense,
    required String cardCurrency,
    required String viewCurrency,
  }) {
    final total = data.fold<double>(
        0, (s, c) => s + _convertAnMoney(c.amount, cardCurrency, viewCurrency));
    final top = data.isNotEmpty ? data.first : null;
    final topAmount = top != null
        ? _convertAnMoney(top.amount, cardCurrency, viewCurrency)
        : 0.0;

    return _buildGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(
            title,
            style: const TextStyle(
                color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            top != null
                ? '${_tr(isExpense ? 'Top spending' : 'Top source')}: ${_tr(top.category)} (${_fmtAnMoney(topAmount, viewCurrency)} · ${top.percentage.toStringAsFixed(1)}% ${_tr('of')} ${_fmtAnMoney(total, viewCurrency)}).'
                : _tr(emptyHint),
            style: TextStyle(
                color: Colors.white.withOpacity(0.72),
                fontSize: 12,
                height: 1.35),
          ),
          const SizedBox(height: 16),
          if (data.isEmpty)
            SizedBox(
              height: 140,
              child: Center(
                  child: TrText(emptyHint,
                      style: const TextStyle(color: Colors.white54))),
            )
          else ...[
            SizedBox(
              height: 220,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 42,
                  sections: [
                    for (int i = 0; i < data.length; i++)
                      PieChartSectionData(
                        value: data[i].amount,
                        color: palette[i % palette.length],
                        radius: 68,
                        showTitle: data[i].percentage >= 8,
                        title: '${data[i].percentage.toStringAsFixed(0)}%',
                        titleStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...List.generate(data.length, (i) {
              final item = data[i];
              final color = palette[i % palette.length];
              final displayAmt =
              _convertAnMoney(item.amount, cardCurrency, viewCurrency);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                                color: color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TrText(
                              item.category,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _fmtAnMoney(displayAmt, viewCurrency),
                                maxLines: 1,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${item.percentage.toStringAsFixed(1)}%',
                              style: TextStyle(
                                  color: color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (item.percentage / 100).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: Colors.white.withOpacity(0.1),
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildGrowthCard(
      List<GrowthPoint> data, {
        required String cardCurrency,
        required String viewCurrency,
      }) {
    final converted = data
        .map((g) => _convertAnMoney(g.balance, cardCurrency, viewCurrency))
        .toList();

    final double startBal = converted.isNotEmpty ? converted.first : 0.0;
    final double endBal = converted.isNotEmpty ? converted.last : 0.0;
    final double diff = endBal - startBal;

    double minBal = converted.isNotEmpty ? converted.first : 0.0;
    double maxBal = converted.isNotEmpty
        ? converted.first
        : (viewCurrency == 'KHR' ? 400000.0 : 100.0);
    for (final b in converted) {
      if (b < minBal) minBal = b;
      if (b > maxBal) maxBal = b;
    }
    if ((maxBal - minBal).abs() < 1) {
      final delta = viewCurrency == 'KHR' ? 200000.0 : 50.0;
      minBal = math.max(0, minBal - delta);
      maxBal = maxBal + delta;
    } else {
      final pad = (maxBal - minBal) * 0.15;
      minBal = math.max(0, minBal - pad);
      maxBal = maxBal + pad;
    }

    final double yInterval = math.max(1.0, (maxBal - minBal) / 4);

    final Set<int> allowedX = {};
    if (data.length <= 5) {
      for (int i = 0; i < data.length; i++) {
        allowedX.add(i);
      }
    } else {
      final double step = (data.length - 1) / 4.0;
      allowedX.addAll({
        0,
        step.round(),
        (step * 2).round(),
        (step * 3).round(),
        data.length - 1,
      });
    }

    return _buildGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TrText(
            'Balance Trend (Last 30 Days)',
            style: TextStyle(
                color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            data.isNotEmpty
                ? '${_tr('Your main card balance moved from')} ${_fmtAnMoney(startBal, viewCurrency)} ${_tr('to')} ${_fmtAnMoney(endBal, viewCurrency)} (${diff >= 0 ? '+' : ''}${_fmtAnMoney(diff, viewCurrency)} ${_tr('over 30 days')}).'
                : _tr('No balance history yet.'),
            style: TextStyle(
                color: Colors.white.withOpacity(0.72),
                fontSize: 12,
                height: 1.35),
          ),
          const SizedBox(height: 16),
          if (data.isEmpty)
            const SizedBox(
              height: 180,
              child: Center(
                  child:
                  TrText('No data', style: TextStyle(color: Colors.white54))),
            )
          else
            SizedBox(
              height: 245,
              child: Padding(
                padding: const EdgeInsets.only(right: 18, top: 12, left: 4),
                child: LineChart(
                  LineChartData(
                    minY: minBal,
                    maxY: maxBal,
                    borderData: FlBorderData(show: false),
                    lineTouchData: LineTouchData(
                      enabled: true,
                      touchTooltipData: LineTouchTooltipData(
                        maxContentWidth: 220,
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        tooltipMargin: 8,
                        getTooltipItems: (spots) => spots.map((spot) {
                          final idx = spot.x.toInt().clamp(0, data.length - 1);
                          return LineTooltipItem(
                            '${_formatPeriodLabel(data[idx].label, _PeriodKind.daily, full: true)}\n${_fmtAnMoney(converted[idx], viewCurrency)}',
                            const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
                          );
                        }).toList(),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: yInterval,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: Colors.white.withOpacity(0.1),
                        strokeWidth: 1,
                      ),
                    ),
                    titlesData: FlTitlesData(
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: viewCurrency == 'KHR' ? 68 : 54,
                          interval: yInterval,
                          getTitlesWidget: (value, meta) {
                            final bool nearMin =
                                (value - meta.min).abs() > 0.01 &&
                                    (value - meta.min).abs() < yInterval * 0.45;
                            final bool nearMax =
                                (meta.max - value).abs() > 0.01 &&
                                    (meta.max - value).abs() < yInterval * 0.45;
                            if (nearMin || nearMax || value == meta.min) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Text(
                                _fmtAnCompact(value, viewCurrency),
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.65),
                                    fontSize: 10),
                                textAlign: TextAlign.right,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            if ((value - value.roundToDouble()).abs() > 0.01) {
                              return const SizedBox.shrink();
                            }
                            final idx = value.round();
                            if (!allowedX.contains(idx) ||
                                idx < 0 ||
                                idx >= data.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _formatPeriodLabel(
                                    data[idx].label, _PeriodKind.daily),
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.75),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        color: Colors.blue.shade300,
                        barWidth: 3.5,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.blue.shade300.withOpacity(0.42),
                              Colors.blue.shade300.withOpacity(0.0),
                            ],
                          ),
                        ),
                        spots: [
                          for (int i = 0; i < converted.length; i++)
                            FlSpot(i.toDouble(), converted[i]),
                        ],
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

  Widget _buildGradientCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: child,
    );
  }

  Widget _metric(String label, String value, Color color, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: TrText(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 11,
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
            value,
            maxLines: 1,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TrText(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
            TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              maxLines: 1,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        TrText(label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  String _formatPeriodLabel(String raw, _PeriodKind kind, {bool full = false}) {
    final locale = _dateLocale;
    if (kind == _PeriodKind.daily) {
      final dt = DateTime.tryParse(raw);
      if (dt != null) {
        return DateFormat(full ? 'dd MMM yyyy' : 'dd MMM', locale).format(dt);
      }
    } else if (kind == _PeriodKind.monthly) {
      final dt = DateTime.tryParse('$raw-01');
      if (dt != null) {
        return DateFormat(full ? 'MMMM yyyy' : 'MMM', locale).format(dt);
      }
    }
    return raw;
  }
}

enum _PeriodKind { daily, monthly, yearly }