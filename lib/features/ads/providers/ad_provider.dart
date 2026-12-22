import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../models/ad_model.dart';

typedef AdBundle = ({List<AdvertisementItem> items, String baseUrl});

final activeAdsProvider = FutureProvider<AdBundle>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  final res = await api.get('/api/ads');
  final list = res.data as List;
  final items = list
      .map((e) => AdvertisementItem.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
  return (items: items, baseUrl: res.requestOptions.baseUrl);
});

final adminAdsProvider = FutureProvider<AdBundle>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  final res = await api.get('/api/admin/ads');
  final list = res.data as List;
  final items = list
      .map((e) => AdvertisementItem.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
  return (items: items, baseUrl: res.requestOptions.baseUrl);
});

final adRepositoryProvider = Provider<AdRepository>((ref) => AdRepository(ref));

class AdRepository {
  final Ref _ref;
  AdRepository(this._ref);

  Future<String> uploadImage(String filePath, String fileName) async {
    final api = await _ref.read(apiClientProvider.future);
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final res = await api.post('/api/admin/ads/upload', data: formData);
    return (res.data as Map)['url'].toString();
  }

  Future<void> saveAd({
    int? id,
    required String title,
    required String description,
    required String posterUrl,
    String? socialThumbnailUrl,
    required String socialPlatform,
    String? socialDescription,
    required String videoUrl,
    required bool active,
    required int displayOrder,
  }) async {
    final api = await _ref.read(apiClientProvider.future);
    final payload = {
      'title': title,
      'description': description,
      'posterUrl': posterUrl,
      'socialThumbnailUrl': socialThumbnailUrl,
      'socialPlatform': socialPlatform,
      'socialDescription': socialDescription,
      'videoUrl': videoUrl,
      'active': active,
      'displayOrder': displayOrder,
    };

    if (id == null) {
      await api.post('/api/admin/ads', data: payload);
    } else {
      await api.put('/api/admin/ads/$id', data: payload);
    }

    _ref.invalidate(adminAdsProvider);
    _ref.invalidate(activeAdsProvider);
  }

  Future<void> deleteAd(int id) async {
    final api = await _ref.read(apiClientProvider.future);
    await api.delete('/api/admin/ads/$id');
    _ref.invalidate(adminAdsProvider);
    _ref.invalidate(activeAdsProvider);
  }
}