class SavingGoal {
  final int id;
  final String name;
  final String? description;
  final double targetAmount;
  final double currentAmount;
  final String currency;
  final int? linkedCardId;
  final DateTime? targetDate;
  final String status;
  final double percentage;
  final bool returnedToWallet;
  final DateTime? returnedAt;
  final DateTime? createdAt;

  SavingGoal({
    required this.id,
    required this.name,
    this.description,
    required this.targetAmount,
    required this.currentAmount,
    required this.currency,
    this.linkedCardId,
    this.targetDate,
    required this.status,
    required this.percentage,
    this.returnedToWallet = false,
    this.returnedAt,
    this.createdAt,
  });

  bool get isPending => status == 'ACTIVE';
  bool get isCompleted => status == 'COMPLETED';
  bool get isCancelled => status == 'CANCELLED';

  /// Included in "Saved in Goals" while funds remain frozen in this goal
  bool get isCountedInSaved =>
      isPending || (isCompleted && !returnedToWallet);

  /// Completed goals whose frozen money can be returned back to the main wallet
  bool get canReturnToWallet =>
      isCompleted && !returnedToWallet && currentAmount > 0;

  factory SavingGoal.fromJson(Map<String, dynamic> j) => SavingGoal(
    id: (j['id'] as num).toInt(),
    name: j['name'] as String,
    description: j['description'] as String?,
    targetAmount: (j['targetAmount'] as num).toDouble(),
    currentAmount: (j['currentAmount'] as num).toDouble(),
    currency: (j['currency'] ?? 'USD') as String,
    linkedCardId: (j['linkedCardId'] as num?)?.toInt(),
    targetDate: j['targetDate'] != null
        ? DateTime.tryParse(j['targetDate'].toString())
        : null,
    status: (j['status'] ?? 'ACTIVE') as String,
    percentage: (j['percentage'] as num?)?.toDouble() ?? 0.0,
    returnedToWallet: (j['returnedToWallet'] as bool?) ?? false,
    returnedAt: j['returnedAt'] != null
        ? DateTime.tryParse(j['returnedAt'].toString())
        : null,
    createdAt: j['createdAt'] != null
        ? DateTime.tryParse(j['createdAt'].toString())
        : null,
  );
}