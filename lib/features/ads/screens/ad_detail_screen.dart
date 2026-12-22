import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/localization/translation_provider.dart';
import '../models/ad_model.dart';

class AdDetailScreen extends StatelessWidget {
  final AdvertisementItem ad;
  final String baseUrl;

  const AdDetailScreen({
    super.key,
    required this.ad,
    required this.baseUrl,
  });

  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  Future<void> _openVideo(BuildContext context) async {
    final raw = ad.videoUrl.trim();
    final uri = Uri.tryParse(raw.startsWith('http') ? raw : 'https://$raw');
    if (uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
    if (context.mounted) {
      await Clipboard.setData(ClipboardData(text: ad.videoUrl));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TrText('Could not open link directly. Video URL copied!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final poster = resolveAdMediaUrl(ad.posterUrl, baseUrl);
    final rawThumb = ad.socialThumbnailUrl;
    String resolvedThumb = resolveAdMediaUrl(rawThumb, baseUrl);
    if (resolvedThumb.isEmpty) {
      final ytId = extractYouTubeId(ad.videoUrl);
      if (ytId != null) {
        resolvedThumb = 'https://img.youtube.com/vi/$ytId/hqdefault.jpg';
      }
    }

    return Scaffold(
      backgroundColor: _darkGreen,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const TrText(
          'Strategy & Offer',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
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
                  _darkGreen.withOpacity(0.92),
                  _darkGreen.withOpacity(0.80),
                  _lightGreen.withOpacity(0.45),
                ],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_gradientStart, _gradientEnd],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.8), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Poster Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: AspectRatio(
                        aspectRatio: 16 / 10,
                        child: poster.isNotEmpty
                            ? Image.network(
                          poster,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _placeholderBox(),
                        )
                            : _placeholderBox(),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 2. Title / Name
                    TrText(
                      ad.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 3. Description
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: TrText(
                        ad.description,
                        style: TextStyle(
                          fontSize: 14.5,
                          color: Colors.white.withOpacity(0.9),
                          height: 1.55,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 4. YouTube / Social Media Section
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.30),
                        borderRadius: BorderRadius.circular(20),
                        border:
                        Border.all(color: Colors.white.withOpacity(0.18)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _buttonGreen.withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _buttonGreen),
                                ),
                                child: Text(
                                  ad.socialPlatform,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Flexible(
                                child: TrText(
                                  'Video Guide',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Clickable Social / YouTube Thumbnail
                          GestureDetector(
                            onTap: () => _openVideo(context),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: AspectRatio(
                                aspectRatio: 16 / 9,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (resolvedThumb.isNotEmpty)
                                      Image.network(
                                        resolvedThumb,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _placeholderBox(),
                                      )
                                    else
                                      _placeholderBox(),
                                    Container(
                                      color: Colors.black.withOpacity(0.25),
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade600
                                                .withOpacity(0.92),
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withOpacity(0.4),
                                                blurRadius: 12,
                                              )
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.play_arrow_rounded,
                                            color: Colors.white,
                                            size: 36,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          if (ad.socialDescription != null &&
                              ad.socialDescription!.trim().isNotEmpty) ...[
                            const SizedBox(height: 12),
                            TrText(
                              ad.socialDescription!,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 13.5,
                                height: 1.45,
                              ),
                            ),
                          ],

                          const SizedBox(height: 12),
                          Text(
                            ad.videoUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.lightGreenAccent.shade100,
                              fontSize: 12,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          const SizedBox(height: 14),

                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => _openVideo(context),
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: TrText(
                                  'Watch Full Video',
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: _buttonGreen,
                                foregroundColor: Colors.white,
                                padding:
                                const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: const BorderSide(
                                      color: Colors.white, width: 1.2),
                                ),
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

  Widget _placeholderBox() {
    return Container(
      color: Colors.black26,
      child: const Center(
        child:
        Icon(Icons.ondemand_video_rounded, color: Colors.white54, size: 48),
      ),
    );
  }
}