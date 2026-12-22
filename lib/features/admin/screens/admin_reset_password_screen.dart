import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import 'admin_users_screen.dart';

class AdminResetPasswordScreen extends ConsumerStatefulWidget {
  final int? preselectedUserId;

  const AdminResetPasswordScreen({super.key, this.preselectedUserId});

  @override
  ConsumerState<AdminResetPasswordScreen> createState() =>
      _AdminResetPasswordScreenState();
}

class _AdminResetPasswordScreenState
    extends ConsumerState<AdminResetPasswordScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  final _formKey = GlobalKey<FormState>();
  final _searchCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  String _searchQuery = '';
  int? _selectedUserId;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedUserId = widget.preselectedUserId;
    Future.microtask(() {
      if (mounted) ref.invalidate(adminUsersProvider);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _phoneCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  String _normalizePhone(String p) =>
      p.replaceAll(RegExp(r'[\s\-()]'), '').trim();

  String _initials(String fullName, String username) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty && parts[0].length >= 2) {
      return parts[0].substring(0, 2).toUpperCase();
    }
    if (username.length >= 2) {
      return username.substring(0, 2).toUpperCase();
    }
    return 'U';
  }

  Future<void> _submit(Map<String, dynamic>? selectedUser) async {
    if (selectedUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a user first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final enteredPhone = _normalizePhone(_phoneCtrl.text);
    final userPhone =
    _normalizePhone((selectedUser['phoneNumber'] ?? '').toString());
    if (enteredPhone.isNotEmpty && enteredPhone != userPhone) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Phone number does not match this user\'s registered phone'),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    try {
      final api = await ref.read(apiClientProvider.future);
      final userId = (selectedUser['id'] as num).toInt();
      final res =
      await api.post('/api/admin/users/$userId/reset-password', data: {
        if (enteredPhone.isNotEmpty) 'phoneNumber': _phoneCtrl.text.trim(),
        'newPassword': _newPassCtrl.text.trim(),
        'confirmPassword': _confirmPassCtrl.text.trim(),
      });

      final code = res.statusCode ?? 0;
      if (code < 200 || code >= 300) {
        final msg = (res.data is Map && res.data['error'] != null)
            ? res.data['error'].toString()
            : 'Reset failed ($code)';
        throw Exception(msg);
      }

      if (!mounted) return;
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();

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
                  const Text(
                    'Password Reset!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Password for @${selectedUser['username']} has been updated successfully.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.82),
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
                          side: const BorderSide(color: Colors.white, width: 1.3),
                        ),
                      ),
                      child: const Text(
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
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['error'] != null)
          ? e.response!.data['error'].toString()
          : 'Failed to reset password';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);
    final rawUsers = (usersAsync.valueOrNull ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final q = _searchQuery.trim().toLowerCase();
    final filteredUsers = q.isEmpty
        ? rawUsers
        : rawUsers.where((u) {
      final username = (u['username'] ?? '').toString().toLowerCase();
      final fullName = (u['fullName'] ?? '').toString().toLowerCase();
      final phone = (u['phoneNumber'] ?? '').toString().toLowerCase();
      return username.contains(q) ||
          fullName.contains(q) ||
          phone.contains(q);
    }).toList();

    Map<String, dynamic>? selectedUser;
    if (_selectedUserId != null) {
      for (final u in rawUsers) {
        if ((u['id'] as num?)?.toInt() == _selectedUserId) {
          selectedUser = u;
          break;
        }
      }
    } else if (rawUsers.isNotEmpty) {
      selectedUser = rawUsers.first;
      _selectedUserId = (selectedUser['id'] as num?)?.toInt();
    }

    final selectedPhone =
    _normalizePhone((selectedUser?['phoneNumber'] ?? '').toString());
    final typedPhone = _normalizePhone(_phoneCtrl.text);
    final bool phoneMatched =
        selectedUser != null && typedPhone.isNotEmpty && typedPhone == selectedPhone;
    final bool phoneMismatch =
        selectedUser != null && typedPhone.isNotEmpty && typedPhone != selectedPhone;

    return Scaffold(
      backgroundColor: _darkGreen,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: _buttonGreen.withOpacity(0.75), width: 1.2),
                ),
                child: Text(
                  'Admin Support',
                  style: TextStyle(
                    color: _buttonGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
              child: Column(
                children: [
                  // Logo + Header
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.amber.shade200.withOpacity(0.25),
                      border: Border.all(
                          color: Colors.amber.shade200.withOpacity(0.85),
                          width: 2),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/KhmerREX.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.savings_rounded,
                          color: Colors.white,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Reset User Password',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Help users recover access when they forget their password.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.82),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Main Password Recovery Container
                  Container(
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
                          const Text(
                            'Password Recovery',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 1. Search & Verify User
                          _buildInnerGroup(
                            title: '1. Search & Verify User',
                            children: [
                              TextField(
                                controller: _searchCtrl,
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14),
                                decoration: InputDecoration(
                                  hintText: 'Search username, name, or phone...',
                                  hintStyle: TextStyle(
                                      color: Colors.white.withOpacity(0.5)),
                                  prefixIcon: const Icon(Icons.search_rounded,
                                      color: Colors.white70, size: 20),
                                  filled: true,
                                  fillColor: Colors.black.withOpacity(0.22),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                        color: Colors.white.withOpacity(0.3)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                        color: _buttonGreen, width: 1.6),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              if (usersAsync.isLoading)
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                        color: Colors.white),
                                  ),
                                )
                              else if (filteredUsers.isEmpty)
                                Padding(
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                                  child: Center(
                                    child: Text(
                                      'No matching users found',
                                      style: TextStyle(
                                          color: Colors.white.withOpacity(0.65)),
                                    ),
                                  ),
                                )
                              else
                                ConstrainedBox(
                                  constraints:
                                  const BoxConstraints(maxHeight: 220),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    itemCount: filteredUsers.length,
                                    separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                    itemBuilder: (_, i) {
                                      final u = filteredUsers[i];
                                      final uid = (u['id'] as num).toInt();
                                      final uname =
                                      (u['username'] ?? '').toString();
                                      final fname =
                                      (u['fullName'] ?? '').toString();
                                      final phone =
                                      (u['phoneNumber'] ?? '').toString();
                                      final isSelected =
                                          uid == _selectedUserId;

                                      return GestureDetector(
                                        onTap: () => setState(
                                                () => _selectedUserId = uid),
                                        child: AnimatedContainer(
                                          duration:
                                          const Duration(milliseconds: 160),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? _buttonGreen.withOpacity(0.24)
                                                : Colors.black.withOpacity(0.18),
                                            borderRadius:
                                            BorderRadius.circular(14),
                                            border: Border.all(
                                              color: isSelected
                                                  ? _buttonGreen
                                                  : Colors.white
                                                  .withOpacity(0.22),
                                              width: isSelected ? 1.6 : 1.0,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 40,
                                                height: 40,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? _buttonGreen
                                                      : Colors.white
                                                      .withOpacity(0.14),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                      color: Colors.white
                                                          .withOpacity(0.45)),
                                                ),
                                                child: Text(
                                                  _initials(fname, uname),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      fname.isNotEmpty
                                                          ? fname
                                                          : '@$uname',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                        FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                    Text(
                                                      '@$uname · $phone',
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withOpacity(0.7),
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Icon(
                                                isSelected
                                                    ? Icons.check_circle_rounded
                                                    : Icons.radio_button_unchecked,
                                                color: isSelected
                                                    ? _buttonGreen
                                                    : Colors.white38,
                                                size: 22,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),

                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Phone Number Verification',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '(Optional)',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.55),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14.5),
                                decoration: InputDecoration(
                                  hintText: selectedUser != null
                                      ? 'Verify phone (e.g. ${selectedUser['phoneNumber']})'
                                      : 'Enter user phone to verify',
                                  hintStyle: TextStyle(
                                      color: Colors.white.withOpacity(0.4)),
                                  prefixIcon: const Icon(Icons.phone_outlined,
                                      color: Colors.white70, size: 20),
                                  suffixIcon: phoneMatched
                                      ? Icon(Icons.check_circle_outline,
                                      color: _buttonGreen, size: 20)
                                      : phoneMismatch
                                      ? const Icon(Icons.error_outline,
                                      color: Colors.redAccent, size: 20)
                                      : null,
                                  filled: true,
                                  fillColor: Colors.black.withOpacity(0.22),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: phoneMatched
                                          ? _buttonGreen
                                          : phoneMismatch
                                          ? Colors.redAccent
                                          : Colors.white.withOpacity(0.35),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                        color: _buttonGreen, width: 1.8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // 2. Set New Password
                          _buildInnerGroup(
                            title: '2. Set New Password',
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _buttonGreen.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: _buttonGreen.withOpacity(0.55)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.info_outline_rounded,
                                        color: _buttonGreen, size: 18),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        'No current password needed for forgotten-password reset.',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'New Password',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _newPassCtrl,
                                obscureText: _obscureNew,
                                validator: (v) {
                                  if ((v?.trim().length ?? 0) < 4) {
                                    return 'Password must be at least 4 characters';
                                  }
                                  return null;
                                },
                                style: const TextStyle(color: Colors.white),
                                decoration: _passDeco(
                                  hint: 'Enter new password for user',
                                  obscure: _obscureNew,
                                  onToggle: () => setState(
                                          () => _obscureNew = !_obscureNew),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Confirm Password',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _confirmPassCtrl,
                                obscureText: _obscureConfirm,
                                validator: (v) {
                                  if (v?.trim() != _newPassCtrl.text.trim()) {
                                    return 'Passwords do not match';
                                  }
                                  return null;
                                },
                                style: const TextStyle(color: Colors.white),
                                decoration: _passDeco(
                                  hint: 'Re-enter new password',
                                  obscure: _obscureConfirm,
                                  onToggle: () => setState(
                                          () => _obscureConfirm = !_obscureConfirm),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // Primary CTA Button
                          FilledButton(
                            onPressed: _submitting
                                ? null
                                : () => _submit(selectedUser),
                            style: FilledButton.styleFrom(
                              backgroundColor: _buttonGreen,
                              padding: const EdgeInsets.symmetric(vertical: 15),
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
                                  color: Colors.white, strokeWidth: 2),
                            )
                                : const Text(
                              'Reset User Password',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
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

  Widget _buildInnerGroup({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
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
              Text(
                title,
                style: TextStyle(
                  color: _buttonGreen,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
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

  InputDecoration _passDeco({
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
      prefixIcon: Icon(Icons.lock_outline_rounded,
          color: Colors.white.withOpacity(0.75), size: 20),
      suffixIcon: IconButton(
        onPressed: onToggle,
        icon: Icon(
          obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          color: Colors.white.withOpacity(0.75),
          size: 20,
        ),
      ),
      filled: true,
      fillColor: Colors.black.withOpacity(0.22),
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
    );
  }
}