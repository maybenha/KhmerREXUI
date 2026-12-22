class AnalyticsSummary {
  final double totalBalance;
  final double totalIncome;
  final double totalExpenses;
  final double net;
  final int activeCardCount;
  final int transactionCount;

  AnalyticsSummary({
    required this.totalBalance,
    required this.totalIncome,
    required this.totalExpenses,
    required this.net,
    required this.activeCardCount,
    required this.transactionCount,
  });

  factory AnalyticsSummary.fromJson(Map<String, dynamic> j) => AnalyticsSummary(
    totalBalance: (j['totalBalance'] as num).toDouble(),
    totalIncome: (j['totalIncome'] as num).toDouble(),
    totalExpenses: (j['totalExpenses'] as num).toDouble(),
    net: (j['net'] as num).toDouble(),
    activeCardCount: (j['activeCardCount'] as num).toInt(),
    transactionCount: (j['transactionCount'] as num).toInt(),
  );
}

class PeriodPoint {
  final String label;
  final double income;
  final double expense;
  final double net;
  PeriodPoint({
    required this.label,
    required this.income,
    required this.expense,
    required this.net,
  });

  factory PeriodPoint.fromJson(Map<String, dynamic> j) => PeriodPoint(
    label: j['label'] as String,
    income: (j['income'] as num).toDouble(),
    expense: (j['expense'] as num).toDouble(),
    net: (j['net'] as num).toDouble(),
  );
}

class CategoryBreakdown {
  final String category;
  final double amount;
  final double percentage;
  CategoryBreakdown({
    required this.category,
    required this.amount,
    required this.percentage,
  });

