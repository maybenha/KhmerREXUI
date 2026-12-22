import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../../../core/widget/no_internet_view.dart';
import '../../../core/widget/white_segmented_loader.dart';
import '../../wallet/providers/wallet_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _loading = false;
  bool _accept = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isPoppingBack = false;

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

  // Brand Colors (matching CardScreen, HomeScreen & LoginScreen)
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  // Form level error (e.g., from the server)
  String? _formError;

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
    _fullName.dispose();
    _username.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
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

  Future<void> _backToLoginWithDelay() async {
    if (_isPoppingBack || !mounted) return;
    _isPoppingBack = true;
    FocusScope.of(context).unfocus();
    await showWhiteTransitionOverlay(
      context,
      delay: const Duration(milliseconds: 650),
      subtitle: 'Returning to sign in...',
    );
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      _isPoppingBack = false;
    }
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() => _formError = null);

    if (!_formKey.currentState!.validate() || !_accept) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    try {
      await ref.read(authControllerProvider.notifier).register(
        fullName: _fullName.text.trim(),
        username: _username.text.trim(),
        email: _email.text.trim(),
        phoneNumber: _phone.text.trim(),
        password: _password.text.trim(),
        confirmPassword: _confirm.text.trim(),
      );

      final state = ref.read(authControllerProvider);
      if (state is AuthError) {
        if (mounted) setState(() => _loading = false);
        if (isNetworkError(state.message)) {
          if (mounted) {
            NoInternetDialog.show(
              context,
              onRetry: _submit,
              error: state.message,
            );
            setState(() => _formError = friendlyErrorMessage(state.message));
          }
        } else {
          if (mounted) {
            setState(() => _formError = friendlyErrorMessage(state.message));
          }
        }
        return;
      }

      if (mounted) {
        setState(() => _loading = false);
        await _showSuccessPopupAndReturn();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        if (isNetworkError(e)) {
          NoInternetDialog.show(context, onRetry: _submit, error: e);
          setState(() => _formError = friendlyErrorMessage(e));
        } else {
          setState(() {
            _formError = 'An unexpected error occurred. Please try again.';
          });
        }
      }
    }
  }

  Future<void> _showSuccessPopupAndReturn() async {
    BuildContext? dialogCtx;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (ctx) {
        dialogCtx = ctx;
        return Material(
          type: MaterialType.transparency,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: _TwinklePanelCard(
                animation: _twinkleCtrl,
                phaseOffset: 0.0,
                borderRadius: 30,
                gradientStart: _gradientStart,
                gradientEnd: _gradientEnd,
                glowColor: _buttonGreen,
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _buttonGreen.withOpacity(0.22),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withOpacity(0.5), width: 1.2),
                      ),
                      child: Icon(Icons.check_circle_rounded,
                          color: _buttonGreen, size: 58),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Registration Successful!',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        decoration: TextDecoration.none,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your account has been created successfully.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 13.5,
                        decoration: TextDecoration.none,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    const WhiteSegmentedLoader(size: 30, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    await Future.delayed(const Duration(milliseconds: 1800));

    if (dialogCtx != null && dialogCtx!.mounted) {
      Navigator.of(dialogCtx!, rootNavigator: true).pop();
    }

    if (!mounted) return;
    ref.invalidate(walletsProvider);

    await showWhiteTransitionOverlay(
      context,
      delay: const Duration(milliseconds: 700),
      subtitle: 'Account created! Returning to sign in...',
    );

    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool? obscureState,
    VoidCallback? onToggleObscure,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onFieldSubmitted,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword ? (obscureState ?? true) : false,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      onFieldSubmitted: onFieldSubmitted,
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w500,
        letterSpacing: isPassword ? 1.0 : 0.0,
      ),
      cursorColor: _buttonGreen,
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
        TextStyle(color: Colors.white.withOpacity(0.65), letterSpacing: 0),
        filled: true,
        fillColor: Colors.black.withOpacity(0.22),
        prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.8)),
        suffixIcon: isPassword
            ? IconButton(
          icon: Icon(
            (obscureState ?? true)
                ? Icons.visibility_off
                : Icons.visibility,
            color: Colors.white.withOpacity(0.75),
          ),
          onPressed: onToggleObscure,
        )
            : null,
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
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _backToLoginWithDelay();
        }
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: _backToLoginWithDelay,
          ),
          title: const Text(
            'Create Account',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/farm_background.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Container(color: _darkGreen),
            ),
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
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _refreshQuote,
                color: _darkGreen,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 6),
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
                              fontWeight: FontWeight.w500,
                              shadows: const [
                                Shadow(
                                    color: Colors.black45,
                                    offset: Offset(0, 2),
                                    blurRadius: 4)
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      _TwinklePanelCard(
                        animation: _twinkleCtrl,
                        phaseOffset: 0.25,
                        borderRadius: 30,
                        gradientStart: _gradientStart,
                        gradientEnd: _gradientEnd,
                        glowColor: _buttonGreen,
                        padding: const EdgeInsets.all(22),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTextField(
                                controller: _fullName,
                                label: 'Full name',
                                icon: Icons.person_outline,
                                validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Full name is required'
                                    : null,
                              ),
                              const SizedBox(height: 14),

                              _buildTextField(
                                controller: _username,
                                label: 'Username',
                                icon: Icons.alternate_email,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Username is required';
                                  }
                                  if (v.trim().length < 3) {
                                    return 'Minimum 3 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              _buildTextField(
                                controller: _email,
                                label: 'Email (optional)',
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return null;
                                  }
                                  if (!RegExp(
                                      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                      .hasMatch(v.trim())) {
                                    return 'Please enter a valid email address';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              _buildTextField(
                                controller: _phone,
                                label: 'Phone number',
                                icon: Icons.phone_outlined,
                                keyboardType: TextInputType.phone,
                                validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Phone number is required'
                                    : null,
                              ),
                              const SizedBox(height: 14),

                              // NUMERIC-ONLY PASSWORD FIELD
                              _buildTextField(
                                controller: _password,
                                label: 'Password (numbers 0-9, min 8)',
                                icon: Icons.lock_outline,
                                isPassword: true,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                obscureState: _obscurePassword,
                                onToggleObscure: () => setState(() =>
                                _obscurePassword = !_obscurePassword),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Password is required';
                                  }
                                  if (!RegExp(r'^\d+$').hasMatch(v.trim())) {
                                    return 'Numbers only (0-9)';
                                  }
                                  if (v.trim().length < 8) {
                                    return 'Minimum 8 digits required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              // NUMERIC-ONLY CONFIRM PASSWORD FIELD
                              _buildTextField(
                                controller: _confirm,
                                label: 'Confirm password (numbers 0-9)',
                                icon: Icons.lock_outline,
                                isPassword: true,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                obscureState: _obscureConfirm,
                                onToggleObscure: () => setState(
                                        () => _obscureConfirm = !_obscureConfirm),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Please confirm your password';
                                  }
                                  if (!RegExp(r'^\d+$').hasMatch(v.trim())) {
                                    return 'Numbers only (0-9)';
                                  }
                                  if (v.trim() != _password.text.trim()) {
                                    return 'Passwords do not match';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              Theme(
                                data: Theme.of(context).copyWith(
                                  unselectedWidgetColor:
                                  Colors.white.withOpacity(0.7),
                                  checkboxTheme: CheckboxThemeData(
                                    side: BorderSide(
                                        color: Colors.white.withOpacity(0.7),
                                        width: 1.5),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                                child: CheckboxListTile(
                                  value: _accept,
                                  onChanged: (v) =>
                                      setState(() => _accept = v ?? false),
                                  title: Text(
                                    'I accept the terms and conditions',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 13,
                                    ),
                                  ),
                                  activeColor: _buttonGreen,
                                  checkColor: Colors.white,
                                  controlAffinity:
                                  ListTileControlAffinity.leading,
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                ),
                              ),

                              if (_formError != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(14),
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
                                          _formError!,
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

                              const SizedBox(height: 22),

                              FilledButton(
                                onPressed:
                                (_loading || !_accept) ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: _buttonGreen,
                                  disabledBackgroundColor:
                                  _buttonGreen.withOpacity(0.4),
                                  disabledForegroundColor:
                                  Colors.white.withOpacity(0.6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 16),
                                  side: BorderSide(
                                    color: (_loading || !_accept)
                                        ? Colors.white.withOpacity(0.4)
                                        : Colors.white,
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
                                  'Register',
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
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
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