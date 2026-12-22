import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/song_model.dart';

class SongBundle {
  final List<SongItem> items;
  final String baseUrl;
  const SongBundle({required this.items, required this.baseUrl});
}

class SongRepository {
  final ApiClient api;
  SongRepository(this.api);

  String _extractError(dynamic data, int? statusCode) {
    if (data is Map) {
      final msg = data['error'] ?? data['message'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString().trim();
      }
    }
    return statusCode != null ? 'Request failed ($statusCode)' : 'Network error';
  }

  Future<SongBundle> listActive() async {
    final res = await api.get('/api/songs');
    if (res.statusCode != 200) throw Exception('Failed: ${res.statusCode}');
    final baseUrl = res.realUri.origin;
    final items = (res.data as List)
        .map((e) => SongItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return SongBundle(items: items, baseUrl: baseUrl);
  }

  Future<SongBundle> listAdmin() async {
    final res = await api.get('/api/admin/songs');
    if (res.statusCode != 200) throw Exception('Failed: ${res.statusCode}');
    final baseUrl = res.realUri.origin;
    final items = (res.data as List)
        .map((e) => SongItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return SongBundle(items: items, baseUrl: baseUrl);
  }

  Future<String> uploadImage({
    String? filePath,
    List<int>? bytes,
    required String fileName,
  }) async {
    try {
      final multipart = bytes != null
          ? MultipartFile.fromBytes(bytes, filename: fileName)
          : await MultipartFile.fromFile(filePath!, filename: fileName);
      final form = FormData.fromMap({'file': multipart});
      final res = await api.post('/api/admin/songs/upload-image', data: form);
      if (res.statusCode == null || res.statusCode! < 200 || res.statusCode! >= 300) {
        throw Exception(_extractError(res.data, res.statusCode));
      }
      return (res.data as Map)['url'].toString();
    } on DioException catch (e) {
      throw Exception(_extractError(e.response?.data, e.response?.statusCode));
    }
  }

  Future<String> uploadAudio({
    String? filePath,
    List<int>? bytes,
    required String fileName,
  }) async {
    try {
      final multipart = bytes != null
          ? MultipartFile.fromBytes(bytes, filename: fileName)
          : await MultipartFile.fromFile(filePath!, filename: fileName);
      final form = FormData.fromMap({'file': multipart});
      final res = await api.post('/api/admin/songs/upload-audio', data: form);
      if (res.statusCode == null || res.statusCode! < 200 || res.statusCode! >= 300) {
        throw Exception(_extractError(res.data, res.statusCode));
      }
      return (res.data as Map)['url'].toString();
    } on DioException catch (e) {
      throw Exception(_extractError(e.response?.data, e.response?.statusCode));
    }
  }

  Future<void> saveSong({
    int? id,
    required String title,
    required String artist,
    String? coverUrl,
    required String audioUrl,
    required bool active,
    int displayOrder = 0,
  }) async {
    try {
      final payload = {
        'title': title,
        'artist': artist,
        'coverUrl': coverUrl,
        'audioUrl': audioUrl,
        'active': active,
        'displayOrder': displayOrder,
      };
      final res = id == null
          ? await api.post('/api/admin/songs', data: payload)
          : await api.put('/api/admin/songs/$id', data: payload);
      if (res.statusCode == null || res.statusCode! < 200 || res.statusCode! >= 300) {
        throw Exception(_extractError(res.data, res.statusCode));
      }
    } on DioException catch (e) {
      throw Exception(_extractError(e.response?.data, e.response?.statusCode));
    }
  }

  Future<void> deleteSong(int id) async {
    try {
      final res = await api.delete('/api/admin/songs/$id');
      if (res.statusCode == null || res.statusCode! < 200 || res.statusCode! >= 300) {
        throw Exception(_extractError(res.data, res.statusCode));
      }
    } on DioException catch (e) {
      throw Exception(_extractError(e.response?.data, e.response?.statusCode));
    }
  }
}

final songRepositoryProvider = FutureProvider<SongRepository>((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  return SongRepository(api);
});

/// Automatically polls every 8 seconds so users receive new/edited songs in real time
final activeSongsProvider = FutureProvider<SongBundle>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) {
    return const SongBundle(items: [], baseUrl: '');
  }

  final timer = Timer(const Duration(seconds: 8), () {
    ref.invalidateSelf();
  });
  ref.onDispose(timer.cancel);

  final repo = await ref.watch(songRepositoryProvider.future);
  return repo.listActive();
});

final adminSongsProvider = FutureProvider<SongBundle>((ref) async {
  final repo = await ref.watch(songRepositoryProvider.future);
  return repo.listAdmin();
});

class SongPlayerState {
  final List<SongItem> playlist;
  final String baseUrl;
  final int currentIndex;
  final bool isPlaying;
  final bool isStopped;
  final bool loopSingle;
  final double volume;

