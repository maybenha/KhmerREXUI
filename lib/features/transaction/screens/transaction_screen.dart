import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../core/localization/translation_provider.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_providers.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../wallet/screens/wallet_carousel.dart';
import 'transaction_detail_screen.dart';

class TransactionScreen extends ConsumerStatefulWidget {
  const TransactionScreen({super.key});

  @override
  ConsumerState<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends ConsumerState<TransactionScreen> {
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

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay; // null = list all transactions by default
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

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(transactionsProvider);
    final filter = ref.watch(transactionFilterProvider);
    final isBalanceVisible = ref.watch(homeBalanceVisibleProvider);
    final currentLang = ref.watch(localeProvider).languageCode;
    final dateLocale = currentLang == 'km' ? 'km' : 'en_US';

    final allItems = async.valueOrNull ?? const <TransactionItem>[];
    final Map<String, List<TransactionItem>> txnsByDay = {};
    for (final t in allItems) {
      final key = DateFormat('yyyy-MM-dd').format(t.txnDate);
      txnsByDay.putIfAbsent(key, () => []).add(t);
    }

    const double cardMargin = 20.0;
    final double scrollBottomPadding = math.max(
      110.0,
      MediaQuery.of(context).padding.bottom + 24.0,
    );

    // NOTE: No Scaffold AppBar — MainShell provides the header
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // BACKGROUND IMAGE
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                Container(color: _darkGreen),
          ),

          // GREEN GRADIENT OVERLAY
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

