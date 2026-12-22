class UserProfileModel {
  final String fullName;
  final String username;
  final String? email;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? gender;
  final String? placeOfBirth;
  final DateTime? dateOfBirth;
  final String? occupation;
  final String? identityCardNumber;
  final String? nationality;
  final String? address;
  final String? telegramUsername;
  final String? facebookUsername;
  final String? instagramUsername;

  UserProfileModel({
    required this.fullName,
    required this.username,
    this.email,
    this.phoneNumber,
    this.avatarUrl,
    this.gender,
    this.placeOfBirth,
    this.dateOfBirth,
    this.occupation,
    this.identityCardNumber,
    this.nationality,
    this.address,
    this.telegramUsername,
    this.facebookUsername,
    this.instagramUsername,
  });

  /// Resolves relative paths or localhost URLs for Android Emulator (`10.0.2.2`).
  String? get resolvedAvatarUrl {
    if (avatarUrl == null || avatarUrl!.trim().isEmpty) return null;
    var url = avatarUrl!.trim();
    if (url.startsWith('/')) {
      url = 'http://10.0.2.2:8080$url';
    } else if (url.contains('localhost')) {
      url = url.replaceAll('localhost', '10.0.2.2');
    } else if (url.contains('127.0.0.1')) {
      url = url.replaceAll('127.0.0.1', '10.0.2.2');
    }
    return url;
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> j) => UserProfileModel(
    fullName: (j['fullName'] ?? '') as String,
    username: (j['username'] ?? '') as String,
    email: j['email'] as String?,
    phoneNumber: j['phoneNumber'] as String?,
    avatarUrl: j['avatarUrl'] as String?,
    gender: j['gender'] as String?,
    placeOfBirth: j['placeOfBirth'] as String?,
    dateOfBirth: j['dateOfBirth'] != null
        ? DateTime.tryParse(j['dateOfBirth'].toString())
        : null,
    occupation: j['occupation'] as String?,
    identityCardNumber: j['identityCardNumber'] as String?,
    nationality: j['nationality'] as String?,
    address: j['address'] as String?,
    telegramUsername: j['telegramUsername'] as String?,
    facebookUsername: j['facebookUsername'] as String?,
    instagramUsername: j['instagramUsername'] as String?,
  );
}