import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../ads/models/ad_model.dart';
import '../../ads/providers/ad_provider.dart';
import '../../songs/data/song_repository.dart';
import '../../songs/models/song_model.dart';

Future<bool> _showConfirmPopup({
  required BuildContext context,
  required IconData icon,
  required String title,
  required String message,
  required String confirmLabel,
  Color confirmColor = const Color(0xFF7AC35D),
  bool isDestructive = false,
}) async {
  final res = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withOpacity(0.65),
    builder: (dialogCtx) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 310,
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF41592B), Color(0xFF284324)],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: Colors.white.withOpacity(0.85),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.45),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: (isDestructive
                        ? Colors.redAccent
                        : const Color(0xFF7AC35D))
                        .withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDestructive
                          ? Colors.redAccent.shade100
                          : const Color(0xFF8CE06C),
                      width: 1.8,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: isDestructive
                        ? Colors.red.shade200
                        : const Color(0xFF8CE06C),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontSize: 13.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(false),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.45),
                              width: 1.3,
                            ),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: confirmColor,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                              color: Colors.white,
                              width: 1.3,
                            ),
                          ),
                        ),
                        child: Text(
                          confirmLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return res ?? false;
}

Future<bool> _runWithProgressPopup({
  required BuildContext context,
  required bool Function() isMounted,
  required String loadingTitle,
  required String loadingSubtitle,
  required String successMessage,
  required Future<void> Function() task,
}) async {
  int phase = 0; // 0 = loading, 1 = verified success
  StateSetter? modalSetState;
  BuildContext? capturedDialogCtx;
  bool dialogOpen = true;

  showDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withOpacity(0.65),
    builder: (dialogCtx) {
      capturedDialogCtx = dialogCtx;
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          modalSetState = setModalState;
          return Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 300,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF41592B), Color(0xFF284324)],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.85),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.45),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  child: phase == 0
                      ? Column(
                    key: const ValueKey('loading'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 54,
                        height: 54,
                        child: CircularProgressIndicator(
                          strokeWidth: 4,
                          color: const Color(0xFF7AC35D),
                          backgroundColor: Colors.white.withOpacity(0.18),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        loadingTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        loadingSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.75),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          minHeight: 6,
                          backgroundColor: Colors.white.withOpacity(0.15),
                          color: const Color(0xFF7AC35D),
                        ),
                      ),
                    ],
                  )
                      : Column(
                    key: const ValueKey('verified'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF8CE06C),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF8CE06C),
                          size: 52,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Success',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        successMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 14,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            if (dialogOpen && dialogCtx.mounted) {
                              dialogOpen = false;
                              Navigator.of(dialogCtx).pop();
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF7AC35D),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                color: Colors.white,
                                width: 1.2,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Done',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );

  void closeIfOpen() {
    if (dialogOpen &&
        capturedDialogCtx != null &&
        capturedDialogCtx!.mounted) {
      dialogOpen = false;
      Navigator.of(capturedDialogCtx!).pop();
    }
  }

  try {
    await task();
    if (isMounted() && modalSetState != null && dialogOpen) {
      modalSetState!(() => phase = 1);
      await Future.delayed(const Duration(milliseconds: 1400));
    }
    if (isMounted()) {
      closeIfOpen();
    }
    return true;
  } catch (e) {
    final msg = e.toString().replaceFirst('Exception: ', '');
    if (isMounted()) {
      closeIfOpen();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Error: $msg'),
        ),
      );
    }
    return false;
  }
}

class AdminAdsScreen extends ConsumerStatefulWidget {
  const AdminAdsScreen({super.key});

  @override
  ConsumerState<AdminAdsScreen> createState() => _AdminAdsScreenState();
}