          // FOREGROUND CONTENT (extends behind floating bottom navbar)
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: _darkGreen,
              onRefresh: () async {
                ref.invalidate(transactionsProvider);
                ref.invalidate(walletsProvider);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  left: cardMargin,
                  right: cardMargin,
                  top: 10,
                  bottom: scrollBottomPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- CALENDAR WITH TRANSACTION COUNT BADGE ---
                    _buildCalendar(txnsByDay, dateLocale),
                    const SizedBox(height: 12),

                    // --- COMPACT SEARCH BAR ---
                    TextField(
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        prefixIcon:
                        const Icon(Icons.search, color: Colors.white70),
                        hintText: _tr('Search transactions'),
                        hintStyle: const TextStyle(color: Colors.white54),
                        isDense: true,
                        filled: true,
                        fillColor: Colors.black.withOpacity(0.2),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                          BorderSide(color: Colors.white.withOpacity(0.3)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: _buttonGreen, width: 2),
                        ),
                      ),
                      onChanged: (v) => ref
                          .read(transactionFilterProvider.notifier)
                          .state = filter.copyWith(search: v),
                    ),
                    const SizedBox(height: 10),

                    // --- WALLET FILTER CHIPS ---
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _buildChip(
                            label: 'All',
                            isSelected: filter.walletId == null,
                            onSelected: () => ref
                                .read(transactionFilterProvider.notifier)
                                .state = filter.copyWith(walletId: null),
                          ),
                          const SizedBox(width: 8),
                          for (final w in (ref
                              .watch(walletsProvider)
                              .valueOrNull ??
                              [])) ...[
                            _buildChip(
                              label: w.name,
                              isSelected: filter.walletId == w.id,
                              onSelected: () => ref
                                  .read(transactionFilterProvider.notifier)
                                  .state = filter.copyWith(walletId: w.id),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // --- TRANSACTION LIST SECTION WITH WHITE STROKE ---
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            _gradientStart.withOpacity(0.95),
                            _gradientEnd.withOpacity(0.95),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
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
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // --- TRANSACTION HEADER ---
                          Row(
                            children: [
                              const Flexible(
                                child: TrText(
                                  'Transactions',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (_selectedDay != null) ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedDay = null),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _buttonGreen.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.6),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          DateFormat('dd MMM', dateLocale)
                                              .format(_selectedDay!),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.close,
                                          color: Colors.white,
                                          size: 13,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              GestureDetector(
                                onTap: () =>
                                    toggleHomeBalanceVisibility(context, ref),
                                child: Icon(
                                  isBalanceVisible
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Colors.white.withOpacity(0.85),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.receipt_long_outlined,
                                color: Colors.white70,
                                size: 20,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // --- TYPE FILTER CHIPS BELOW TRANSACTIONS HEADER ---
                          _buildTxTypeFilterBar(
                            _selectedDay == null
                                ? allItems
                                : allItems
                                .where(
                                    (t) => isSameDay(t.txnDate, _selectedDay))
                                .toList(),
                          ),
                          const SizedBox(height: 12),

                          // --- TRANSACTION LIST ---
                          async.when(
                            loading: () => const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(
                                child: CircularProgressIndicator(
                                    color: Colors.white),
                              ),
                            ),
                            error: (e, _) => Padding(
                              padding: const EdgeInsets.all(24),
                              child: Center(
                                child: Text(
                                  '${_tr('Failed')}: $e',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                            data: (items) {
                              final dayFiltered = _selectedDay == null
                                  ? items
                                  : items
                                  .where((t) =>
                                  isSameDay(t.txnDate, _selectedDay))
                                  .toList();

                              final filteredItems = dayFiltered
                                  .where((t) =>
                                  _matchesTxFilter(t, _selectedTxFilter))
                                  .toList();

                              if (filteredItems.isEmpty) {
                                final emptyPrefix = _selectedTxFilter == 'All'
                                    ? _tr('No transactions on')
                                    : _tr('No $_selectedTxFilter transactions on');
                                return Padding(
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 32),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.receipt_long_outlined,
                                        size: 50,
                                        color: Colors.white.withOpacity(0.3),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        _selectedDay == null
                                            ? (_selectedTxFilter == 'All'
                                            ? _tr('No transactions')
                                            : _tr(
                                            'No $_selectedTxFilter transactions'))
                                            : '$emptyPrefix ${DateFormat('dd MMM yyyy', dateLocale).format(_selectedDay!)}',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              return Column(
                                children: filteredItems.map((t) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _buildTransactionTile(
                                      context,
                                      t,
                                      isBalanceVisible,
                                      dateLocale,
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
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

  Widget _buildTxTypeFilterBar(List<TransactionItem> baseItems) {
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
              baseItems.where((t) => _matchesTxFilter(t, label)).length;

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

  // --- CALENDAR WIDGET ---
  Widget _buildCalendar(
      Map<String, List<TransactionItem>> txnsByDay,
      String dateLocale,
      ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _gradientStart.withOpacity(0.95),
            _gradientEnd.withOpacity(0.95)
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: TableCalendar(
        locale: dateLocale,
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) =>
        _selectedDay != null && isSameDay(_selectedDay, day),
        calendarFormat: CalendarFormat.month,
        availableCalendarFormats: const {CalendarFormat.month: 'Month'},
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            if (_selectedDay != null && isSameDay(_selectedDay, selectedDay)) {
              _selectedDay = null;
            } else {
              _selectedDay = selectedDay;
            }
            _focusedDay = focusedDay;
          });
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
        rowHeight: 52,
        daysOfWeekHeight: 26,
        calendarBuilders: CalendarBuilders(
          defaultBuilder: (context, day, focusedDay) => _buildCalendarDayCell(
            day: day,
            count: (txnsByDay[DateFormat('yyyy-MM-dd').format(day)] ?? const [])
                .length,
          ),
          todayBuilder: (context, day, focusedDay) => _buildCalendarDayCell(
            day: day,
            count: (txnsByDay[DateFormat('yyyy-MM-dd').format(day)] ?? const [])
                .length,
            isToday: true,
          ),
          selectedBuilder: (context, day, focusedDay) => _buildCalendarDayCell(
            day: day,
            count: (txnsByDay[DateFormat('yyyy-MM-dd').format(day)] ?? const [])
                .length,
            isSelected: true,
          ),
          outsideBuilder: (context, day, focusedDay) => _buildCalendarDayCell(
            day: day,
            count: (txnsByDay[DateFormat('yyyy-MM-dd').format(day)] ?? const [])
                .length,
            isOutside: true,
          ),
        ),
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          leftChevronIcon:
          Icon(Icons.chevron_left, color: Colors.white, size: 20),
          rightChevronIcon:
          Icon(Icons.chevron_right, color: Colors.white, size: 20),
        ),
        daysOfWeekStyle: const DaysOfWeekStyle(
          weekdayStyle: TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
          weekendStyle: TextStyle(
            color: Colors.white60,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarDayCell({
    required DateTime day,
    required int count,
    bool isToday = false,
    bool isSelected = false,
    bool isOutside = false,
  }) {
    final Color bgColor;
    final BoxBorder? border;

    if (isSelected) {
      bgColor = Colors.white.withOpacity(count > 0 ? 0.32 : 0.22);
      border = Border.all(color: Colors.white, width: 1.6);
    } else if (isToday) {
      bgColor = Colors.white.withOpacity(0.14);
      border = null;
    } else {
      bgColor = Colors.transparent;
      border = null;
    }

    final textColor = isSelected
        ? Colors.white
        : isOutside
        ? Colors.white30
        : Colors.white;

    return Container(
      width: double.infinity,
      height: double.infinity,
      margin: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: border,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${day.day}',
            style: TextStyle(
              color: textColor,
              fontSize: 13,
              fontWeight:
              isSelected || isToday ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          if (count > 0) ...[
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.black.withOpacity(0.35)
                    : Colors.amber.shade700.withOpacity(isOutside ? 0.45 : 0.9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: isOutside ? Colors.white70 : Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- WALLET FILTER CHIP ---
  Widget _buildChip({
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: TrText(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      backgroundColor: _darkGreen,
      selectedColor: Colors.red.shade700,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.white70,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 13,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? Colors.transparent : Colors.white.withOpacity(0.3),
          width: 1,
        ),
      ),
    );
  }

  // --- TRANSACTION TILE ---
  Widget _buildTransactionTile(
      BuildContext context,
      TransactionItem t,
      bool isBalanceVisible,
      String dateLocale,
      ) {
    final fmt = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final type = t.type.toUpperCase();
    final cat = (t.category ?? '').toLowerCase();

    Color color;
    IconData icon;
    String sign;

    if (t.isIncome) {
      color = Colors.green.shade300;
      sign = '+';
    } else if (t.isTransfer) {
      color = Colors.blue.shade300;
      sign = '';
    } else {
      color = Colors.red.shade300;
      sign = '-';
    }

    if (cat == 'saving goal') {
      icon = Icons.flag_rounded;
    } else if (cat == 'goal refund' || cat == 'budget refund') {
      icon = Icons.keyboard_return_rounded;
    } else if (cat == 'budget') {
      icon = Icons.pie_chart_rounded;
    } else if (type == 'DEPOSIT') {
      icon = Icons.add_circle_outline_rounded;
    } else if (type == 'WITHDRAWAL') {
      icon = Icons.outbox_outlined;
    } else if (t.isTransfer || type == 'TRANSFER' || type == 'PAYMENT') {
      icon = Icons.swap_horiz_rounded;
    } else if (t.isIncome) {
      icon = Icons.arrow_downward_rounded;
    } else {
      icon = Icons.arrow_upward_rounded;
    }

    final catLabel = _tr(t.category ?? t.type);

    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TransactionDetailScreen(transactionId: t.id),
      )),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.22),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.45), width: 1.1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TrText(
                    t.description ?? t.category ?? t.type,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$catLabel · ${DateFormat('dd MMM yyyy · HH:mm', dateLocale).format(t.txnDate)}',
                    style: TextStyle(
                        fontSize: 10, color: Colors.white.withOpacity(0.5)),
                  ),
                ],
              ),
            ),
            Text(
              isBalanceVisible ? '$sign${fmt.format(t.amount)}' : '$sign\$ ••••',
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}