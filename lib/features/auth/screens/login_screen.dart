import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import 'register_screen.dart';
import '../../../core/widget/no_internet_view.dart';
import '../../../core/widget/white_segmented_loader.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  // 10 Financial Quotes
  static const List<String> _quotes = [
    'Track Every Cent. Control Your Future.',
    'Your Money, Your Control.',
    'Spend Smart. Save More.',
    'Every Transaction Tells a Story.',
    'Manage Money. Live Better.',
    'Know Where Your Money Goes.',
    'Small Savings, Bigger Futures.',
    'Take Control of Your Finances.',
    'Track Today. Grow Tomorrow.',
    'Your Daily Financial Companion.',
  ];

  final math.Random _random = math.Random();
  late String _currentQuote;
  late final AnimationController _twinkleCtrl;

  // Brand Colors (matching CardScreen, HomeScreen & RegisterScreen)
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  @override
  void initState() {
    super.initState();
    _currentQuote = _quotes[_random.nextInt(_quotes.length)];
    _twinkleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5800),
    )..repeat();
  }

  @override
  void dispose() {
    _twinkleCtrl.dispose();
    _idCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshQuote() async {
    String nextQuote;
    do {
      nextQuote = _quotes[_random.nextInt(_quotes.length)];
    } while (nextQuote == _currentQuote && _quotes.length > 1);

    setState(() {
      _currentQuote = nextQuote;
    });
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(_idCtrl.text.trim(), _pwdCtrl.text.trim());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _goToRegister() async {
    FocusScope.of(context).unfocus();
    await showWhiteTransitionOverlay(
      context,
      delay: const Duration(milliseconds: 650),
      subtitle: 'Opening registration...',
    );
    if (!mounted) return;
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const RegisterScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.65)),
      filled: true,
      fillColor: Colors.black.withOpacity(0.22),
      prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.8)),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide:
        BorderSide(color: Colors.white.withOpacity(0.35), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _buttonGreen, width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFFF7B7B), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFFF7B7B), width: 2.0),
      ),
      errorStyle: const TextStyle(
        color: Color(0xFFFF8A8A),
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
      floatingLabelBehavior: FloatingLabelBehavior.never,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next is AuthError && isNetworkError(next.message)) {
        NoInternetDialog.show(
          context,
          onRetry: _submit,
          error: next.message,
        );
      }
    });

    final state = ref.watch(authControllerProvider);
    final rawError = state is AuthError ? state.message : null;
    final error = rawError == null ? null : friendlyErrorMessage(rawError);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. BACKGROUND IMAGE
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                Container(color: _darkGreen),
          ),

          // 2. DARK GREEN GRADIENT OVERLAY
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _darkGreen.withOpacity(0.90),
                  _darkGreen.withOpacity(0.75),
                  _lightGreen.withOpacity(0.45),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),

          // 3. FOREGROUND CONTENT WITH PULL-TO-REFRESH
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return RefreshIndicator(
                  onRefresh: _refreshQuote,
                  color: _darkGreen,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ConstrainedBox(
                      constraints:
                      BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 30),

                            // --- STANDALONE TWINKLING LOGO ---
                            Center(
                              child: _TwinkleLogo(
                                animation: _twinkleCtrl,
                                glowColor: _buttonGreen,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.asset(
                                    'assets/images/logo.png',
                                    height: 100,
                                    width: 100,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                    const Icon(Icons.eco,
                                        color: Colors.white, size: 80),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            const Text(
                              'KhmerREX',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 1.2,
                                shadows: [
                                  Shadow(
                                      color: Colors.black45,
                                      offset: Offset(0, 3),
                                      blurRadius: 8)
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Random Quote (updates on page load, pull-to-refresh, or tap)
                            GestureDetector(
                              onTap: _refreshQuote,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: Text(
                                  _currentQuote,
                                  key: ValueKey(_currentQuote),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.white.withOpacity(0.92),
                                    fontWeight: FontWeight.w400,
                                    shadows: const [
                                      Shadow(
                                          color: Colors.black26,
                                          offset: Offset(0, 2),
                                          blurRadius: 4)
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 36),

                            // TWINKLING WELCOME BACK PANEL
                            _TwinklePanelCard(
                              animation: _twinkleCtrl,
                              phaseOffset: 0.35,
                              borderRadius: 30,
                              gradientStart: _gradientStart,
                              gradientEnd: _gradientEnd,
                              glowColor: _buttonGreen,
                              padding: const EdgeInsets.all(24),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'Welcome Back',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Username Field
                                    TextFormField(
                                      controller: _idCtrl,
                                      textInputAction: TextInputAction.next,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      cursorColor: _buttonGreen,
                                      decoration: _buildInputDecoration(
                                        label: 'Username or phone',
                                        icon: Icons.person_outline,
                                      ),
                                      validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Required'
                                          : null,
                                    ),
                                    const SizedBox(height: 16),

                                    // Password Field (Numeric only)
                                    TextFormField(
                                      controller: _pwdCtrl,
                                      obscureText: _obscure,
                                      keyboardType: TextInputType.number,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _submit(),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      cursorColor: _buttonGreen,
                                      decoration: _buildInputDecoration(
                                        label: 'Password',
                                        icon: Icons.lock_outline,
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscure
                                                ? Icons.visibility_off
                                                : Icons.visibility,
                                            color:
                                            Colors.white.withOpacity(0.75),
                                          ),
                                          onPressed: () => setState(
                                                  () => _obscure = !_obscure),
                                        ),
                                      ),
                                      validator: (v) {
                                        if (v == null || v.trim().isEmpty) {
                                          return 'Required';
                                        }
                                        if (!RegExp(r'^\d+$')
                                            .hasMatch(v.trim())) {
                                          return 'Password must be numbers only';
                                        }
                                        return null;
                                      },
                                    ),

                                    if (error != null) ...[
                                      const SizedBox(height: 14),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.red.withOpacity(0.2),
                                          borderRadius:
                                          BorderRadius.circular(14),
                                          border: Border.all(
                                            color: const Color(0xFFFF7B7B)
                                                .withOpacity(0.6),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.error_outline,
                                              color: Color(0xFFFF8A8A),
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                error,
                                                style: const TextStyle(
                                                  color: Color(0xFFFF8A8A),
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 24),

                                    // LOGIN BUTTON WITH WHITE SEGMENTED LOADER
                                    FilledButton(
                                      onPressed: _loading ? null : _submit,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _buttonGreen,
                                        disabledBackgroundColor:
                                        _buttonGreen.withOpacity(0.5),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(30),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 16),
                                        side: const BorderSide(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                        elevation: 0,
                                      ),
                                      child: _loading
                                          ? const WhiteSegmentedLoader(
                                        size: 22,
                                        color: Colors.white,
                                      )
                                          : const Text(
                                        'Login',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Create Account Link
                            TextButton(
                              onPressed: _goToRegister,
                              child: Text(
                                "Don't have an account? Create one",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.95),
                                  fontWeight: FontWeight.w500,
                                  decoration: TextDecoration.underline,
                                  decorationColor:
                                  Colors.white.withOpacity(0.95),
                                  shadows: const [
                                    Shadow(
                                        color: Colors.black45,
                                        offset: Offset(0, 1),
                                        blurRadius: 3)
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Standalone twinkling logo (twinkle sheen + soft glow only, no stars or box)
class _TwinkleLogo extends StatelessWidget {
  final Animation<double> animation;
  final Color glowColor;
  final Widget child;

  const _TwinkleLogo({
    required this.animation,
    required this.glowColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, innerChild) {
        final t = animation.value;
        final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);

        final sweepActive = t < 0.45;
        final sweepPos = sweepActive
            ? -1.8 + Curves.easeInOut.transform(t / 0.45) * 3.6
            : -2.0;

        return SizedBox(
          width: 112,
          height: 112,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Soft radial glow behind the standalone logo
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      glowColor.withOpacity(0.28 + 0.20 * pulse),
                      Colors.white.withOpacity(0.08 + 0.08 * pulse),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),

              // Twinkle sheen directly across the logo pixels only
              ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (bounds) {
                  if (!sweepActive) {
                    return const LinearGradient(
                      colors: [Colors.transparent, Colors.transparent],
                    ).createShader(bounds);
                  }
                  return LinearGradient(
                    begin: Alignment(sweepPos - 0.55, -1.0),
                    end: Alignment(sweepPos + 0.55, 1.0),
                    colors: [
                      Colors.transparent,
                      Colors.white.withOpacity(0.0),
                      Colors.white.withOpacity(0.45),
                      Colors.white.withOpacity(0.0),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
                  ).createShader(bounds);
                },
                child: innerChild,
              ),
            ],
          ),
        );
      },
      child: child,
    );
  }
}

class _TwinklePanelCard extends StatelessWidget {
  final Animation<double> animation;
  final double phaseOffset;
  final double borderRadius;
  final Color gradientStart;
  final Color gradientEnd;
  final Color glowColor;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const _TwinklePanelCard({
    required this.animation,
    required this.phaseOffset,
    required this.borderRadius,
    required this.gradientStart,
    required this.gradientEnd,
    required this.glowColor,
    required this.padding,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, innerChild) {
        final t = (animation.value + phaseOffset) % 1.0;
        final glowPulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: [
              BoxShadow(
                color: glowColor.withOpacity(0.10 + 0.12 * glowPulse),
                blurRadius: 24 + 6 * glowPulse,
                spreadRadius: 0.5,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.32),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      gradientStart.withOpacity(0.88),
                      gradientEnd.withOpacity(0.92),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.55 + 0.25 * glowPulse),
                    width: 1.5,
                  ),
                ),
                child: CustomPaint(
                  painter: _TwinkleSheenPainter(progress: t),
                  foregroundPainter: _TwinkleRimPainter(
                    progress: t,
                    borderRadius: borderRadius,
                  ),
                  child: Padding(
                    padding: padding,
                    child: innerChild,
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _TwinkleSheenPainter extends CustomPainter {
  final double progress;

  const _TwinkleSheenPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final frostPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.14),
          Colors.white.withOpacity(0.03),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, frostPaint);

    if (progress < 0.55) {
      final eased = Curves.easeInOut.transform(progress / 0.55);
      final sweepPos = -1.6 + eased * 3.2;
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment(sweepPos - 0.75, -1.0),
          end: Alignment(sweepPos + 0.75, 1.0),
          colors: [
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.11),
            Colors.white.withOpacity(0.0),
            Colors.white.withOpacity(0.0),
          ],
          stops: const [0.0, 0.22, 0.5, 0.78, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, sheenPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TwinkleSheenPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _TwinkleRimPainter extends CustomPainter {
  final double progress;
  final double borderRadius;

  const _TwinkleRimPainter({
    required this.progress,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(borderRadius - 0.75),
    );
    final angle = progress * 2 * math.pi;

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(angle),
        colors: [
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.70),
          const Color(0xFFD6FFBF).withOpacity(0.48),
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.38),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.09, 0.17, 0.28, 0.54, 0.66, 0.78],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _TwinkleRimPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.borderRadius != borderRadius;
  }
}