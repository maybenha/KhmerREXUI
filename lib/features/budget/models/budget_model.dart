class Budget {
  final int id;
  final String category;
  final String? description;
  final double monthlyLimit;
  final double spentThisMonth;
  final double percentageUsed;
  final String currency;
  final String periodType; // DAY | WEEK | MONTH
  final DateTime periodStart;
  final DateTime periodEnd;
  final bool refunded;

  Budget({
    required this.id,
    required this.category,
    this.description,
    required this.monthlyLimit,
    required this.spentThisMonth,
    required this.percentageUsed,
    required this.currency,
    required this.periodType,
    required this.periodStart,
    required this.periodEnd,
    this.refunded = false,
  });

  // ---- display helpers (budget is planning-only, progress capped at 100%) ----
  double get remaining =>
      (monthlyLimit - spentThisMonth).clamp(0, double.infinity);
  double get overBy =>
      (spentThisMonth - monthlyLimit).clamp(0, double.infinity);
  bool get isOver => spentThisMonth > monthlyLimit + 0.001;
  bool get isComplete => spentThisMonth >= monthlyLimit - 0.001;

  double get effectivePercentage => monthlyLimit <= 0
      ? percentageUsed
      : (percentageUsed > 0
      ? percentageUsed
      : (spentThisMonth / monthlyLimit) * 100.0);

  double get displayPercent => (effectivePercentage.clamp(0, 100)) / 100;

  bool get isActiveToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(periodStart.year, periodStart.month, periodStart.day);
    final end = DateTime(periodEnd.year, periodEnd.month, periodEnd.day);
    return !today.isBefore(start) && !today.isAfter(end);
  }

  factory Budget.fromJson(Map<String, dynamic> j) {
    final now = DateTime.now();
    final fallbackStart = DateTime(now.year, now.month, 1);
    final fallbackEnd = DateTime(now.year, now.month + 1, 0);

    return Budget(
      id: (j['id'] as num).toInt(),
      category: (j['category'] as String?) ?? 'Other',
      description: j['description'] as String?,
      monthlyLimit: ((j['monthlyLimit'] ?? 0) as num).toDouble(),
      spentThisMonth: ((j['spentThisMonth'] ?? 0) as num).toDouble(),
      percentageUsed: ((j['percentageUsed'] ?? 0) as num).toDouble(),
      currency: (j['currency'] as String?) ?? 'USD',
      periodType: (j['periodType'] as String?) ?? 'MONTH',
      periodStart: j['periodStart'] != null
          ? DateTime.parse(j['periodStart'] as String)
          : fallbackStart,
      periodEnd: j['periodEnd'] != null
          ? DateTime.parse(j['periodEnd'] as String)
          : fallbackEnd,
      refunded: (j['refunded'] as bool?) ?? false,
    );
  }
}