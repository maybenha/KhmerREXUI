import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_client.dart';
import '../../core/localization/translation_provider.dart';
import '../auth/providers/auth_provider.dart';
import '../notifications/screens/message_to_admin_screen.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _loadingStatus = true;
  bool _submitting = false;
  bool _canChange = true;
  DateTime? _lastChangedAt;
  DateTime? _nextAllowedAt;
  int _daysRemaining = 0;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  String get _dateLocale =>
      ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';

  @override
  void initState() {
    super.initState();
    _loadPasswordStatus();
  }

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPasswordStatus() async {
    setState(() => _loadingStatus = true);
    try {
      final api = await ref.read(apiClientProvider.future);
      final res = await api.get('/api/auth/password-status');
      final code = res.statusCode ?? 0;
      if (code >= 200 && code < 300 && res.data is Map) {
        final data = res.data as Map<String, dynamic>;
        if (!mounted) return;
        setState(() {
          _canChange = (data['canChange'] as bool?) ?? true;
          _lastChangedAt = data['lastChangedAt'] != null
              ? DateTime.tryParse(data['lastChangedAt'].toString())?.toLocal()
              : null;
          _nextAllowedAt = data['nextAllowedAt'] != null
              ? DateTime.tryParse(data['nextAllowedAt'].toString())?.toLocal()
              : null;
          _daysRemaining = (data['daysRemaining'] as num?)?.toInt() ?? 0;
          _loadingStatus = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingStatus = false);
  }

  Future<void> _submit() async {
    if (!_canChange) {
      _openContactAdmin();
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    try {
      final api = await ref.read(apiClientProvider.future);
      final res = await api.post('/api/auth/change-password', data: {
        'oldPassword': _oldCtrl.text.trim(),
        'newPassword': _newCtrl.text.trim(),
        'confirmPassword': _confirmCtrl.text.trim(),
      });
      final code = res.statusCode ?? 0;
      if (code < 200 || code >= 300) {
        final msg = (res.data is Map && res.data['error'] != null)
            ? res.data['error'].toString()
            : 'Failed to update password ($code)';
        throw Exception(msg);
      }

      if (!mounted) return;
      _oldCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
      await _loadPasswordStatus();
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierColor: Colors.black.withOpacity(0.65),
        builder: (ctx) => Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 28),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_gradientStart, _gradientEnd],
                ),
                borderRadius: BorderRadius.circular(26),
                border:
                Border.all(color: Colors.white.withOpacity(0.85), width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _buttonGreen.withOpacity(0.22),
                      shape: BoxShape.circle,
                      border: Border.all(color: _buttonGreen, width: 2),
                    ),
                    child: const Icon(Icons.verified_rounded,
                        color: Colors.white, size: 44),
                  ),
                  const SizedBox(height: 16),
                  const TrText(
                    'Password Updated!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TrText(
                    'Your password was updated securely.\nNext self-change is available after 30 days.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: FilledButton.styleFrom(
                        backgroundColor: _buttonGreen,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side:
                          const BorderSide(color: Colors.white, width: 1.3),
                        ),
                      ),
                      child: const TrText(
                        'Done',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['error'] != null)
          ? e.response!.data['error'].toString()
          : 'Failed to update password';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText(msg),
          backgroundColor: Colors.red.shade700,
        ),
      );
      await _loadPasswordStatus();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openContactAdmin() {
    final auth = ref.read(authControllerProvider);
    final username = auth is AuthAuthenticated ? auth.user.username : '';
    final nextStr = _nextAllowedAt != null
        ? DateFormat('dd MMM yyyy').format(_nextAllowedAt!)
        : '30 days';

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MessageToAdminScreen(
          initialSubject: 'Urgent Password Reset Request',
          initialBody:
          'Hello Admin,\n\nI would like to request an urgent password change/reset for my account (@$username) before the 30-day waiting period ends (next self-change: $nextStr).\n\nThank you!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _darkGreen,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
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
                  _darkGreen.withOpacity(0.78),
                  _lightGreen.withOpacity(0.45),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 36),
              child: Column(
                children: [
                  // Logo & Title
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.amber.shade200.withOpacity(0.25),
                      border: Border.all(
                          color: Colors.amber.shade200.withOpacity(0.8),
                          width: 2),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/KhmerREX.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.savings_rounded,
                          color: Colors.white,
                          size: 42,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'KhmerREX',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TrText(
                    'Update Your Account Security.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.82),
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Main Change Password Container
                  Container(
                    padding: const EdgeInsets.all(20),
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
                          color: Colors.black.withOpacity(0.32),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const TrText(
                            'Change Password',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 30-day policy banner
                          _buildPolicyBanner(),
                          const SizedBox(height: 16),

                          // 1. Current Password Section
                          _buildInnerGroup(
                            title: '1. Current Password',
                            children: [
                              _fieldLabel('Old Password'),
                              const SizedBox(height: 6),
                              _buildPasswordField(
                                controller: _oldCtrl,
                                hint: _tr('Enter old password'),
                                obscure: _obscureOld,
                                enabled: _canChange && !_submitting,
                                onToggleObscure: () =>
                                    setState(() => _obscureOld = !_obscureOld),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return _tr('Enter your current password');
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // 2. New Password Section
                          _buildInnerGroup(
                            title: '2. New Password',
                            children: [
                              _fieldLabel('New Password'),
                              const SizedBox(height: 6),
                              _buildPasswordField(
                                controller: _newCtrl,
                                hint: _tr('Minimum 8 characters'),
                                obscure: _obscureNew,
                                enabled: _canChange && !_submitting,
                                onToggleObscure: () =>
                                    setState(() => _obscureNew = !_obscureNew),
                                validator: (v) {
                                  final val = v?.trim() ?? '';
                                  if (val.length < 8) {
                                    return _tr(
                                        'Password must be at least 8 characters');
                                  }
                                  if (val == _oldCtrl.text.trim()) {
                                    return _tr(
                                        'New password must differ from current password');
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              _fieldLabel('Confirm Password'),
                              const SizedBox(height: 6),
                              _buildPasswordField(
                                controller: _confirmCtrl,
                                hint: _tr('Re-enter new password'),
                                obscure: _obscureConfirm,
                                enabled: _canChange && !_submitting,
                                onToggleObscure: () => setState(
                                        () => _obscureConfirm = !_obscureConfirm),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return _tr(
                                        'Please confirm your new password');
                                  }
                                  if (v.trim() != _newCtrl.text.trim()) {
                                    return _tr('Passwords do not match');
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Primary Button
                          FilledButton(
                            onPressed:
                            (_submitting || _loadingStatus) ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: _canChange
                                  ? _buttonGreen
                                  : Colors.amber.shade700,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 15, horizontal: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                              side: const BorderSide(
                                  color: Colors.white, width: 1.5),
                            ),
                            child: _submitting
                                ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                                : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: TrText(
                                _canChange
                                    ? 'Update Password'
                                    : 'Contact Admin to Change Fast',
                                maxLines: 1,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Always-available Contact Admin button
                          TextButton.icon(
                            onPressed: _openContactAdmin,
                            icon: const Icon(Icons.support_agent_rounded,
                                color: Colors.white70, size: 18),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: TrText(
                                'Need faster reset? Contact Admin',
                                maxLines: 1,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                  decorationColor: Colors.white70,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPolicyBanner() {
    if (_loadingStatus) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.22),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  color: Colors.white70, strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Expanded(
              child: TrText(
                'Checking 30-day password change status...',
                style: TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
            ),
          ],
        ),
      );
    }

    if (_canChange) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _buttonGreen.withOpacity(0.18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _buttonGreen.withOpacity(0.7)),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _buttonGreen, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _lastChangedAt == null
                    ? _tr('You can change your password once every 30 days.')
                    : '${_tr('Ready to update (Last changed')} ${DateFormat('dd MMM yyyy', _dateLocale).format(_lastChangedAt!)}). ${_tr('Limit: once every 30 days.')}',
                style: const TextStyle(
                    color: Colors.white, fontSize: 12.5, height: 1.35),
              ),
            ),
          ],
        ),
      );
    }

    final nextStr = _nextAllowedAt != null
        ? DateFormat('dd MMM yyyy', _dateLocale).format(_nextAllowedAt!)
        : '${_tr('in')} $_daysRemaining ${_tr('days')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.shade900.withOpacity(0.32),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.shade300.withOpacity(0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_clock_rounded,
                  color: Colors.amber.shade200, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: TrText(
                  '30-Day Limit Active',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_tr('You already changed your password recently. You can change it again on')} $nextStr ($_daysRemaining ${_tr('day(s) remaining')}).\n\n${_tr('If you need to change it faster, tap "Contact Admin" below.')}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInnerGroup({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 3.5,
                height: 16,
                decoration: BoxDecoration(
                  color: _buttonGreen,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: TrText(
                  title,
                  style: TextStyle(
                    color: _buttonGreen,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return TrText(
      label,
      style: TextStyle(
        color: Colors.white.withOpacity(0.9),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required bool enabled,
    required VoidCallback onToggleObscure,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      enabled: enabled,
      validator: validator,
      style: const TextStyle(color: Colors.white, fontSize: 14.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
        prefixIcon: Icon(Icons.lock_outline_rounded,
            color: Colors.white.withOpacity(0.75), size: 20),
        suffixIcon: IconButton(
          onPressed: onToggleObscure,
          icon: Icon(
            obscure
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: Colors.white.withOpacity(0.75),
            size: 20,
          ),
        ),
        filled: true,
        fillColor: Colors.black.withOpacity(0.22),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _buttonGreen, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.8),
        ),
      ),
    );
  }
}