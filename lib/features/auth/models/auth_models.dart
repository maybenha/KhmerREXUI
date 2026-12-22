class AuthUser {
  final int userId;
  final String username;
  final String fullName;
  final String role;
  final String status;

  AuthUser({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.role,
    required this.status,
  });

  // Make it bulletproof against any backend format
  bool get isAdmin => role.toUpperCase().contains('ADMIN');

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
    userId: (j['userId'] ?? j['adminId'] ?? 0).toInt(),
    username: j['username'] as String,
    fullName: (j['fullName'] ?? '') as String,
    role: (j['role'] ?? 'USER') as String,
    status: (j['status'] ?? 'ACTIVE') as String,
  );
}