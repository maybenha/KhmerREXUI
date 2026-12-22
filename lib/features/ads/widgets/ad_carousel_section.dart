import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ad_model.dart';
import '../providers/ad_provider.dart';
import '../screens/ad_detail_screen.dart';

class AdCarouselSection extends ConsumerStatefulWidget {
  const AdCarouselSection({super.key});

  @override
  ConsumerState<AdCarouselSection> createState() => _AdCarouselSectionState();
}

class _AdCarouselSectionState extends ConsumerState<AdCarouselSection>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollCtrl = ScrollController();
  late final Ticker _ticker;
  Duration? _lastTick;
  bool _isUserDragging = false;
  Timer? _resumeTimer;

  static const double _scrollSpeedPxPerSec = 28.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (!mounted || !_scrollCtrl.hasClients || _isUserDragging) {
      _lastTick = elapsed;
      return;
    }

    final ads = ref.read(activeAdsProvider).valueOrNull?.items;
    if (ads == null || ads.length <= 1) {
      _lastTick = elapsed;
      return;
    }

    if (_lastTick != null) {
      final dt = (elapsed - _lastTick!).inMicroseconds / 1e6;
      final maxExtent = _scrollCtrl.position.maxScrollExtent;
      if (maxExtent > 0 && dt > 0 && dt < 0.2) {
        final next = _scrollCtrl.offset + _scrollSpeedPxPerSec * dt;
        if (next < maxExtent) {
          _scrollCtrl.jumpTo(next);
        } else {
          _scrollCtrl.jumpTo(0);
        }
      }
    }
    _lastTick = elapsed;
  }

  void _pauseAutoScroll() {
    _resumeTimer?.cancel();
    _isUserDragging = true;
  }

  void _scheduleResume() {
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        _lastTick = null;
        _isUserDragging = false;
      }
    });
  }

  @override
  void dispose() {
    _resumeTimer?.cancel();
    _ticker.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adsAsync = ref.watch(activeAdsProvider);

    return adsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (bundle) {
        final ads = bundle.items;
        final baseUrl = bundle.baseUrl;
        if (ads.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Smart Tips & Offers',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.85),
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 205,
              child: Listener(
                onPointerDown: (_) => _pauseAutoScroll(),
                onPointerUp: (_) => _scheduleResume(),
                onPointerCancel: (_) => _scheduleResume(),
                child: ListView.builder(
                  controller: _scrollCtrl,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: ads.length > 1 ? null : 1,
                  itemBuilder: (context, index) {
                    final ad = ads[index % ads.length];
                    final poster = resolveAdMediaUrl(ad.posterUrl, baseUrl);
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _AdPosterCard(
                        ad: ad,
                        posterUrl: poster,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AdDetailScreen(
                                ad: ad,
                                baseUrl: baseUrl,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AdPosterCard extends StatelessWidget {
  final AdvertisementItem ad;
  final String posterUrl;
  final VoidCallback onTap;

  const _AdPosterCard({
    required this.ad,
    required this.posterUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 156,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.28),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 13,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (posterUrl.isNotEmpty)
                    Image.network(
                      posterUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _fallbackPoster(),
                    )
                  else
                    _fallbackPoster(),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ad.socialPlatform == 'YOUTUBE'
                                ? Icons.play_circle_fill_rounded
                                : Icons.ondemand_video_rounded,
                            color: Colors.white,
                            size: 12,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            ad.socialPlatform,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      ad.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF1B3A1B),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackPoster() {
    return Container(
      color: const Color(0xFF334E32),
      child: const Center(
        child: Icon(Icons.campaign_rounded, color: Colors.white70, size: 38),
      ),
    );
  }
}