  const SongPlayerState({
    this.playlist = const [],
    this.baseUrl = '',
    this.currentIndex = 0,
    this.isPlaying = false,
    this.isStopped = false,
    this.loopSingle = false,
    this.volume = 0.65,
  });

  SongItem? get currentSong =>
      (playlist.isNotEmpty && currentIndex >= 0 && currentIndex < playlist.length)
          ? playlist[currentIndex]
          : null;

  SongPlayerState copyWith({
    List<SongItem>? playlist,
    String? baseUrl,
    int? currentIndex,
    bool? isPlaying,
    bool? isStopped,
    bool? loopSingle,
    double? volume,
  }) {
    return SongPlayerState(
      playlist: playlist ?? this.playlist,
      baseUrl: baseUrl ?? this.baseUrl,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      isStopped: isStopped ?? this.isStopped,
      loopSingle: loopSingle ?? this.loopSingle,
      volume: volume ?? this.volume,
    );
  }
}

class SongPlayerController extends StateNotifier<SongPlayerState> {
  final AudioPlayer _player = AudioPlayer();
  bool _hasStartedOnce = false;

  SongPlayerController() : super(const SongPlayerState()) {
    _player.setReleaseMode(ReleaseMode.stop);
    _player.setVolume(state.volume);
    _player.onPlayerComplete.listen((_) => _handleSongComplete());
  }

  Future<void> setPlaylist(List<SongItem> items, String baseUrl) async {
    if (items.isEmpty) {
      await stop();
      _hasStartedOnce = false;
      state = state.copyWith(playlist: const [], baseUrl: baseUrl, currentIndex: 0);
      return;
    }

    final prevSong = state.currentSong;
    int nextIndex = 0;
    bool currentRemoved = false;

    if (prevSong != null) {
      final found = items.indexWhere((s) => s.id == prevSong.id);
      if (found >= 0) {
        nextIndex = found;
      } else {
        currentRemoved = true;
      }
    }

    state = state.copyWith(
      playlist: items,
      baseUrl: baseUrl,
      currentIndex: nextIndex,
    );

    if (!_hasStartedOnce) {
      _hasStartedOnce = true;
      await _playIndex(nextIndex);
    } else if (state.isPlaying &&
        (currentRemoved || items[nextIndex].audioUrl != prevSong?.audioUrl)) {
      await _playIndex(nextIndex);
    }
  }

  Future<void> _playIndex(int index) async {
    if (state.playlist.isEmpty) return;
    final safeIdx = index % state.playlist.length;
    final song = state.playlist[safeIdx];
    final url = resolveSongMediaUrl(song.audioUrl, state.baseUrl);
    if (url.isEmpty) return;

    state = state.copyWith(
      currentIndex: safeIdx,
      isPlaying: true,
      isStopped: false,
    );
    try {
      await _player.stop();
      await _player.setVolume(state.volume);
      await _player.play(UrlSource(url));
    } catch (_) {
      state = state.copyWith(isPlaying: false);
    }
  }

  Future<void> _handleSongComplete() async {
    if (state.playlist.isEmpty || state.isStopped) return;
    if (state.loopSingle) {
      await _playIndex(state.currentIndex);
    } else {
      await next();
    }
  }

  Future<void> togglePlayPause() async {
    if (state.playlist.isEmpty) return;
    if (state.isPlaying) {
      await _player.pause();
      state = state.copyWith(isPlaying: false);
    } else if (state.isStopped) {
      await _playIndex(state.currentIndex);
    } else {
      await _player.resume();
      state = state.copyWith(isPlaying: true);
    }
  }

  Future<void> stop() async {
    await _player.stop();
    state = state.copyWith(isPlaying: false, isStopped: true);
  }

  Future<void> next() async {
    if (state.playlist.isEmpty) return;
    final nextIdx = (state.currentIndex + 1) % state.playlist.length;
    await _playIndex(nextIdx);
  }

  Future<void> previous() async {
    if (state.playlist.isEmpty) return;
    final prevIdx =
        (state.currentIndex - 1 + state.playlist.length) % state.playlist.length;
    await _playIndex(prevIdx);
  }

  void toggleLoopSingle() {
    state = state.copyWith(loopSingle: !state.loopSingle);
  }

  Future<void> setVolume(double v) async {
    final clamped = v.clamp(0.0, 1.0);
    state = state.copyWith(volume: clamped);
    await _player.setVolume(clamped);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}

final songPlayerProvider =
StateNotifierProvider<SongPlayerController, SongPlayerState>((ref) {
  final ctrl = SongPlayerController();
  ref.listen<AsyncValue<SongBundle>>(activeSongsProvider, (_, next) {
    final bundle = next.valueOrNull;
    if (bundle != null) {
      ctrl.setPlaylist(bundle.items, bundle.baseUrl);
    }
  });
  ref.listen<AuthState>(authControllerProvider, (_, next) {
    if (next is! AuthAuthenticated) {
      ctrl.stop();
    }
  });
  return ctrl;
});