class _AdminAdsScreenState extends ConsumerState<AdminAdsScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF284324);

  int _selectedCategory = 0; // 0 = Ads, 1 = Songs

  Future<void> _confirmAndEditAd(AdvertisementItem ad) async {
    final confirmed = await _showConfirmPopup(
      context: context,
      icon: Icons.edit_outlined,
      title: 'Edit Advertisement',
      message: 'Do you want to edit "${ad.title}"?',
      confirmLabel: 'Edit',
      confirmColor: _buttonGreen,
    );
    if (!confirmed || !mounted) return;
    _openAdEditor(context, existing: ad);
  }

  Future<void> _confirmAndDeleteAd(AdvertisementItem ad) async {
    final confirmed = await _showConfirmPopup(
      context: context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete Advertisement',
      message:
      'Are you sure you want to delete "${ad.title}"? This action cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: Colors.red.shade700,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    await _runWithProgressPopup(
      context: context,
      isMounted: () => mounted,
      loadingTitle: 'Deleting Advertisement',
      loadingSubtitle: 'Removing "${ad.title}"...',
      successMessage: 'Advertisement deleted successfully!',
      task: () async {
        await ref.read(adRepositoryProvider).deleteAd(ad.id);
      },
    );
  }

  Future<void> _confirmAndEditSong(SongItem song) async {
    final confirmed = await _showConfirmPopup(
      context: context,
      icon: Icons.edit_outlined,
      title: 'Edit Song',
      message: 'Do you want to edit "${song.title}"?',
      confirmLabel: 'Edit',
      confirmColor: _buttonGreen,
    );
    if (!confirmed || !mounted) return;
    _openSongEditor(context, existing: song);
  }

  Future<void> _confirmAndDeleteSong(SongItem song) async {
    final confirmed = await _showConfirmPopup(
      context: context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete Song',
      message:
      'Are you sure you want to delete "${song.title}"? This action cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: Colors.red.shade700,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    await _runWithProgressPopup(
      context: context,
      isMounted: () => mounted,
      loadingTitle: 'Deleting Song',
      loadingSubtitle: 'Removing "${song.title}"...',
      successMessage: 'Song deleted successfully!',
      task: () async {
        final repo = await ref.read(songRepositoryProvider.future);
        await repo.deleteSong(song.id);
        ref.invalidate(adminSongsProvider);
        ref.invalidate(activeSongsProvider);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomSpace =
    math.max(104.0, MediaQuery.of(context).padding.bottom + 24.0);
    final isAds = _selectedCategory == 0;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/farm_background.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: _darkGreen),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _darkGreen.withOpacity(0.90),
                _darkGreen.withOpacity(0.75),
                _lightGreen.withOpacity(0.40),
              ],
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAds ? 'Advertisements' : 'Background Songs',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            isAds
                                ? 'Money-saving tips & video offers'
                                : 'Manage MP3 background music for users',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: () => isAds
                          ? _openAdEditor(context)
                          : _openSongEditor(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(isAds ? 'Add Ad' : 'Add Song'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _buttonGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: Colors.white, width: 1.2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2-CATEGORY SWITCHER: ADS & SONGS
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.28),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.55),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      _categoryTab(
                        index: 0,
                        icon: Icons.campaign_outlined,
                        label: 'Ads',
                      ),
                      const SizedBox(width: 6),
                      _categoryTab(
                        index: 1,
                        icon: Icons.music_note_rounded,
                        label: 'Songs',
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: Container(
                  margin: EdgeInsets.fromLTRB(16, 2, 16, bottomSpace),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _gradientStart.withOpacity(0.92),
                        _gradientEnd.withOpacity(0.92),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.85),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(25),
                    child: isAds ? _buildAdsBody() : _buildSongsBody(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryTab({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = _selectedCategory == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedCategory = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? _buttonGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(color: Colors.white, width: 1.1)
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 17),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdsBody() {
    final async = ref.watch(adminAdsProvider);
    return async.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Failed to load ads: $e',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
      data: (bundle) {
        final ads = bundle.items;
        final baseUrl = bundle.baseUrl;

        if (ads.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No advertisements yet. Tap "Add Ad" to create one.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.85)),
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: _darkGreen,
          onRefresh: () async {
            ref.invalidate(adminAdsProvider);
            await ref.read(adminAdsProvider.future);
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: ads.length,
            itemBuilder: (context, index) {
              final ad = ads[index];
              final poster = resolveAdMediaUrl(ad.posterUrl, baseUrl);
              return Container(
                margin:
                EdgeInsets.only(bottom: index == ads.length - 1 ? 0 : 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF4F6B36).withOpacity(0.85),
                      const Color(0xFF1E371B).withOpacity(0.92),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.45),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: poster.isNotEmpty
                                ? Image.network(
                              poster,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _thumbFallback(),
                            )
                                : _thumbFallback(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ad.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ad.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white.withOpacity(0.78),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _badge(
                                    ad.active ? 'ACTIVE' : 'HIDDEN',
                                    ad.active
                                        ? const Color(0xFF7AC35D)
                                        : Colors.grey.shade400,
                                  ),
                                  _badge(ad.socialPlatform, Colors.white),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _gradientTextButton(
                          label: 'Edit',
                          colors: const [Color(0xFF7AC35D), Color(0xFF478332)],
                          onTap: () => _confirmAndEditAd(ad),
                        ),
                        const SizedBox(width: 10),
                        _gradientTextButton(
                          label: 'Delete',
                          colors: const [Color(0xFFE05A5A), Color(0xFFA42525)],
                          onTap: () => _confirmAndDeleteAd(ad),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSongsBody() {
    final async = ref.watch(adminSongsProvider);
    return async.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Failed to load songs: $e',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
      data: (bundle) {
        final songs = bundle.items;
        final baseUrl = bundle.baseUrl;

        if (songs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No background songs yet. Tap "Add Song" to upload an MP3.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.85)),
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: _darkGreen,
          onRefresh: () async {
            ref.invalidate(adminSongsProvider);
            await ref.read(adminSongsProvider.future);
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              final cover = resolveSongMediaUrl(song.coverUrl, baseUrl);
              return Container(
                margin:
                EdgeInsets.only(bottom: index == songs.length - 1 ? 0 : 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF4F6B36).withOpacity(0.85),
                      const Color(0xFF1E371B).withOpacity(0.92),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.45),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 68,
                            height: 68,
                            child: cover.isNotEmpty
                                ? Image.network(
                              cover,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _musicThumbFallback(),
                            )
                                : _musicThumbFallback(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                song.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _badge(
                                    song.active ? 'ACTIVE' : 'HIDDEN',
                                    song.active
                                        ? const Color(0xFF7AC35D)
                                        : Colors.grey.shade400,
                                  ),
                                  _badge('MP3', Colors.white),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _gradientTextButton(
                          label: 'Edit',
                          colors: const [Color(0xFF7AC35D), Color(0xFF478332)],
                          onTap: () => _confirmAndEditSong(song),
                        ),
                        const SizedBox(width: 10),
                        _gradientTextButton(
                          label: 'Delete',
                          colors: const [Color(0xFFE05A5A), Color(0xFFA42525)],
                          onTap: () => _confirmAndDeleteSong(song),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _gradientTextButton({
    required String label,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _thumbFallback() => Container(
    color: Colors.white.withOpacity(0.12),
    child: const Icon(Icons.image_outlined, color: Colors.white70),
  );

  Widget _musicThumbFallback() => Container(
    color: Colors.white.withOpacity(0.12),
    child: const Icon(Icons.music_note_rounded,
        color: Colors.white70, size: 30),
  );

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.20),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withOpacity(0.55), width: 0.9),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  void _openAdEditor(BuildContext context, {AdvertisementItem? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AdEditorSheet(existing: existing),
    );
  }

  void _openSongEditor(BuildContext context, {SongItem? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SongEditorSheet(existing: existing),
    );
  }
}

class _SongEditorSheet extends ConsumerStatefulWidget {
  final SongItem? existing;
  const _SongEditorSheet({this.existing});

  @override
  ConsumerState<_SongEditorSheet> createState() => _SongEditorSheetState();
}

class _SongEditorSheetState extends ConsumerState<_SongEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _artistCtrl;
  late final TextEditingController _coverCtrl;
  late final TextEditingController _audioCtrl;
  late bool _active;
  bool _saving = false;
  bool _uploadingCover = false;
  bool _uploadingAudio = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _artistCtrl = TextEditingController(text: e?.artist ?? '');
    _coverCtrl = TextEditingController(text: e?.coverUrl ?? '');
    _audioCtrl = TextEditingController(text: e?.audioUrl ?? '');
    _active = e?.active ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _coverCtrl.dispose();
    _audioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadCover() async {
    final picker = ImagePicker();
    final picked =
    await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;

    setState(() => _uploadingCover = true);
    try {
      final bytes = await picked.readAsBytes();
      final repo = await ref.read(songRepositoryProvider.future);
      final url = await repo.uploadImage(
        bytes: bytes,
        fileName: picked.name,
      );
      if (mounted) setState(() => _coverCtrl.text = url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Cover upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingCover = false);
    }
  }

  Future<void> _pickAndUploadMp3() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'm4a', 'wav'],
      withData: kIsWeb,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final path = kIsWeb ? null : file.path;
    final bytes = file.bytes;
    if (bytes == null && path == null) return;

    setState(() => _uploadingAudio = true);
    try {
      final repo = await ref.read(songRepositoryProvider.future);
      final url = await repo.uploadAudio(
        filePath: path,
        bytes: bytes,
        fileName: file.name,
      );
      if (mounted) setState(() => _audioCtrl.text = url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('MP3 upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingAudio = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final isEdit = widget.existing != null;
    if (isEdit) {
      final confirmed = await _showConfirmPopup(
        context: context,
        icon: Icons.save_outlined,
        title: 'Confirm Song Update',
        message: 'Save your changes to "${_titleCtrl.text.trim()}"?',
        confirmLabel: 'Confirm',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _saving = true);
    final ok = await _runWithProgressPopup(
      context: context,
      isMounted: () => mounted,
      loadingTitle: isEdit ? 'Updating Song' : 'Publishing Song',
      loadingSubtitle: isEdit
          ? 'Saving your song changes...'
          : 'Publishing song to playlist...',
      successMessage: isEdit
          ? 'Song updated successfully!'
          : 'Song published successfully!',
      task: () async {
        final repo = await ref.read(songRepositoryProvider.future);
        await repo.saveSong(
          id: widget.existing?.id,
          title: _titleCtrl.text.trim(),
          artist: _artistCtrl.text.trim(),
          coverUrl:
          _coverCtrl.text.trim().isEmpty ? null : _coverCtrl.text.trim(),
          audioUrl: _audioCtrl.text.trim(),
          active: _active,
          displayOrder: widget.existing?.displayOrder ?? 0,
        );
        ref.invalidate(adminSongsProvider);
        ref.invalidate(activeSongsProvider);
      },
    );

    if (mounted) {
      setState(() => _saving = false);
      if (ok) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: EdgeInsets.fromLTRB(16, 14, 16, bottomInset + 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF41592B), Color(0xFF1B3A1B)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: Colors.white.withOpacity(0.85),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.35),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.existing == null ? 'New Song' : 'Edit Song',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white70),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // SECTION 1: SONG DETAILS & COVER IMAGE
                    _sectionBox(
                      icon: Icons.music_note_rounded,
                      title: '1. Song Details & Cover Image',
                      child: Column(
                        children: [
                          _field(_titleCtrl, 'Song Title', required: true),
                          const SizedBox(height: 12),
                          _field(_artistCtrl, 'Artist Name', required: true),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _field(
                                  _coverCtrl,
                                  'Song Image URL (or upload)',
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 52,
                                child: FilledButton.icon(
                                  onPressed: _uploadingCover
                                      ? null
                                      : _pickAndUploadCover,
                                  icon: _uploadingCover
                                      ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Icon(Icons.image_rounded,
                                      size: 18),
                                  label: const Text('Upload'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF7AC35D),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      side:
                                      const BorderSide(color: Colors.white),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // SECTION 2: MP3 AUDIO FILE
                    _sectionBox(
                      icon: Icons.audiotrack_rounded,
                      title: '2. MP3 Audio File (High Quality)',
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _field(
                              _audioCtrl,
                              'MP3 URL (or upload .mp3)',
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Required';
                                }
                                final lower = v.trim().toLowerCase();
                                if (lower.contains('youtube.com/watch') ||
                                    lower.contains('youtu.be/')) {
                                  return 'Use a direct .mp3 URL or tap MP3 to upload an .mp3 file';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 52,
                            child: FilledButton.icon(
                              onPressed:
                              _uploadingAudio ? null : _pickAndUploadMp3,
                              icon: _uploadingAudio
                                  ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Icon(Icons.upload_file_rounded,
                                  size: 18),
                              label: const Text('MP3'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF7AC35D),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(color: Colors.white),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // SECTION 3: VISIBILITY & PUBLISH
                    _sectionBox(
                      icon: Icons.visibility_outlined,
                      title: '3. Visibility & Publish',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Play in User Background Playlist',
                              style: TextStyle(color: Colors.white),
                            ),
                            value: _active,
                            activeColor: const Color(0xFF7AC35D),
                            onChanged: (v) => setState(() => _active = v),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF7AC35D),
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(
                                    color: Colors.white, width: 1.5),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : Text(
                              widget.existing == null
                                  ? 'Publish Song'
                                  : 'Save Changes',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionBox({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF4F6B36).withOpacity(0.55),
            const Color(0xFF1E371B).withOpacity(0.75),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.75),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF7AC35D), size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _field(
      TextEditingController ctrl,
      String label, {
        bool required = false,
        String? Function(String?)? validator,
      }) {
    return TextFormField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.black.withOpacity(0.25),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.red.shade300),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.red.shade300, width: 1.5),
        ),
      ),
      validator: validator ??
          (required
              ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
              : null),
    );
  }
}

class _AdEditorSheet extends ConsumerStatefulWidget {
  final AdvertisementItem? existing;
  const _AdEditorSheet({this.existing});

  @override
  ConsumerState<_AdEditorSheet> createState() => _AdEditorSheetState();
}

class _AdEditorSheetState extends ConsumerState<_AdEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _posterCtrl;
  late final TextEditingController _thumbCtrl;
  late final TextEditingController _socialDescCtrl;
  late final TextEditingController _videoCtrl;
  late String _platform;
  late bool _active;
  bool _saving = false;
  bool _uploadingPoster = false;
  bool _uploadingThumb = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _posterCtrl = TextEditingController(text: e?.posterUrl ?? '');
    _thumbCtrl = TextEditingController(text: e?.socialThumbnailUrl ?? '');
    _socialDescCtrl = TextEditingController(text: e?.socialDescription ?? '');
    _videoCtrl = TextEditingController(text: e?.videoUrl ?? '');
    _platform = e?.socialPlatform ?? 'YOUTUBE';
    _active = e?.active ?? true;

    _videoCtrl.addListener(_autoFillYouTubeThumb);
  }

  void _autoFillYouTubeThumb() {
    if (_thumbCtrl.text.trim().isNotEmpty) return;
    final id = extractYouTubeId(_videoCtrl.text);
    if (id != null && mounted) {
      setState(() {
        _thumbCtrl.text = 'https://i.ytimg.com/vi/$id/maxresdefault.jpg';
        _platform = 'YOUTUBE';
      });
    }
  }

  @override
  void dispose() {
    _videoCtrl.removeListener(_autoFillYouTubeThumb);
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _posterCtrl.dispose();
    _thumbCtrl.dispose();
    _socialDescCtrl.dispose();
    _videoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload({required bool isPoster}) async {
    final picker = ImagePicker();
    final picked =
    await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;

    setState(() {
      if (isPoster) {
        _uploadingPoster = true;
      } else {
        _uploadingThumb = true;
      }
    });

    try {
      final url = await ref
          .read(adRepositoryProvider)
          .uploadImage(picked.path, picked.name);
      if (mounted) {
        setState(() {
          if (isPoster) {
            _posterCtrl.text = url;
          } else {
            _thumbCtrl.text = url;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingPoster = false;
          _uploadingThumb = false;
        });
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final isEdit = widget.existing != null;
    if (isEdit) {
      final confirmed = await _showConfirmPopup(
        context: context,
        icon: Icons.save_outlined,
        title: 'Confirm Advertisement Update',
        message: 'Save your changes to "${_titleCtrl.text.trim()}"?',
        confirmLabel: 'Confirm',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _saving = true);
    final ok = await _runWithProgressPopup(
      context: context,
      isMounted: () => mounted,
      loadingTitle:
      isEdit ? 'Updating Advertisement' : 'Publishing Advertisement',
      loadingSubtitle: isEdit
          ? 'Saving your advertisement changes...'
          : 'Publishing advertisement...',
      successMessage: isEdit
          ? 'Advertisement updated successfully!'
          : 'Advertisement published successfully!',
      task: () async {
        await ref.read(adRepositoryProvider).saveAd(
          id: widget.existing?.id,
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          posterUrl: _posterCtrl.text.trim(),
          socialThumbnailUrl: _thumbCtrl.text.trim().isEmpty
              ? null
              : _thumbCtrl.text.trim(),
          socialPlatform: _platform,
          socialDescription: _socialDescCtrl.text.trim().isEmpty
              ? null
              : _socialDescCtrl.text.trim(),
          videoUrl: _videoCtrl.text.trim(),
          active: _active,
          displayOrder: widget.existing?.displayOrder ?? 0,
        );
      },
    );

    if (mounted) {
      setState(() => _saving = false);
      if (ok) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: EdgeInsets.fromLTRB(16, 14, 16, bottomInset + 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF41592B), Color(0xFF1B3A1B)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: Colors.white.withOpacity(0.85),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.35),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.existing == null
                      ? 'New Advertisement'
                      : 'Edit Advertisement',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white70),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sectionContainer(
                      icon: Icons.campaign_outlined,
                      title: '1. Basic Info & Poster',
                      child: Column(
                        children: [
                          _field(
                            _titleCtrl,
                            'Advertisement Name / Title',
                            required: true,
                          ),
                          const SizedBox(height: 12),
                          _field(
                            _descCtrl,
                            'Strategy / Savings Description',
                            maxLines: 3,
                            required: true,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _field(
                                  _posterCtrl,
                                  'Poster Photo URL (or upload)',
                                  required: true,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 52,
                                child: FilledButton.icon(
                                  onPressed: _uploadingPoster
                                      ? null
                                      : () => _pickAndUpload(isPoster: true),
                                  icon: _uploadingPoster
                                      ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Icon(Icons.upload_rounded,
                                      size: 18),
                                  label: const Text('Upload'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF7AC35D),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      side: const BorderSide(
                                        color: Colors.white,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionContainer(
                      icon: Icons.ondemand_video_rounded,
                      title: '2. Video & Social Media',
                      child: Column(
                        children: [
                          DropdownButtonFormField<String>(
                            value: _platform,
                            dropdownColor: const Color(0xFF1B3A1B),
                            style: const TextStyle(color: Colors.white),
                            decoration:
                            _inputDecoration('Social Media Platform'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'YOUTUBE', child: Text('YouTube')),
                              DropdownMenuItem(
                                  value: 'FACEBOOK', child: Text('Facebook')),
                              DropdownMenuItem(
                                  value: 'TIKTOK', child: Text('TikTok')),
                              DropdownMenuItem(
                                  value: 'OTHER', child: Text('Other')),
                            ],
                            onChanged: (v) =>
                                setState(() => _platform = v ?? 'YOUTUBE'),
                          ),
                          const SizedBox(height: 12),
                          _field(
                            _videoCtrl,
                            'YouTube / Social Video Link URL',
                            required: true,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _field(
                                  _thumbCtrl,
                                  'Social Thumbnail URL (or upload)',
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 52,
                                child: FilledButton.icon(
                                  onPressed: _uploadingThumb
                                      ? null
                                      : () => _pickAndUpload(isPoster: false),
                                  icon: _uploadingThumb
                                      ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Icon(Icons.image_rounded,
                                      size: 18),
                                  label: const Text('Upload'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF7AC35D),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      side: const BorderSide(
                                        color: Colors.white,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _field(
                            _socialDescCtrl,
                            'Video / Social Media Description',
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionContainer(
                      icon: Icons.visibility_outlined,
                      title: '3. Visibility & Publish',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Visible on User Home Screen',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            value: _active,
                            activeColor: const Color(0xFF7AC35D),
                            onChanged: (v) => setState(() => _active = v),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF7AC35D),
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : Text(
                              widget.existing == null
                                  ? 'Publish Advertisement'
                                  : 'Save Changes',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionContainer({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF4F6B36).withOpacity(0.55),
            const Color(0xFF1E371B).withOpacity(0.75),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.75),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF7AC35D), size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.black.withOpacity(0.25),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.white, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade300),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade300, width: 1.5),
      ),
    );
  }

  Widget _field(
      TextEditingController ctrl,
      String label, {
        int maxLines = 1,
        bool required = false,
      }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: _inputDecoration(label),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
          : null,
    );
  }
}