  factory CategoryBreakdown.fromJson(Map<String, dynamic> j) =>
      CategoryBreakdown(
        category: j['category'] as String,
        amount: (j['amount'] as num).toDouble(),
        percentage: (j['percentage'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
    'category': category,
    'amount': amount,
    'percentage': percentage,
  };
}

class GrowthPoint {
  final String label;
  final double balance;
  GrowthPoint({required this.label, required this.balance});

  factory GrowthPoint.fromJson(Map<String, dynamic> j) => GrowthPoint(
    label: j['label'] as String,
    balance: (j['balance'] as num).toDouble(),
  );
}

class AnalyticsBundle {
  final AnalyticsSummary summary;
  final List<PeriodPoint> daily;
  final List<PeriodPoint> monthly;
  final List<PeriodPoint> yearly;
  final List<CategoryBreakdown> expenseByCategory;
  final List<CategoryBreakdown> incomeByCategory;
  final List<GrowthPoint> walletGrowth;

  AnalyticsBundle({
    required this.summary,
    required this.daily,
    required this.monthly,
    required this.yearly,
    required this.expenseByCategory,
    required this.incomeByCategory,
    required this.walletGrowth,
  });

  factory AnalyticsBundle.fromJson(Map<String, dynamic> j) => AnalyticsBundle(
    summary:
    AnalyticsSummary.fromJson(j['summary'] as Map<String, dynamic>),
    daily: (j['daily'] as List)
        .map((e) => PeriodPoint.fromJson(e as Map<String, dynamic>))
        .toList(),
    monthly: (j['monthly'] as List)
        .map((e) => PeriodPoint.fromJson(e as Map<String, dynamic>))
        .toList(),
    yearly: (j['yearly'] as List)
        .map((e) => PeriodPoint.fromJson(e as Map<String, dynamic>))
        .toList(),
    expenseByCategory: (j['expenseByCategory'] as List)
        .map((e) => CategoryBreakdown.fromJson(e as Map<String, dynamic>))
        .toList(),
    incomeByCategory: (j['incomeByCategory'] as List)
        .map((e) => CategoryBreakdown.fromJson(e as Map<String, dynamic>))
        .toList(),
    walletGrowth: (j['walletGrowth'] as List)
        .map((e) => GrowthPoint.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

enum ReportPeriod { day, week, month, year }

extension ReportPeriodX on ReportPeriod {
  String get label {
    switch (this) {
      case ReportPeriod.day:
        return 'Day';
      case ReportPeriod.week:
        return 'Week';
      case ReportPeriod.month:
        return 'Month';
      case ReportPeriod.year:
        return 'Year';
    }
  }

  static ReportPeriod fromString(String value) {
    switch (value.toUpperCase()) {
      case 'DAY':
        return ReportPeriod.day;
      case 'WEEK':
        return ReportPeriod.week;
      case 'YEAR':
        return ReportPeriod.year;
      case 'MONTH':
      default:
        return ReportPeriod.month;
    }
  }
}

class ReportLineItem {
  final String title;
  final double currentAmount;
  final double overallAmount;

  const ReportLineItem({
    required this.title,
    required this.currentAmount,
    required this.overallAmount,
  });
}

class ReportTxnEntry {
  final DateTime date;
  final String title;
  final String category;
  final String type;
  final double amount;
  final bool isIncome;

  const ReportTxnEntry({
    required this.date,
    required this.title,
    required this.category,
    required this.type,
    required this.amount,
    required this.isIncome,
  });

  factory ReportTxnEntry.fromJson(Map<String, dynamic> j) => ReportTxnEntry(
    date: DateTime.parse(j['date'].toString()).toLocal(),
    title: (j['title'] ?? '') as String,
    category: (j['category'] ?? '') as String,
    type: (j['type'] ?? '') as String,
    amount: (j['amount'] as num).toDouble(),
    isIncome: (j['isIncome'] as bool?) ?? false,
  );

  Map<String, dynamic> toJson() => {
    'date': date.toUtc().toIso8601String(),
    'title': title,
    'category': category,
    'type': type,
    'amount': amount,
    'isIncome': isIncome,
  };
}

class FinancialReportItem {
  final String id;
  final String fileName;
  final ReportPeriod period;
  final String periodRangeLabel;
  final DateTime generatedAt;
  final String cardName;
  final double cardBalance;
  final double goalsFunded;
  final double budgetsAllocated;
  final double periodIncome;
  final double periodExpense;
  final double periodNet;
  final double overallIncome;
  final double overallExpense;
  final double overallNet;
  final int periodTxnCount;
  final int overallTxnCount;
  final List<CategoryBreakdown> expenseCategories;
  final List<CategoryBreakdown> incomeCategories;
  final List<ReportTxnEntry> transactions;

  const FinancialReportItem({
    required this.id,
    required this.fileName,
    required this.period,
    required this.periodRangeLabel,
    required this.generatedAt,
    required this.cardName,
    required this.cardBalance,
    required this.goalsFunded,
    required this.budgetsAllocated,
    required this.periodIncome,
    required this.periodExpense,
    required this.periodNet,
    required this.overallIncome,
    required this.overallExpense,
    required this.overallNet,
    required this.periodTxnCount,
    required this.overallTxnCount,
    required this.expenseCategories,
    required this.incomeCategories,
    required this.transactions,
  });

  factory FinancialReportItem.fromJson(Map<String, dynamic> j) =>
      FinancialReportItem(
        id: j['id'].toString(),
        fileName: (j['fileName'] ?? '') as String,
        period: ReportPeriodX.fromString((j['period'] ?? 'MONTH').toString()),
        periodRangeLabel: (j['periodRangeLabel'] ?? '') as String,
        generatedAt: DateTime.parse(j['generatedAt'].toString()).toLocal(),
        cardName: (j['cardName'] ?? 'Main Card') as String,
        cardBalance: (j['cardBalance'] as num).toDouble(),
        goalsFunded: (j['goalsFunded'] as num).toDouble(),
        budgetsAllocated: (j['budgetsAllocated'] as num).toDouble(),
        periodIncome: (j['periodIncome'] as num).toDouble(),
        periodExpense: (j['periodExpense'] as num).toDouble(),
        periodNet: (j['periodNet'] as num).toDouble(),
        overallIncome: (j['overallIncome'] as num).toDouble(),
        overallExpense: (j['overallExpense'] as num).toDouble(),
        overallNet: (j['overallNet'] as num).toDouble(),
        periodTxnCount: (j['periodTxnCount'] as num).toInt(),
        overallTxnCount: (j['overallTxnCount'] as num).toInt(),
        expenseCategories: ((j['expenseCategories'] as List?) ?? const [])
            .map((e) => CategoryBreakdown.fromJson(e as Map<String, dynamic>))
            .toList(),
        incomeCategories: ((j['incomeCategories'] as List?) ?? const [])
            .map((e) => CategoryBreakdown.fromJson(e as Map<String, dynamic>))
            .toList(),
        transactions: ((j['transactions'] as List?) ?? const [])
            .map((e) => ReportTxnEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
    'fileName': fileName,
    'period': period.name.toUpperCase(),
    'periodRangeLabel': periodRangeLabel,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
    'cardName': cardName,
    'cardBalance': cardBalance,
    'goalsFunded': goalsFunded,
    'budgetsAllocated': budgetsAllocated,
    'periodIncome': periodIncome,
    'periodExpense': periodExpense,
    'periodNet': periodNet,
    'overallIncome': overallIncome,
    'overallExpense': overallExpense,
    'overallNet': overallNet,
    'periodTxnCount': periodTxnCount,
    'overallTxnCount': overallTxnCount,
    'expenseCategories': expenseCategories.map((e) => e.toJson()).toList(),
    'incomeCategories': incomeCategories.map((e) => e.toJson()).toList(),
    'transactions': transactions.map((e) => e.toJson()).toList(),
  };

  double get totalLiquidity => cardBalance + goalsFunded + budgetsAllocated;

  double get expenseRatio =>
      periodIncome > 0 ? (periodExpense / periodIncome) : 0.0;

  double get savingsRate =>
      periodIncome > 0 ? (periodNet / periodIncome) : 0.0;

  double get overallExpenseRatio =>
      overallIncome > 0 ? (overallExpense / overallIncome) : 0.0;

  double get overallSavingsRate =>
      overallIncome > 0 ? (overallNet / overallIncome) : 0.0;

  String toPlainText() {
    final buf = StringBuffer()
      ..writeln('KHMERREX - FINANCIAL STATEMENT (A4)')
      ..writeln('File: $fileName')
      ..writeln('Period: ${period.label} ($periodRangeLabel)')
      ..writeln('Generated: $generatedAt')
      ..writeln('----------------------------------------')
      ..writeln('ASSETS & ALLOCATIONS')
      ..writeln('Main Card ($cardName): \$${cardBalance.toStringAsFixed(2)}')
      ..writeln('Saving Goals Funded: \$${goalsFunded.toStringAsFixed(2)}')
      ..writeln('Budgets Set: \$${budgetsAllocated.toStringAsFixed(2)}')
      ..writeln('Total Liquidity: \$${totalLiquidity.toStringAsFixed(2)}')
      ..writeln('----------------------------------------')
      ..writeln('CASHFLOW (${period.label.toUpperCase()} / OVERALL)')
      ..writeln(
          'Income: \$${periodIncome.toStringAsFixed(2)} / \$${overallIncome.toStringAsFixed(2)}')
      ..writeln(
          'Expense: \$${periodExpense.toStringAsFixed(2)} / \$${overallExpense.toStringAsFixed(2)}')
      ..writeln(
          'Net Cashflow: \$${periodNet.toStringAsFixed(2)} / \$${overallNet.toStringAsFixed(2)}');
    return buf.toString();
  }
}