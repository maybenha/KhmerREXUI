import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/translation_provider.dart';
import '../../notifications/data/notification_repository.dart';
import '../../transaction/providers/transaction_providers.dart';
import '../../wallet/models/wallet_model.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../wallet/screens/create_wallet_screen.dart';
import '../data/goal_repository.dart';
import '../models/goal_model.dart';

enum _GoalFilter { pending, completed, all }

const double _goalKhrPerUsd = 4000.0;

String _fmtGoalMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

double _convertGoalMoney(double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) return amount;
  if (from == 'KHR' && to == 'USD') return amount / _goalKhrPerUsd;
  if (from == 'USD' && to == 'KHR') return amount * _goalKhrPerUsd;
  return amount;
}

class GoalScreen extends ConsumerStatefulWidget {
  const GoalScreen({super.key});

  @override
  ConsumerState<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends ConsumerState<GoalScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  _GoalFilter _filter = _GoalFilter.pending;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  int? _returningGoalId;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  String get _dateLocale =>
      ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _invalidateAll() {
    ref.invalidate(goalsProvider);
    ref.invalidate(walletsProvider);
    ref.invalidate(transactionsProvider);
    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadCountProvider);
  }

  void _openCreateMainCard() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateWalletScreen()),
    );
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
    final goalsAsync = ref.watch(goalsProvider);
    final walletsAsync = ref.watch(walletsProvider);
    final wallets = walletsAsync.valueOrNull ?? const <Wallet>[];
    final mainCard = wallets.isNotEmpty ? wallets.first : null;
    final hasMainCard = mainCard != null;
    final missingMainCard = walletsAsync.hasValue && !hasMainCard;
    final cardCurrency = mainCard?.currency.toUpperCase() ?? 'USD';
    final viewCurrency =
    (ref.watch(homeDisplayCurrencyProvider) ?? cardCurrency).toUpperCase();

    return Scaffold(
      backgroundColor: _darkGreen,
      appBar: AppBar(
        backgroundColor: _darkGreen,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const TrText(
          'Saving Goals',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
        onPressed: () => _showCreateGoalSheet(context),
        backgroundColor: missingMainCard ? Colors.grey.shade700 : _buttonGreen,
        shape: const CircleBorder(
          side: BorderSide(color: Colors.white, width: 1.5),
        ),
        tooltip: _tr(
          missingMainCard
              ? 'Create your main card first'
              : 'Create Saving Goal',
        ),
        child: Icon(
          missingMainCard ? Icons.lock_outline : Icons.add,
          color: Colors.white,
          size: 26,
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
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          goalsAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            error: (e, _) => Center(
              child: Text(
                '${_tr('Failed')}: ${e.toString().replaceFirst('Exception: ', '')}',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            data: (allGoals) {
              final nonCancelled =
              allGoals.where((g) => !g.isCancelled).toList();
              final pendingGoals =
              nonCancelled.where((g) => g.isPending).toList();
              final completedGoals =
              nonCancelled.where((g) => g.isCompleted).toList();
              final returnableGoals =
              completedGoals.where((g) => g.canReturnToWallet).toList();

              final mainCardAvailableDisplay = _convertGoalMoney(
                mainCard?.displayBalance ?? 0.0,
                cardCurrency,
                viewCurrency,
              );

              final savedInGoals = nonCancelled
                  .where((g) => g.isCountedInSaved)
                  .fold<double>(
                0,
                    (s, g) =>
                s +
                    _convertGoalMoney(
                      g.currentAmount,
                      g.currency,
                      viewCurrency,
                    ),
              );

              final pendingTotal = pendingGoals.fold<double>(
                0,
                    (s, g) =>
                s +
                    _convertGoalMoney(
                      g.currentAmount,
                      g.currency,
                      viewCurrency,
                    ),
              );

              final totalReturnable = returnableGoals.fold<double>(
                0,
                    (s, g) =>
                s +
                    _convertGoalMoney(
                      g.currentAmount,
                      g.currency,
                      viewCurrency,
                    ),
              );

              final tabGoals = switch (_filter) {
                _GoalFilter.pending => pendingGoals,
                _GoalFilter.completed => completedGoals,
                _GoalFilter.all => nonCancelled,
              };

              final query = _searchQuery.trim().toLowerCase();
              final visibleGoals = query.isEmpty
                  ? tabGoals
                  : tabGoals.where((g) {
                final nameMatch = g.name.toLowerCase().contains(query);
                final descMatch =
                (g.description ?? '').toLowerCase().contains(query);
                return nameMatch || descMatch;
              }).toList();

              return RefreshIndicator(
                color: _darkGreen,
                onRefresh: () async => _invalidateAll(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    _buildSummaryCard(
                      hasMainCard: hasMainCard,
                      mainCardAvailable: mainCardAvailableDisplay,
                      viewCurrency: viewCurrency,
                      savedInGoals: savedInGoals,
                      pendingTotal: pendingTotal,
                      frozenCompletedTotal: totalReturnable,
                    ),
                    const SizedBox(height: 12),
                    if (missingMainCard) ...[
                      _buildNoMainCardBanner(),
                      const SizedBox(height: 12),
                    ],
                    if (returnableGoals.isNotEmpty) ...[
                      _buildReturnPanel(
                        returnableGoals,
                        totalReturnable,
                        viewCurrency,
                      ),
                      const SizedBox(height: 12),
                    ],
                    _buildSearchBar(),
                    const SizedBox(height: 12),
                    _buildFilterRow(
                      pendingCount: pendingGoals.length,
                      completedCount: completedGoals.length,
                      allCount: nonCancelled.length,
                    ),
                    const SizedBox(height: 14),
                    if (visibleGoals.isEmpty)
                      _buildEmptyState(missingMainCard: missingMainCard)
                    else
                      ...visibleGoals.map(
                            (g) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildGoalCard(g, mainCard, viewCurrency),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNoMainCardBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.shade300, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Icon(
              Icons.credit_card_off_rounded,
              color: Colors.amber.shade200,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TrText(
                  'Main Card Required',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 3),
                TrText(
                  'Create your main card first to enable creating and funding saving goals.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: _openCreateMainCard,
            style: FilledButton.styleFrom(
              backgroundColor: _buttonGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: Colors.white, width: 1.2),
              ),
            ),
            child: const TrText(
              'Create Card',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required bool hasMainCard,
    required double mainCardAvailable,
    required String viewCurrency,
    required double savedInGoals,
    required double pendingTotal,
    required double frozenCompletedTotal,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.7), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_tr('Main Card Available')} ($viewCurrency)',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        hasMainCard
                            ? _fmtGoalMoney(mainCardAvailable, viewCurrency)
                            : _tr('No Card Yet'),
                        maxLines: 1,
                        style: TextStyle(
                          color: hasMainCard
                              ? Colors.white
                              : Colors.amber.shade200,
                          fontSize: hasMainCard ? 22 : 18,
                          fontWeight: FontWeight.w900,
                        ),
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
                    TrText(
                      'Saved in Goals',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        _fmtGoalMoney(savedInGoals, viewCurrency),
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.lightBlue.shade300,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${_tr('Pending')}: ${_fmtGoalMoney(pendingTotal, viewCurrency)}  ·  ${_tr('Completed (Held)')}: ${_fmtGoalMoney(frozenCompletedTotal, viewCurrency)}',
                textAlign: TextAlign.center,
                maxLines: 1,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.78),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReturnPanel(
      List<SavingGoal> returnableGoals,
      double totalReturnable,
      String viewCurrency,
      ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF284B2A).withOpacity(0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _buttonGreen.withOpacity(0.85), width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _buttonGreen.withOpacity(0.22),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.account_balance_wallet_outlined,
                    color: _buttonGreen, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TrText(
                      'Completed Goal Funds Ready',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${returnableGoals.length} ${_tr('completed goal(s) holding')} ${_fmtGoalMoney(totalReturnable, viewCurrency)} ${_tr('frozen')}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...returnableGoals.map((g) {
            final isReturning = _returningGoalId == g.id;
            final frozenDisplay =
            _convertGoalMoney(g.currentAmount, g.currency, viewCurrency);
            return Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.18)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TrText(
                          g.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${_tr('Frozen')}: ${_fmtGoalMoney(frozenDisplay, viewCurrency)}',
                          style: TextStyle(
                            color: Colors.lightBlue.shade200,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed:
                    isReturning ? null : () => _confirmReturnToWallet(g),
                    icon: isReturning
                        ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.keyboard_return_rounded, size: 16),
                    label: TrText(
                      isReturning ? 'Returning...' : 'Return to Wallet',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _buttonGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchCtrl,
      onChanged: (val) => setState(() => _searchQuery = val),
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: _tr('Search goals by name or description...'),
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.55)),
        prefixIcon:
        Icon(Icons.search_rounded, color: Colors.white.withOpacity(0.75)),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
          onPressed: () {
            _searchCtrl.clear();
            setState(() => _searchQuery = '');
          },
          icon: const Icon(Icons.close_rounded, color: Colors.white70),
        )
            : null,
        filled: true,
        fillColor: Colors.black.withOpacity(0.28),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide:
          BorderSide(color: Colors.white.withOpacity(0.45), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _buttonGreen, width: 1.8),
        ),
      ),
    );
  }

  Widget _buildFilterRow({
    required int pendingCount,
    required int completedCount,
    required int allCount,
  }) {
    return Row(
      children: [
        Expanded(
          child: _filterTab(
            label: '${_tr('Pending')} ($pendingCount)',
            selected: _filter == _GoalFilter.pending,
            onTap: () => setState(() => _filter = _GoalFilter.pending),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _filterTab(
            label: '${_tr('Completed')} ($completedCount)',
            selected: _filter == _GoalFilter.completed,
            onTap: () => setState(() => _filter = _GoalFilter.completed),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _filterTab(
            label: '${_tr('All')} ($allCount)',
            selected: _filter == _GoalFilter.all,
            onTap: () => setState(() => _filter = _GoalFilter.all),
          ),
        ),
      ],
    );
  }

  Widget _filterTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _buttonGreen : Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? Colors.white : Colors.white.withOpacity(0.35),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGoalCard(
      SavingGoal g, Wallet? mainCard, String viewCurrency) {
    final progress = g.targetAmount <= 0
        ? 0.0
        : (g.currentAmount / g.targetAmount).clamp(0.0, 1.0);
    final exactPct = g.targetAmount <= 0
        ? 0.0
        : (g.currentAmount / g.targetAmount) * 100.0;
    final pctDisplay = exactPct.toStringAsFixed(2);
    final isReturning = _returningGoalId == g.id;

    final currentDisplay =
    _convertGoalMoney(g.currentAmount, g.currency, viewCurrency);
    final targetDisplay =
    _convertGoalMoney(g.targetAmount, g.currency, viewCurrency);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.75), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TrText(
                  g.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$pctDisplay%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              if (g.isCompleted) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _buttonGreen.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _buttonGreen, width: 1.2),
                  ),
                  child: TrText(
                    g.returnedToWallet ? 'RETURNED' : 'DONE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (g.description != null && g.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            TrText(
              g.description!,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12.5,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.black.withOpacity(0.28),
              valueColor: AlwaysStoppedAnimation<Color>(
                g.isCompleted ? _buttonGreen : Colors.lightBlueAccent,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${_fmtGoalMoney(currentDisplay, viewCurrency)} / ${_fmtGoalMoney(targetDisplay, viewCurrency)}',
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (g.targetDate != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${_tr('Target')}: ${DateFormat('MMM dd, yyyy', _dateLocale).format(g.targetDate!)}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (g.isPending) ...[
                IconButton(
                  onPressed: () => _confirmCancelGoal(g),
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: Colors.white60, size: 20),
                  tooltip: _tr('Cancel Goal'),
                ),
                FilledButton.icon(
                  onPressed: () => _showContributeSheet(context, g),
                  icon: const Icon(Icons.add, size: 17),
                  label: const TrText(
                    'Add Funds',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: mainCard == null
                        ? Colors.grey.shade700
                        : _buttonGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(color: Colors.white, width: 1.2),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (g.isCompleted) ...[
            const SizedBox(height: 12),
            if (g.returnedToWallet)
              Container(
                width: double.infinity,
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _buttonGreen.withOpacity(0.6)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded,
                        color: _buttonGreen, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        g.returnedAt != null
                            ? '${_tr('Goal done · Returned to Main Wallet on')} ${DateFormat('MMM dd, yyyy · hh:mm a', _dateLocale).format(g.returnedAt!.toLocal())}'
                            : _tr('Goal done · Returned to Main Wallet'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.22)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const TrText(
                            'Frozen in Goal',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${_fmtGoalMoney(currentDisplay, viewCurrency)} ${_tr('can be returned back to your Main Card anytime.')}',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed:
                      isReturning ? null : () => _confirmReturnToWallet(g),
                      icon: isReturning
                          ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.keyboard_return_rounded, size: 16),
                      label: TrText(
                        isReturning ? 'Returning...' : 'Return to Wallet',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _buttonGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                          side:
                          const BorderSide(color: Colors.white, width: 1.2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState({required bool missingMainCard}) {
    final String message = missingMainCard
        ? _tr(
        'Create your main card first.\nOnce your main card is ready, you can create saving goals!')
        : switch (_filter) {
      _GoalFilter.pending => _searchQuery.isEmpty
          ? _tr('No pending goals.\nTap + to create a new saving goal!')
          : '${_tr('No pending goals match')} "$_searchQuery".',
      _GoalFilter.completed => _searchQuery.isEmpty
          ? _tr('No completed goals yet.')
          : '${_tr('No completed goals match')} "$_searchQuery".',
      _GoalFilter.all => _searchQuery.isEmpty
          ? _tr('No saving goals yet.\nTap + to create one!')
          : '${_tr('No goals match')} "$_searchQuery".',
    };

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.22),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Icon(
            missingMainCard
                ? Icons.credit_card_off_outlined
                : Icons.flag_outlined,
            size: 46,
            color: Colors.white.withOpacity(0.45),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.82),
              fontSize: 14.5,
              height: 1.4,
            ),
          ),
          if (missingMainCard) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openCreateMainCard,
              icon: const Icon(Icons.add_card, color: Colors.white, size: 18),
              label: const TrText(
                'Create Main Card',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _buttonGreen,
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: Colors.white, width: 1.3),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmReturnToWallet(SavingGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _darkGreen,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: Colors.white.withOpacity(0.6)),
        ),
        title: const TrText(
          'Return Funds to Main Wallet?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          '${_tr('Return')} ${_fmtGoalMoney(goal.currentAmount, goal.currency)} ${_tr('from completed goal')} "${_tr(goal.name)}" ${_tr('back to your Main Card?')}\n\n'
              '${_tr('The goal will stay in Completed with status "Returned to Main Wallet" and will no longer count in Saved in Goals.')}',
          style: TextStyle(color: Colors.white.withOpacity(0.85), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const TrText('Keep in Goal',
                style: TextStyle(color: Colors.white70)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: _buttonGreen),
            child: const TrText('Return to Wallet',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _returningGoalId = goal.id);
    try {
      final repo = await ref.read(goalRepositoryProvider.future);
      await repo.returnToWallet(goalId: goal.id);
      _invalidateAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText(
              'Returned ${_fmtGoalMoney(goal.currentAmount, goal.currency)} to your Main Wallet'),
          backgroundColor: _buttonGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText(
              'Failed: ${e.toString().replaceFirst('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _returningGoalId = null);
    }
  }

  Future<void> _confirmCancelGoal(SavingGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _darkGreen,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: Colors.white.withOpacity(0.6)),
        ),
        title: const TrText(
          'Cancel Goal?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          goal.currentAmount > 0
              ? '${_tr('Cancel')} "${_tr(goal.name)}" ${_tr('and refund')} ${_fmtGoalMoney(goal.currentAmount, goal.currency)} ${_tr('back to your Main Card?')}'
              : '${_tr('Cancel goal')} "${_tr(goal.name)}"?',
          style: TextStyle(color: Colors.white.withOpacity(0.85)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const TrText('Keep', style: TextStyle(color: Colors.white70)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const TrText('Cancel Goal',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final repo = await ref.read(goalRepositoryProvider.future);
      await repo.cancel(goal.id);
      _invalidateAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText('Goal "${goal.name}" cancelled'),
          backgroundColor: _buttonGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText(
              'Failed: ${e.toString().replaceFirst('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showContributeSheet(BuildContext context, SavingGoal goal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ContributeGoalSheet(
        goal: goal,
        onSuccess: _invalidateAll,
      ),
    );
  }

  void _showCreateGoalSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateGoalSheet(
        onSuccess: _invalidateAll,
      ),
    );
  }
}

// =============================================================================
// CREATE GOAL SHEET (Auto-disables until Main Card exists; live re-enables!)
// =============================================================================
class _CreateGoalSheet extends ConsumerStatefulWidget {
  final VoidCallback onSuccess;
  const _CreateGoalSheet({required this.onSuccess});

  @override
  ConsumerState<_CreateGoalSheet> createState() => _CreateGoalSheetState();
}

class _CreateGoalSheetState extends ConsumerState<_CreateGoalSheet> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();

  DateTime? _targetDate;
  String _currency = 'USD';
  bool _convertToUsd = true;
  bool _currencyInitialized = false;
  bool _isLoading = false;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  String get _dateLocale =>
      ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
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

  Widget _gradientField({required Widget child, double radius = 14}) {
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
        border: Border.all(color: Colors.white, width: 1.2),
      ),
      child: child,
    );
  }

  InputDecoration _budgetFieldDecoration(String hint) {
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
      disabledBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    );
  }

  Widget _goalChoicePill({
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

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final wallets = walletsAsync.valueOrNull ?? const <Wallet>[];
    final mainCard = wallets.isNotEmpty ? wallets.first : null;
    final hasCard = mainCard != null;

    if (hasCard && !_currencyInitialized) {
      _currencyInitialized = true;
      final cardCurrency = mainCard.currency.toUpperCase();
      _currency = cardCurrency == 'KHR' ? 'KHR' : 'USD';
      _convertToUsd = cardCurrency != 'KHR';
    }

    final rawEntered = double.tryParse(_targetCtrl.text.trim()) ?? 0.0;
    final convertedUsd = rawEntered / _goalKhrPerUsd;
    final finalCurrency =
    (_currency == 'KHR' && !_convertToUsd) ? 'KHR' : 'USD';
    final finalTarget = (_currency == 'KHR' && _convertToUsd)
        ? double.parse(convertedUsd.toStringAsFixed(2))
        : rawEntered;

    return Padding(
      padding:
      EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_gradientStart, _gradientEnd],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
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
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const TrText(
                  'Create Saving Goal',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const TrText(
                  'Enter target in USD or KHR (4,000 KHR = \$1). Convert to USD or keep in KHR.',
                  style: TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
                const SizedBox(height: 14),

                if (walletsAsync.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  )
                else if (!hasCard) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.32),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.amber.shade300,
                        width: 1.4,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              color: Colors.amber.shade200,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: TrText(
                                'Create Your Main Card First',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TrText(
                          'Saving goal fields are disabled until you create a main card. Once created, they will unlock automatically.',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.82),
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const CreateWalletScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add_card,
                              color: Colors.white, size: 18),
                          label: const TrText(
                            'Create Main Card',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: _buttonGreen,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                  color: Colors.white, width: 1.2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                IgnorePointer(
                  ignoring: !hasCard,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: hasCard ? 1.0 : 0.42,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _topSpanLabel('Goal Name'),
                        _gradientField(
                          child: TextFormField(
                            controller: _nameCtrl,
                            enabled: hasCard,
                            style: const TextStyle(color: Colors.white),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? _tr('Enter goal name')
                                : null,
                            decoration: _budgetFieldDecoration(
                                _tr('e.g. Emergency Fund')),
                          ),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _topSpanLabel('Target Money'),
                                  _gradientField(
                                    child: TextFormField(
                                      controller: _targetCtrl,
                                      enabled: hasCard,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                            RegExp(r'^\d+\.?\d{0,2}')),
                                      ],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      validator: (v) {
                                        final parsed =
                                        double.tryParse(v?.trim() ?? '');
                                        if (parsed == null || parsed <= 0) {
                                          return _tr('Enter > 0');
                                        }
                                        if (_currency == 'KHR' &&
                                            _convertToUsd &&
                                            (parsed / _goalKhrPerUsd) < 0.01) {
                                          return _tr('Min 40 KHR');
                                        }
                                        return null;
                                      },
                                      decoration: _budgetFieldDecoration(
                                        _currency == 'KHR'
                                            ? '${_tr('e.g.')} 400000'
                                            : '${_tr('e.g.')} 100.00',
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
                                      value: _currency,
                                      dropdownColor: _darkGreen,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      isExpanded: true,
                                      icon: const Icon(Icons.arrow_drop_down,
                                          color: Colors.white70),
                                      decoration: _budgetFieldDecoration(
                                          _tr('Currency')),
                                      items: const [
                                        DropdownMenuItem(
                                            value: 'USD', child: Text('USD')),
                                        DropdownMenuItem(
                                            value: 'KHR', child: Text('KHR')),
                                      ],
                                      onChanged: hasCard
                                          ? (v) {
                                        if (v != null) {
                                          setState(() => _currency = v);
                                        }
                                      }
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        if (_currency == 'KHR') ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.24),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: _buttonGreen.withOpacity(0.7)),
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
                                            fontSize: 11.5),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          _fmtGoalMoney(convertedUsd, 'USD'),
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: _buttonGreen,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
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
                                      child: _goalChoicePill(
                                        label: 'Convert to USD',
                                        selected: _convertToUsd,
                                        onTap: () => setState(
                                                () => _convertToUsd = true),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _goalChoicePill(
                                        label: 'Keep in KHR',
                                        selected: !_convertToUsd,
                                        onTap: () => setState(
                                                () => _convertToUsd = false),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        _topSpanLabel('Description (Optional)'),
                        _gradientField(
                          child: TextFormField(
                            controller: _descCtrl,
                            enabled: hasCard,
                            style: const TextStyle(color: Colors.white),
                            decoration: _budgetFieldDecoration(
                                _tr('e.g. Saving for a new laptop')),
                          ),
                        ),
                        const SizedBox(height: 12),

                        _topSpanLabel('Target Date (Optional)'),
                        _gradientField(
                          child: InkWell(
                            onTap: !hasCard
                                ? null
                                : () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now()
                                    .add(const Duration(days: 30)),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 3650)),
                              );
                              if (picked != null) {
                                setState(() => _targetDate = picked);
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
                                    _targetDate == null
                                        ? _tr('Select Target Date')
                                        : DateFormat('MMM dd, yyyy', _dateLocale)
                                        .format(_targetDate!),
                                    style: TextStyle(
                                      color: _targetDate == null
                                          ? Colors.white54
                                          : Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Icon(Icons.calendar_today_outlined,
                                      color: Colors.white70, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        FilledButton(
                          onPressed: (!hasCard || _isLoading)
                              ? null
                              : () async {
                            if (!(_formKey.currentState?.validate() ??
                                false)) {
                              return;
                            }
                            final entered =
                            double.parse(_targetCtrl.text.trim());
                            final resolvedCurrency =
                            (_currency == 'KHR' && !_convertToUsd)
                                ? 'KHR'
                                : 'USD';
                            final resolvedTarget =
                            (_currency == 'KHR' && _convertToUsd)
                                ? double.parse(
                              (entered / _goalKhrPerUsd)
                                  .toStringAsFixed(2),
                            )
                                : entered;

                            final rawDesc = _descCtrl.text.trim();
                            final resolvedDesc =
                            (_currency == 'KHR' && _convertToUsd)
                                ? (rawDesc.isEmpty
                                ? 'Converted from ${NumberFormat('#,##0').format(entered)} KHR'
                                : '$rawDesc (${NumberFormat('#,##0').format(entered)} KHR)')
                                : rawDesc;

                            setState(() => _isLoading = true);
                            try {
                              final repo = await ref
                                  .read(goalRepositoryProvider.future);
                              await repo.create(
                                name: _nameCtrl.text.trim(),
                                description: resolvedDesc,
                                targetAmount: resolvedTarget,
                                currency: resolvedCurrency,
                                linkedCardId: mainCard.id,
                                targetDate: _targetDate,
                              );
                              widget.onSuccess();
                              if (mounted) Navigator.pop(context);
                            } catch (e) {
                              if (!mounted) return;
                              setState(() => _isLoading = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: TrText(
                                      'Failed: ${e.toString().replaceFirst('Exception: ', '')}'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _buttonGreen,
                            disabledBackgroundColor: Colors.grey.shade700,
                            padding: const EdgeInsets.symmetric(
                                vertical: 15, horizontal: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            side: const BorderSide(
                                color: Colors.white, width: 1.5),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                              : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              !hasCard
                                  ? _tr('Create Main Card First')
                                  : (rawEntered > 0
                                  ? '${_tr('Create Goal')} (${_fmtGoalMoney(finalTarget, finalCurrency)})'
                                  : _tr('Create Goal')),
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// CONTRIBUTE / ADD FUNDS TO GOAL SHEET
// =============================================================================
class _ContributeGoalSheet extends ConsumerStatefulWidget {
  final SavingGoal goal;
  final VoidCallback onSuccess;
  const _ContributeGoalSheet({required this.goal, required this.onSuccess});

  @override
  ConsumerState<_ContributeGoalSheet> createState() =>
      _ContributeGoalSheetState();
}

class _ContributeGoalSheetState extends ConsumerState<_ContributeGoalSheet> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  late String _inputCurrency;
  bool _isLoading = false;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  @override
  void initState() {
    super.initState();
    _inputCurrency =
    widget.goal.currency.toUpperCase() == 'KHR' ? 'KHR' : 'USD';
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Widget _topSpanLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2, right: 2),
      child: TrText(
        text,
        style: TextStyle(
          color: Colors.white.withOpacity(0.9),
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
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

  InputDecoration _budgetFieldDecoration(String hint, {Widget? prefixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: Colors.transparent,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    );
  }

  void _fillRemaining(double remainingInGoal, String goalCur) {
    if (remainingInGoal <= 0) return;
    final inInputCur =
    _convertGoalMoney(remainingInGoal, goalCur, _inputCurrency);
    _amountCtrl.text = _inputCurrency == 'USD'
        ? inInputCur.toStringAsFixed(2)
        : inInputCur.round().toString();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final wallets = walletsAsync.valueOrNull ?? const <Wallet>[];
    final mainCard = wallets.isNotEmpty ? wallets.first : null;
    final hasCard = mainCard != null;

    final goalCur = widget.goal.currency.toUpperCase();
    final cardCur = mainCard?.currency.toUpperCase() ?? 'USD';
    final availableInCard = mainCard?.displayBalance ?? 0.0;

    final remainingInGoal = double.parse(
      (widget.goal.targetAmount - widget.goal.currentAmount)
          .clamp(0.0, double.infinity)
          .toStringAsFixed(2),
    );

    final rawEntered = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final amountInGoalCurrency =
    _convertGoalMoney(rawEntered, _inputCurrency, goalCur);
    final finalAmountToSubmit = goalCur == 'USD'
        ? double.parse(amountInGoalCurrency.toStringAsFixed(2))
        : amountInGoalCurrency.roundToDouble();
    final amountInCardCurrency =
    _convertGoalMoney(rawEntered, _inputCurrency, cardCur);

    final exceedsGoal = finalAmountToSubmit > remainingInGoal + 1e-6;
    final exceedsCard =
        hasCard && amountInCardCurrency > availableInCard + 0.0001;
    final hasError = exceedsGoal || exceedsCard;

    final currentPct = widget.goal.targetAmount <= 0
        ? 0.0
        : (widget.goal.currentAmount / widget.goal.targetAmount) * 100.0;
    final projectedPct = widget.goal.targetAmount <= 0
        ? 0.0
        : ((widget.goal.currentAmount + finalAmountToSubmit) /
        widget.goal.targetAmount) *
        100.0;

    final equivalentOther = _inputCurrency == 'KHR'
        ? _fmtGoalMoney(rawEntered / _goalKhrPerUsd, 'USD')
        : _fmtGoalMoney(rawEntered * _goalKhrPerUsd, 'KHR');

    final canSubmit = hasCard &&
        !_isLoading &&
        remainingInGoal > 0 &&
        rawEntered > 0 &&
        !exceedsGoal &&
        !exceedsCard;

    final String buttonLabel;
    if (!hasCard) {
      buttonLabel = _tr('Create Main Card First');
    } else if (exceedsGoal) {
      buttonLabel =
      '${_tr('Exceeds Goal')} (${_tr('Max')} ${_fmtGoalMoney(remainingInGoal, goalCur)})';
    } else if (exceedsCard) {
      buttonLabel = _tr('Exceeds Card Balance');
    } else {
      buttonLabel =
      '${_tr('Confirm & Freeze')} (${_fmtGoalMoney(finalAmountToSubmit, goalCur)})';
    }

    return Padding(
      padding:
      EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_gradientStart, _gradientEnd],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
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
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${_tr('Add Funds to')} "${_tr(widget.goal.name)}"',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasCard
                                  ? '${_tr('Card Available')}: ${_fmtGoalMoney(availableInCard, cardCur)}'
                                  : _tr('Main Card Required'),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.82),
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_tr('Goal Remaining')}: ${_fmtGoalMoney(remainingInGoal, goalCur)}',
                              style: TextStyle(
                                color: Colors.lightBlue.shade200,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasCard && remainingInGoal > 0) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _fillRemaining(remainingInGoal, goalCur),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _buttonGreen.withOpacity(0.28),
                              borderRadius: BorderRadius.circular(14),
                              border:
                              Border.all(color: _buttonGreen, width: 1.2),
                            ),
                            child: const TrText(
                              'Fill Max',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (!hasCard && !walletsAsync.isLoading) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.32),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.amber.shade300,
                          width: 1.4,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                color: Colors.amber.shade200,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: TrText(
                                  'Create Your Main Card First',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TrText(
                            'You need an active main card to fund this goal.',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.82),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const CreateWalletScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.add_card,
                                color: Colors.white, size: 18),
                            label: const TrText(
                              'Create Main Card',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: _buttonGreen,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(
                                    color: Colors.white, width: 1.2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  IgnorePointer(
                    ignoring: !hasCard,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity: hasCard ? 1.0 : 0.42,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _topSpanLabel('Fund Amount'),
                                    _gradientField(
                                      borderColor: hasError
                                          ? Colors.redAccent
                                          : Colors.white,
                                      child: TextFormField(
                                        controller: _amountCtrl,
                                        enabled: hasCard,
                                        autofocus: hasCard,
                                        onChanged: (_) => setState(() {}),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(
                                              RegExp(r'^\d+\.?\d{0,2}')),
                                        ],
                                        style: TextStyle(
                                          color: hasError
                                              ? Colors.red.shade200
                                              : Colors.white,
                                          fontSize: 19,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        validator: (val) {
                                          if (val == null ||
                                              val.trim().isEmpty) {
                                            return null;
                                          }
                                          if (remainingInGoal <= 0) {
                                            return _tr('Goal already reached');
                                          }
                                          final parsed =
                                          double.tryParse(val.trim());
                                          if (parsed == null || parsed <= 0) {
                                            return _tr('Enter > 0');
                                          }
                                          if (_inputCurrency == 'KHR' &&
                                              goalCur == 'USD' &&
                                              (parsed / _goalKhrPerUsd) <
                                                  0.01) {
                                            return _tr('Min 40 KHR');
                                          }
                                          final inGoalCur = _convertGoalMoney(
                                              parsed, _inputCurrency, goalCur);
                                          final submitAmt = goalCur == 'USD'
                                              ? double.parse(
                                              inGoalCur.toStringAsFixed(2))
                                              : inGoalCur.roundToDouble();
                                          if (submitAmt >
                                              remainingInGoal + 1e-6) {
                                            return '${_tr('Max')} ${_fmtGoalMoney(remainingInGoal, goalCur)}';
                                          }
                                          final inCardCur = _convertGoalMoney(
                                            parsed,
                                            _inputCurrency,
                                            cardCur,
                                          );
                                          if (inCardCur >
                                              availableInCard + 0.0001) {
                                            return _tr('Exceeds card balance');
                                          }
                                          return null;
                                        },
                                        decoration: _budgetFieldDecoration(
                                          _inputCurrency == 'KHR'
                                              ? '${_tr('e.g.')} 40000'
                                              : '${_tr('e.g.')} 10.00',
                                          prefixIcon: Padding(
                                            padding: EdgeInsets.only(
                                              left: 14,
                                              right: 6,
                                              top: _inputCurrency == 'KHR'
                                                  ? 15
                                                  : 12,
                                            ),
                                            child: Text(
                                              _inputCurrency == 'KHR'
                                                  ? 'KHR'
                                                  : '\$',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize:
                                                _inputCurrency == 'KHR'
                                                    ? 13
                                                    : 20,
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
                                        dropdownColor: _darkGreen,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        isExpanded: true,
                                        icon: const Icon(Icons.arrow_drop_down,
                                            color: Colors.white70),
                                        decoration: _budgetFieldDecoration(
                                            _tr('Currency')),
                                        items: const [
                                          DropdownMenuItem(
                                              value: 'USD', child: Text('USD')),
                                          DropdownMenuItem(
                                              value: 'KHR', child: Text('KHR')),
                                        ],
                                        onChanged: hasCard
                                            ? (v) {
                                          if (v != null) {
                                            setState(
                                                    () => _inputCurrency = v);
                                          }
                                        }
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.24),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: hasError
                                    ? Colors.redAccent
                                    : _buttonGreen.withOpacity(0.65),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _inputCurrency != goalCur
                                            ? '${_tr('Auto-converted')} ($goalCur):'
                                            : '${_tr('Equivalent')} (${_inputCurrency == 'KHR' ? 'USD' : 'KHR'}):',
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          _inputCurrency != goalCur
                                              ? _fmtGoalMoney(
                                              finalAmountToSubmit, goalCur)
                                              : equivalentOther,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: hasError
                                                ? Colors.redAccent.shade100
                                                : _buttonGreen,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Flexible(
                                      child: TrText(
                                        'Goal Progress:',
                                        style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          '${currentPct.toStringAsFixed(2)}% → ${projectedPct.toStringAsFixed(2)}%',
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: exceedsGoal
                                                ? Colors.redAccent.shade100
                                                : Colors.lightBlueAccent,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (hasError) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.error_outline_rounded,
                                          color: Colors.redAccent.shade100,
                                          size: 15),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          exceedsGoal
                                              ? '${_tr('Cannot exceed remaining goal target')} (${_tr('max')} ${_fmtGoalMoney(remainingInGoal, goalCur)}).'
                                              : '${_tr('Insufficient card balance')} (${_tr('available')} ${_fmtGoalMoney(availableInCard, cardCur)}).',
                                          style: TextStyle(
                                            color: Colors.redAccent.shade100,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: !canSubmit
                                ? null
                                : () async {
                              if (!(_formKey.currentState?.validate() ??
                                  false)) {
                                return;
                              }
                              final parsed =
                              double.parse(_amountCtrl.text.trim());
                              final converted = _convertGoalMoney(
                                  parsed, _inputCurrency, goalCur);
                              final submitAmt = goalCur == 'USD'
                                  ? double.parse(
                                  converted.toStringAsFixed(2))
                                  : converted.roundToDouble();

                              setState(() => _isLoading = true);
                              try {
                                final repo = await ref
                                    .read(goalRepositoryProvider.future);
                                await repo.contribute(
                                  goalId: widget.goal.id,
                                  amount: submitAmt,
                                );
                                widget.onSuccess();
                                if (!mounted) return;
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  SnackBar(
                                    content: TrText(
                                        'Added ${_fmtGoalMoney(submitAmt, goalCur)} to "${widget.goal.name}"'),
                                    backgroundColor: _buttonGreen,
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                setState(() => _isLoading = false);
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  SnackBar(
                                    content: TrText(
                                        'Failed: ${e.toString().replaceFirst('Exception: ', '')}'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: _buttonGreen,
                              disabledBackgroundColor: hasError
                                  ? Colors.red.shade900.withOpacity(0.75)
                                  : Colors.grey.shade700,
                              disabledForegroundColor: Colors.white70,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 15, horizontal: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              side: BorderSide(
                                  color: hasError
                                      ? Colors.redAccent.shade100
                                      : Colors.white,
                                  width: 1.5),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                                : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                buttonLabel,
                                maxLines: 1,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}