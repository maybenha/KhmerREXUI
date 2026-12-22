import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/localization/translation_provider.dart';

class _AboutAssets {
  static const String heroBg = 'assets/images/farm_background.png';
  static const String showcase = 'assets/images/about_showcase.png';
  static const String mission = 'assets/images/about_mission.png';
  static const String featuresBanner = 'assets/images/about_features.png';
  static const String logo = 'assets/images/logo.png';

  static const String team1 = 'assets/images/panha.png';
  static const String team2 = 'assets/images/leang.jpg';
  static const String team3 = 'assets/images/monour.jpg';
}

class _WhyItem {
  final String title;
  final String description;
  const _WhyItem(this.title, this.description);
}

class _StoryItem {
  final String quote;
  final String author;
  final String location;
  const _StoryItem({
    required this.quote,
    required this.author,
    required this.location,
  });
}

class _TeamMember {
  final String name;
  final String role;
  final String tag;
  final IconData tagIcon;
  final String imageAsset;
  final double imageScale;
  final Alignment imageScaleAlignment;
  final Alignment imageAlignment;

  const _TeamMember({
    required this.name,
    required this.role,
    required this.tag,
    required this.tagIcon,
    required this.imageAsset,
    this.imageScale = 1.0,
    this.imageScaleAlignment = Alignment.center,
    this.imageAlignment = Alignment.topCenter,
  });
}

class AboutKhmerRexScreen extends ConsumerStatefulWidget {
  const AboutKhmerRexScreen({super.key});

  @override
  ConsumerState<AboutKhmerRexScreen> createState() =>
      _AboutKhmerRexScreenState();
}

