class Wallet {
  final int id;
  final int userId;
  final String name;
  final String cardNumber;
  final String? description;
  final String cardType;
  final double balance;
  final String currency;
  final String gradientTheme;
  final String status;
  final String qrToken;
  final double? provisionalBalance;

  Wallet({
    required this.id,
    required this.userId,
    required this.name,
    required this.cardNumber,
    this.description,
    required this.cardType,
    required this.balance,
    required this.currency,
    required this.gradientTheme,
    required this.status,
    required this.qrToken,
    this.provisionalBalance,
  });

  double get displayBalance => provisionalBalance ?? balance;
  bool get hasPendingDelta =>
      provisionalBalance != null && (provisionalBalance! - balance).abs() > 0.0001;

  factory Wallet.fromJson(Map<String, dynamic> j) => Wallet(
    id: (j['id'] as num).toInt(),
    userId: (j['userId'] as num).toInt(),
    name: j['name'] as String,
    cardNumber: j['cardNumber'] as String,
    description: j['description'] as String?,
    cardType: j['cardType'] as String,
    balance: (j['balance'] as num).toDouble(),
    currency: j['currency'] as String,
    gradientTheme: j['gradientTheme'] as String,
    status: j['status'] as String,
    qrToken: (j['qrToken'] ?? '') as String,
  );

  String get maskedNumber {
    if (cardNumber.length <= 4) return cardNumber;
    return '•••• ${cardNumber.substring(cardNumber.length - 4)}';
  }
}