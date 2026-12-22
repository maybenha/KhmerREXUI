import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/profile_model.dart';

class ProfileRepository {
  final ApiClient api;
  ProfileRepository(this.api);

  Future<UserProfileModel> getProfile() async {
    final res = await api.get('/api/profile');
    _ok(res);
    return UserProfileModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<UserProfileModel> updateProfile(Map<String, dynamic> data) async {
    final res = await api.put('/api/profile', data: data);
    _ok(res);
    return UserProfileModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<UserProfileModel> uploadAvatar(File file) async {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path, filename: fileName),
    });
    final res = await api.post('/api/profile/avatar', data: formData);
    _ok(res);
    return UserProfileModel.fromJson(res.data as Map<String, dynamic>);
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

class AdminLocalProfile {
  final String? email;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? localAvatarPath;

  const AdminLocalProfile({
    this.email,
    this.phoneNumber,
    this.avatarUrl,
    this.localAvatarPath,
  });

  AdminLocalProfile copyWith({
    String? email,
    String? phoneNumber,
    String? avatarUrl,
    String? localAvatarPath,
    bool clearAvatar = false,
  }) {
    return AdminLocalProfile(
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      localAvatarPath:
      clearAvatar ? null : (localAvatarPath ?? this.localAvatarPath),
    );
  }
}

final adminProfileLocalProvider = StateProvider<AdminLocalProfile?>((ref) {
  ref.watch(authControllerProvider);
  return null;
});

final profileRepositoryProvider = FutureProvider<ProfileRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return ProfileRepository(api);
});

final profileProvider = FutureProvider<UserProfileModel>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) {
    throw Exception('Not authenticated');
  }
  final repo = await ref.watch(profileRepositoryProvider.future);
  return repo.getProfile();
});