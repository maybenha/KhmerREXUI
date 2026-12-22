class AppNotification {
  final int id;
  final String type;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: (j['id'] as num).toInt(),
    type: (j['type'] as String?) ?? 'SYSTEM',
    title: (j['title'] as String?) ?? '',
    body: (j['body'] as String?) ?? '',
    read: (j['read'] as bool?) ?? false,
    createdAt: DateTime.parse(j['createdAt'] as String).toLocal(),
  );
}