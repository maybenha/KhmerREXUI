class AdvertisementItem {
  final int id;
  final String title;
  final String description;
  final String posterUrl;
  final String? socialThumbnailUrl;
  final String socialPlatform;
  final String? socialDescription;
  final String videoUrl;
  final bool active;
  final int displayOrder;

  const AdvertisementItem({
    required this.id,
    required this.title,
    required this.description,
    required this.posterUrl,
    this.socialThumbnailUrl,
    required this.socialPlatform,
    this.socialDescription,
    required this.videoUrl,
    required this.active,
    required this.displayOrder,
  });

  factory AdvertisementItem.fromJson(Map<String, dynamic> json) {
    return AdvertisementItem(
      id: (json['id'] as num).toInt(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      posterUrl: (json['posterUrl'] ?? '').toString(),
      socialThumbnailUrl: json['socialThumbnailUrl']?.toString(),
      socialPlatform: (json['socialPlatform'] ?? 'YOUTUBE').toString(),
      socialDescription: json['socialDescription']?.toString(),
      videoUrl: (json['videoUrl'] ?? '').toString(),
      active: json['active'] as bool? ?? true,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

String resolveAdMediaUrl(String? rawUrl, String baseUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return '';
  final trimmed = rawUrl.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  final cleanBase = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
  final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  return '$cleanBase$cleanPath';
}

/// Extracts YouTube video ID from standard, short, or share URLs.
String? extractYouTubeId(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null) return null;
  if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
    return uri.pathSegments.first;
  }
  if (uri.host.contains('youtube.com')) {
    if (uri.queryParameters.containsKey('v')) {
      return uri.queryParameters['v'];
    }
    if (uri.pathSegments.length >= 2 &&
        (uri.pathSegments[0] == 'shorts' || uri.pathSegments[0] == 'embed')) {
      return uri.pathSegments[1];
    }
  }
  return null;
}