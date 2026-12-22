class TransactionItem {
  final int id;
  final int userId; // <-- ADDED
  final String reference;
  final String clientTxnId;
  final String type;
  final double amount;
  final String currency;
  final String? category;
  final String? description;
  final String? recipientName;
  final String? recipientPhone;
  final int? sourceCardId;
  final int? destinationCardId;
  final String status;
  final DateTime txnDate;

  TransactionItem({
    required this.id,
    required this.userId,
    required this.reference,
    required this.clientTxnId,
    required this.type,
    required this.amount,
    required this.currency,
    this.category,
    this.description,
    this.recipientName,
    this.recipientPhone,
    this.sourceCardId,
    this.destinationCardId,
    required this.status,
    required this.txnDate,
  });

  bool get isIncome => type == 'INCOME' || type == 'DEPOSIT';
  bool get isExpense => type == 'EXPENSE' || type == 'WITHDRAWAL' || type == 'PAYMENT';
  bool get isTransfer => type == 'TRANSFER';

  factory TransactionItem.fromJson(Map<String, dynamic> j) => TransactionItem(
    id: (j['id'] as num).toInt(),
    userId: (j['userId'] as num).toInt(), // <-- ADDED
    reference: j['reference'] as String,
    clientTxnId: j['clientTxnId'] as String,
    type: j['type'] as String,
    amount: (j['amount'] as num).toDouble(),
    currency: j['currency'] as String,
    category: j['category'] as String?,
    description: j['description'] as String?,
    recipientName: j['recipientName'] as String?,
    recipientPhone: j['recipientPhone'] as String?,
    sourceCardId: j['sourceCardId'] == null ? null : (j['sourceCardId'] as num).toInt(),
    destinationCardId: j['destinationCardId'] == null ? null : (j['destinationCardId'] as num).toInt(),
    status: j['status'] as String,
    txnDate: DateTime.parse(j['txnDate'] as String).toLocal(),
  );
}