class _AboutKhmerRexScreenState extends ConsumerState<AboutKhmerRexScreen>
    with SingleTickerProviderStateMixin {
  final Color _darkGreen = const Color(0xFF123828);
  final Color _tealGreen = const Color(0xFF174F45);
  final Color _lightGreen = const Color(0xFF7AC35D);
  final Color _limeBanner = const Color(0xFF8CC63F);

  int _expandedWhyIndex = 0;
  int _storyIndex = 0;
  late final AnimationController _twinkleCtrl;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  static const List<_WhyItem> _whyItems = [
    _WhyItem(
      'Accessible everywhere',
      'Track income, expenses, and saving goals seamlessly across your phone with offline-first support.',
    ),
    _WhyItem(
      'Dual-currency USD & KHR',
      'Built for Cambodia with instant 4,000 KHR = \$1 conversion across wallets, budgets, and goals.',
    ),
    _WhyItem(
      'Smart budgeting & alerts',
      'Set monthly limits per category and get timely alerts before overspending.',
    ),
    _WhyItem(
      'Accurate goal tracking',
      'Freeze funds safely into dedicated saving goals with exact 2-decimal progress tracking.',
    ),
    _WhyItem(
      'Secure local & cloud sync',
      'Your transactions stay cached locally and automatically sync safely when online.',
    ),
    _WhyItem(
      'Clear financial insights',
      'Visual analytics break down spending habits so you can plan ahead with confidence.',
    ),
  ];

  static const List<String> _capabilities = [
    'USD',
    'KHR',
    'BUDGETS',
    'GOALS',
    'ANALYTICS',
    'OFFLINE SYNC',
    'WALLET',
  ];

  static const List<_StoryItem> _stories = [
    _StoryItem(
      quote:
      '"I feel completely in control of our family budget and saving goals right at my fingertips."',
      author: 'Sokha Chan',
      location: 'Phnom Penh, Cambodia.',
    ),
    _StoryItem(
      quote:
      '"Switching between USD and KHR Riel seamlessly makes tracking daily expenses effortless."',
      author: 'Dara Meas',
      location: 'Siem Reap, Cambodia.',
    ),
  ];

  static const List<_TeamMember> _team = [
    _TeamMember(
      name: 'Mr. Yoeun Panha',
      role: 'Develop & Lead',
      tag: 'Developer',
      tagIcon: Icons.code_rounded,
      imageAsset: _AboutAssets.team1,
      imageScale: 0.99,
      imageScaleAlignment: Alignment(0.0, 0.87),
      imageAlignment: Alignment.center,
    ),
    _TeamMember(
      name: 'Mr. Vann Leang',
      role: 'System Analysis',
      tag: 'Analyst',
      tagIcon: Icons.analytics_outlined,
      imageAsset: _AboutAssets.team2,
    ),
    _TeamMember(
      name: 'Mr. Nem Monour',
      role: 'Concept Design',
      tag: 'Designer',
      tagIcon: Icons.palette_outlined,
      imageAsset: _AboutAssets.team3,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _twinkleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
  }

  @override
  void dispose() {
    _twinkleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aboutWord = _tr('About');

    return Scaffold(
      backgroundColor: _darkGreen,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: _darkGreen,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    _AboutAssets.logo,
                    width: 26,
                    height: 26,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.account_balance_wallet_rounded,
                      color: _lightGreen,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '$aboutWord KhmerREX',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeroSection(),
                _buildWhyUseSection(),
                _buildMissionSection(),
                _buildDevelopAndContributeSection(),
                _buildExploreBanner(),
                _buildFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 1. HERO BANNER (Self-sizing Stack prevents overflow on any screen)
  Widget _buildHeroSection() {
    final aboutWord = _tr('About');

    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            _AboutAssets.heroBg,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: _tealGreen),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _darkGreen.withOpacity(0.92),
                  _tealGreen.withOpacity(0.84),
                  _darkGreen.withOpacity(0.90),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$aboutWord KhmerREX',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 12),
              TrText(
                'Your smart personal finance companion built for Cambodia. Manage USD & KHR wallets, budgets, analytics, and saving goals in one place.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _heroChip(Icons.currency_exchange, 'USD & KHR',
                      translateLabel: false),
                  _heroChip(Icons.flag_outlined, 'Saving Goals'),
                  _heroChip(Icons.cloud_done_outlined, 'Auto Sync'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heroChip(IconData icon, String label, {bool translateLabel = true}) {
    const style = TextStyle(
      color: Colors.white,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _lightGreen, size: 15),
          const SizedBox(width: 6),
          translateLabel
              ? TrText(label, style: style)
              : Text(label, style: style),
        ],
      ),
    );
  }

  // 2. WHY USE KHMERREX + ECOSYSTEM
  Widget _buildWhyUseSection() {
    return Container(
      color: const Color(0xFFF8FAF7),
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_tr('Why use')} KhmerREX',
            style: TextStyle(
              color: _darkGreen,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          TrText(
            'Designed to make everyday money management simple, accurate, and stress-free.',
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          ...List.generate(_whyItems.length, (i) {
            final item = _whyItems[i];
            final isOpen = _expandedWhyIndex == i;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isOpen
                      ? _lightGreen.withOpacity(0.8)
                      : Colors.grey.shade200,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() {
                  _expandedWhyIndex = isOpen ? -1 : i;
                }),
                child: Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _lightGreen.withOpacity(0.16),
                              border: Border.all(color: _lightGreen),
                            ),
                            child: Icon(Icons.check,
                                color: _darkGreen, size: 14),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TrText(
                              item.title,
                              style: TextStyle(
                                color: _darkGreen,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Icon(
                            isOpen ? Icons.remove : Icons.add,
                            color: _darkGreen,
                            size: 20,
                          ),
                        ],
                      ),
                      if (isOpen) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(left: 36, right: 8),
                          child: TrText(
                            item.description,
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontSize: 12.8,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          _ImageTwinkleOverlay(
            animation: _twinkleCtrl,
            phaseOffset: 0.10,
            borderRadius: 24,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.asset(
                  _AboutAssets.showcase,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(_AboutAssets.heroBg, fit: BoxFit.cover),
                      Container(
                        color: _darkGreen.withOpacity(0.72),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.insights_rounded,
                                color: _lightGreen, size: 42),
                            const SizedBox(height: 8),
                            const TrText(
                              'All-in-One Wallet, Budgets & Goals',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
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
          ),
          const SizedBox(height: 28),
          Center(
            child: TrText(
              'Built For & Capabilities',
              style: TextStyle(
                color: _darkGreen,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Wrap(
              spacing: 16,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: _capabilities
                  .map(
                    (c) => (c == 'USD' || c == 'KHR')
                    ? Text(
                  c,
                  style: TextStyle(
                    color: _lightGreen,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    letterSpacing: 0.6,
                  ),
                )
                    : TrText(
                  c,
                  style: TextStyle(
                    color: _lightGreen,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    letterSpacing: 0.6,
                  ),
                ),
              )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // 3. MISSION / TESTIMONIAL SECTION
  Widget _buildMissionSection() {
    final story = _stories[_storyIndex];
    return Container(
      color: _tealGreen,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TrText(
              'Community Story',
              style: TextStyle(
                color: _darkGreen,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const TrText(
            'Smart Money, Happy Families',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _ImageTwinkleOverlay(
            animation: _twinkleCtrl,
            phaseOffset: 0.35,
            borderRadius: 22,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.asset(
                  _AboutAssets.mission,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(_AboutAssets.heroBg, fit: BoxFit.cover),
                      Container(
                        color: _darkGreen.withOpacity(0.55),
                        alignment: Alignment.center,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.favorite_rounded,
                              color: _tealGreen, size: 28),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          TrText(
            story.quote,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            story.author,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          TrText(
            story.location,
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: () => setState(() {
                  _storyIndex =
                      (_storyIndex - 1 + _stories.length) % _stories.length;
                }),
                icon: Icon(Icons.arrow_back_rounded,
                    color: Colors.white.withOpacity(0.75)),
              ),
              IconButton(
                onPressed: () => setState(() {
                  _storyIndex = (_storyIndex + 1) % _stories.length;
                }),
                icon: const Icon(Icons.arrow_forward_rounded,
                    color: Color(0xFFFFA726)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 4. DEVELOP AND CONTRIBUTE (3 profile cards in one frame, no scroll, twinkle on images)
  Widget _buildDevelopAndContributeSection() {
    return Container(
      color: const Color(0xFFF6F7F6),
      padding: const EdgeInsets.fromLTRB(12, 28, 12, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  'Develop and Contribute',
                  style: TextStyle(
                    color: _darkGreen,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                TrText(
                  'Dedicated builders and contributors creating trustworthy financial tools for everyone.',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < _team.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _buildTeamCard(_team[i], phaseOffset: i * 0.28),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamCard(_TeamMember member, {required double phaseOffset}) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.grey.shade200,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Large rounded-corner top portrait with soft twinkle effect
              _ImageTwinkleOverlay(
                animation: _twinkleCtrl,
                phaseOffset: phaseOffset,
                borderRadius: 17,
                accentColor: _lightGreen,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: AspectRatio(
                    aspectRatio: 0.95,
                    child: Container(
                      color: const Color(0xFFF3F5F2),
                      child: Transform.scale(
                        scale: member.imageScale,
                        alignment: member.imageScaleAlignment,
                        child: Image.asset(
                          member.imageAsset,
                          fit: BoxFit.cover,
                          alignment: member.imageAlignment,
                          errorBuilder: (_, __, ___) => Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [_tealGreen, _lightGreen],
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              member.name
                                  .split(' ')
                                  .map((w) => w.isNotEmpty ? w[0] : '')
                                  .take(2)
                                  .join(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              member.name,
                              style: TextStyle(
                                color: _darkGreen,
                                fontSize: 11.4,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          Icons.verified_rounded,
                          color: _lightGreen,
                          size: 12.5,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    TrText(
                      member.role,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 10.0,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F5F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      member.tagIcon,
                      size: 10.5,
                      color: _darkGreen.withOpacity(0.75),
                    ),
                    const SizedBox(width: 3),
                    TrText(
                      member.tag,
                      style: TextStyle(
                        color: _darkGreen.withOpacity(0.85),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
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

  // 5. EXPLORE DIVERSE FEATURES BANNER
  Widget _buildExploreBanner() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _limeBanner,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TrText(
              'Explore the most diverse of features',
              style: TextStyle(
                color: _darkGreen,
                fontSize: 21,
                fontWeight: FontWeight.bold,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 8),
            TrText(
              'Track expenses, build saving goals, monitor budgets, and review analytics—all tuned for daily life.',
              style: TextStyle(
                color: _darkGreen.withOpacity(0.85),
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            _ImageTwinkleOverlay(
              animation: _twinkleCtrl,
              phaseOffset: 0.65,
              borderRadius: 20,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Image.asset(
                    _AboutAssets.featuresBanner,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(_AboutAssets.heroBg, fit: BoxFit.cover),
                        Container(
                          color: _darkGreen.withOpacity(0.6),
                          alignment: Alignment.center,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.pie_chart_rounded,
                                  color: Colors.white, size: 28),
                              SizedBox(width: 14),
                              Icon(Icons.flag_rounded,
                                  color: Colors.white, size: 28),
                              SizedBox(width: 14),
                              Icon(Icons.insights_rounded,
                                  color: Colors.white, size: 28),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 6. FOOTER
  Widget _buildFooter() {
    return Container(
      color: _tealGreen,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      _AboutAssets.logo,
                      width: 28,
                      height: 28,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.account_balance_wallet_rounded,
                        color: _lightGreen,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'KhmerREX',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TrText(
                'Empowering smarter daily money habits with clear USD & KHR tracking, budgeting, and saving goals.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.75),
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _footerColumn('Features', const [
                      'Wallets & Cards',
                      'Budgets',
                      'Saving Goals',
                      'Analytics',
                    ]),
                  ),
                  Expanded(
                    child: _footerColumn('Get in Touch', const [
                      'support@khmerrex.com',
                      'Phnom Penh, Cambodia',
                      'Version 1.0.0',
                    ]),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Divider(color: Colors.white.withOpacity(0.18)),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  '© KhmerREX 2026. ${_tr('All Rights Reserved.')}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footerColumn(String heading, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TrText(
          heading,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
        ),
        const SizedBox(height: 8),
        ...items.map(
              (item) => Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: item.contains('@')
                ? Text(
              item,
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 12.2,
              ),
            )
                : TrText(
              item,
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 12.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Soft animated twinkle (sheen sweep + twinkling star sparkles + subtle rim) on images
class _ImageTwinkleOverlay extends StatelessWidget {
  final Animation<double> animation;
  final double phaseOffset;
  final double borderRadius;
  final Color accentColor;
  final Widget child;

  const _ImageTwinkleOverlay({
    required this.animation,
    required this.phaseOffset,
    required this.borderRadius,
    this.accentColor = const Color(0xFF7AC35D),
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, innerChild) {
        final t = (animation.value + phaseOffset) % 1.0;
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: CustomPaint(
            foregroundPainter: _ImageTwinklePainter(
              progress: t,
              borderRadius: borderRadius,
              accentColor: accentColor,
            ),
            child: innerChild,
          ),
        );
      },
      child: child,
    );
  }
}

class _ImageTwinklePainter extends CustomPainter {
  final double progress;
  final double borderRadius;
  final Color accentColor;

  const _ImageTwinklePainter({
    required this.progress,
    required this.borderRadius,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Soft diagonal light sweep across image
    if (progress < 0.48) {
      final eased = Curves.easeInOut.transform(progress / 0.48);
      final sweepPos = -1.5 + eased * 3.0;
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment(sweepPos - 0.55, -1.0),
          end: Alignment(sweepPos + 0.55, 1.0),
          colors: [
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.16),
            Colors.white.withOpacity(0.0),
          ],
          stops: const [0.15, 0.5, 0.85],
        ).createShader(rect);
      canvas.drawRect(rect, sheenPaint);
    }

    // 2. Soft twinkling 4-point star sparkles in corners
    final s1 = math.max(0.0, math.sin(progress * 2 * math.pi));
    final s2 = math.max(0.0, math.sin((progress + 0.35) * 2 * math.pi));
    final s3 = math.max(0.0, math.sin((progress + 0.68) * 2 * math.pi));

    _drawSparkle(
      canvas,
      Offset(size.width * 0.86, size.height * 0.14),
      5.5 + 3.5 * s1,
      s1 * 0.75,
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.14, size.height * 0.18),
      4.0 + 3.0 * s2,
      s2 * 0.65,
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.82, size.height * 0.82),
      3.5 + 2.5 * s3,
      s3 * 0.55,
    );

    // 3. Soft glowing rim around the rounded image
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(borderRadius - 0.75),
    );
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(progress * 2 * math.pi),
        colors: [
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.45),
          accentColor.withOpacity(0.35),
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.22),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.10, 0.18, 0.30, 0.55, 0.68, 0.80],
      ).createShader(rect);
    canvas.drawRRect(rrect, rimPaint);
  }

  void _drawSparkle(
      Canvas canvas, Offset center, double radius, double opacity) {
    if (opacity <= 0.02) return;

    final glowPaint = Paint()
      ..color = Colors.white.withOpacity(opacity * 0.38)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(center, radius * 0.65, glowPaint);

    final inner = radius * 0.24;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
      ..close();

    canvas.drawPath(
      path,
      Paint()..color = Colors.white.withOpacity(opacity),
    );
    canvas.drawCircle(
      center,
      inner,
      Paint()..color = const Color(0xFFE9FFD9).withOpacity(opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _ImageTwinklePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.accentColor != accentColor;
  }
}