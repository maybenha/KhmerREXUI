class WalletQrInfo {
  final String qrToken;
  final int cardId;
  final String cardName;
  final String maskedCardNumber;
  final String ownerDisplayName;
  final String currency;
  final String cardType;

  WalletQrInfo({
    required this.qrToken,
    required this.cardId,
    required this.cardName,
    required this.maskedCardNumber,
    required this.ownerDisplayName,
    required this.currency,
    required this.cardType,
  });

  factory WalletQrInfo.fromJson(Map<String, dynamic> j) => WalletQrInfo(
    qrToken: j['qrToken'] as String,
    cardId: (j['cardId'] as num).toInt(),
    cardName: j['cardName'] as String,
    maskedCardNumber: j['maskedCardNumber'] as String,
    ownerDisplayName: j['ownerDisplayName'] as String,
    currency: j['currency'] as String,
    cardType: j['cardType'] as String,
  );
}

class WalletQrPayload {
  final String qrToken;
  final String deepLink;

  WalletQrPayload({required this.qrToken, required this.deepLink});

  factory WalletQrPayload.fromJson(Map<String, dynamic> j) => WalletQrPayload(
    qrToken: j['qrToken'] as String,
    deepLink: j['deepLink'] as String,
  );
}