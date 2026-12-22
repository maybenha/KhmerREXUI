import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_providers.dart';
import 'transaction_detail_screen.dart';

class TransactionCalendarScreen extends ConsumerStatefulWidget {
  const TransactionCalendarScreen({super.key});
  @override
  ConsumerState<TransactionCalendarScreen> createState() => _State();
}

class _State extends ConsumerState<TransactionCalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed: $e')),
        data: (items) {
          final byDay = <String, List<TransactionItem>>{};
          for (final t in items) {
            final key = DateFormat('yyyy-MM-dd').format(t.txnDate);
            byDay.putIfAbsent(key, () => []).add(t);
          }
          final dayItems = byDay[DateFormat('yyyy-MM-dd').format(_selected)] ?? [];

          double dayIncome = 0, dayExpense = 0;
          for (final t in dayItems) {
            if (t.isIncome) dayIncome += t.amount;
            if (t.isExpense) dayExpense += t.amount;
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _monthHeader(),
              const SizedBox(height: 8),
              _weekdayRow(),
              _grid(byDay),
              const Divider(height: 32),
              Text(DateFormat('EEEE, dd MMMM yyyy').format(_selected),
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  _pill('Income', dayIncome, Colors.green),
                  const SizedBox(width: 8),
                  _pill('Expense', dayExpense, Colors.red),
                ],
              ),
              const SizedBox(height: 12),
              if (dayItems.isEmpty)
                const Text('No transactions on this day.')
              else
                ...dayItems.map(_tile),
            ],
          );
        },
      ),
    );
  }

  Widget _monthHeader() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      IconButton(
        icon: const Icon(Icons.chevron_left),
        onPressed: () => setState(
                () => _month = DateTime(_month.year, _month.month - 1)),
      ),
      Text(DateFormat('MMMM yyyy').format(_month),
          style: Theme.of(context).textTheme.titleLarge),
      IconButton(
        icon: const Icon(Icons.chevron_right),
        onPressed: () => setState(
                () => _month = DateTime(_month.year, _month.month + 1)),
      ),
    ],
  );

  Widget _weekdayRow() => Row(
    children: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        .map((d) => Expanded(
      child: Center(
        child: Text(d,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ),
    ))
        .toList(),
  );

  Widget _grid(Map<String, List<TransactionItem>> byDay) {
    final first = DateTime(_month.year, _month.month, 1);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday - 1; // Mon=1 → 0
    final cells = <Widget>[];

    for (var i = 0; i < leading; i++) cells.add(const SizedBox());

    for (var d = 1; d <= days; d++) {
      final date = DateTime(_month.year, _month.month, d);
      final key = DateFormat('yyyy-MM-dd').format(date);
      final txns = byDay[key] ?? const [];
      final hasIncome = txns.any((t) => t.isIncome);
      final hasExpense = txns.any((t) => t.isExpense);
      final isSel = _selected.year == date.year &&
          _selected.month == date.month &&
          _selected.day == date.day;

      cells.add(GestureDetector(
        onTap: () => setState(() => _selected = date),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSel
                ? Theme.of(context).colorScheme.primary.withOpacity(0.15)
                : null,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$d', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (hasIncome)
                    Container(
                      width: 4, height: 4,
                      decoration: const BoxDecoration(
                          color: Colors.green, shape: BoxShape.circle),
                    ),
                  if (hasIncome && hasExpense) const SizedBox(width: 2),
                  if (hasExpense)
                    Container(
                      width: 4, height: 4,
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                    ),
                ],
              ),
            ],
          ),
        ),
      ));
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.9,
      children: cells,
    );
  }

  Widget _pill(String label, double amount, Color color) {
    final fmt = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text('$label ${fmt.format(amount)}',
          style: TextStyle(color: color, fontSize: 12)),
    );
  }

  Widget _tile(TransactionItem t) {
    final fmt = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    Color color = t.isIncome ? Colors.green : Colors.red;
    String sign = t.isIncome ? '+' : '-';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(t.description ?? t.category ?? t.type),
      subtitle: Text(DateFormat('HH:mm').format(t.txnDate)),
      trailing: Text('$sign${fmt.format(t.amount)}',
          style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TransactionDetailScreen(transactionId: t.id),
      )),
    );
  }
}