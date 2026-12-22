class SongItem {
  final int id;
  final String title;
  final String artist;
  final String? coverUrl;
  final String audioUrl;
  final bool active;
  final int displayOrder;

  const SongItem({
    required this.id,
    required this.title,
    required this.artist,
    this.coverUrl,
    required this.audioUrl,
    required this.active,
    required this.displayOrder,
  });

  factory SongItem.fromJson(Map<String, dynamic> j) => SongItem(
    id: (j['id'] as num).toInt(),
    title: (j['title'] ?? '').toString(),
    artist: (j['artist'] ?? '').toString(),
    coverUrl: j['coverUrl']?.toString(),
    audioUrl: (j['audioUrl'] ?? '').toString(),
    active: j['active'] != false,
    displayOrder: (j['displayOrder'] as num?)?.toInt() ?? 0,
  );
}

String resolveSongMediaUrl(String? rawUrl, String baseUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return '';
  final u = rawUrl.trim();
  if (u.startsWith('http://') || u.startsWith('https://')) return u;
  if (baseUrl.isEmpty) return u;
  if (u.startsWith('/')) return '$baseUrl$u';
  return '$baseUrl/$u';
}