import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../models/qr_models.dart';

class QrRepository {
  final ApiClient api;
  QrRepository(this.api);

  Future<WalletQrPayload> payloadFor(int cardId) async {
    final res = await api.get('/api/qr/wallets/$cardId');
    _ok(res);
    return WalletQrPayload.fromJson(res.data as Map<String, dynamic>);
  }

  Future<WalletQrInfo> resolve(String qrToken) async {
    final res = await api.post('/api/qr/resolve', data: {'qrToken': qrToken});
    _ok(res);
    return WalletQrInfo.fromJson(res.data as Map<String, dynamic>);
  }

  Future<WalletQrInfo> resolveByCardId(int cardId) async {
    final res = await api.get('/api/qr/cards/$cardId');
    _ok(res);
    return WalletQrInfo.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>?> pay({
    required String clientTxnId,
    required String recipientQrToken,
    required int sourceCardId,
    required double amount,
    required String currency,
    String? description,
    String? category,
  }) async {
    final res = await api.post('/api/qr/payments', data: {
      'clientTxnId': clientTxnId,
      'recipientQrToken': recipientQrToken,
      'sourceCardId': sourceCardId,
      'amount': amount,
      'currency': currency,
      'description': description,
      'category': category,
    });
    _ok(res);
    if (res.data is Map<String, dynamic>) {
      return res.data as Map<String, dynamic>;
    }
    if (res.data is Map) {
      return Map<String, dynamic>.from(res.data as Map);
    }
    return null;
  }

  void _ok(dynamic res) {
    final code = res.statusCode as int;
    if (code < 200 || code >= 300) {
      throw Exception((res.data is Map && res.data['error'] != null)
          ? res.data['error']
          : 'Request failed ($code)');
    }
  }
}

final qrRepositoryProvider = FutureProvider<QrRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return QrRepository(api);
});