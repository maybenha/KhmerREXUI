import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profiles/data/profile_repository.dart';
import '../../wallet/models/wallet_model.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../data/qr_repository.dart';
import '../models/qr_models.dart';

class MyQrScreen extends ConsumerStatefulWidget {
  final int? walletId;
  const MyQrScreen({super.key, this.walletId});

  @override
  ConsumerState<MyQrScreen> createState() => _MyQrScreenState();
}

class _MyQrScreenState extends ConsumerState<MyQrScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _accentGold = const Color(0xFFD4AF37);

  final GlobalKey _qrCaptureKey = GlobalKey();

  Wallet? _wallet;
  WalletQrPayload? _payload;
  bool _loading = false;
  bool _savingImage = false;
  bool _sharingImage = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final wallets = ref.read(walletsProvider).valueOrNull ?? [];
      if (widget.walletId != null) {
        final w = wallets.where((w) => w.id == widget.walletId).firstOrNull;
        if (w != null) _loadPayload(w);
      } else if (wallets.isNotEmpty) {
        _loadPayload(wallets.first);
      }
    });
  }

  Future<void> _loadPayload(Wallet w) async {
    setState(() {
      _wallet = w;
      _payload = null;
      _loading = true;
    });
    try {
      final repo = await ref.read(qrRepositoryProvider.future);
      final p = await repo.payloadFor(w.id);
      if (mounted) setState(() => _payload = p);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatMasked16(String masked) {
    final cleaned = masked.replaceAll('*', '•').trim();
    final compact = cleaned.replaceAll(RegExp(r'\s+'), '');

    // Already 16+ characters (e.g., ••••••••••••1451 or 4111••••••••1451)
    if (compact.length >= 16) {
      final groups = <String>[];
      for (int i = 0; i < compact.length; i += 4) {
        final end = (i + 4).clamp(0, compact.length);
        groups.add(compact.substring(i, end));
      }
      return groups.join(' ');
    }

    // Extract last 4 visible digits/chars and pad to 16 digits (12 dots + 4 digits)
    final digitsOnly = compact.replaceAll('•', '');
    final last4 = digitsOnly.length >= 4
        ? digitsOnly.substring(digitsOnly.length - 4)
        : digitsOnly.padLeft(4, '•');
    return '•••• •••• •••• $last4';
  }

  Future<Uint8List?> _captureQrPngBytes() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary = _qrCaptureKey.currentContext?.findRenderObject()
    as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final ui.Image img = await boundary.toImage(pixelRatio: 4.0);
    final ByteData? byteData =
    await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();

    return byteData?.buffer.asUint8List();
  }

  Future<void> _saveQrImage(Wallet w) async {
    if (_savingImage || _sharingImage) return;
    setState(() => _savingImage = true);

    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gallery permission is required to save QR image'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }

      final pngBytes = await _captureQrPngBytes();
      if (pngBytes == null) {
        throw Exception('Failed to generate QR image');
      }

      await Gal.putImageBytes(
        pngBytes,
        name: 'KhmerREX_QR_${w.id}_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('QR image saved to Gallery'),
            backgroundColor: _darkGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on GalException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save QR image: ${e.type.message}'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save QR image: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _savingImage = false);
    }
  }

  Future<void> _shareQrImage(Wallet w, String userName) async {
    if (_savingImage || _sharingImage) return;
    setState(() => _sharingImage = true);

    try {
      final pngBytes = await _captureQrPngBytes();
      if (pngBytes == null) {
        throw Exception('Failed to generate QR image');
      }

      final XFile xFile;
      if (kIsWeb) {
        xFile = XFile.fromData(
          pngBytes,
          mimeType: 'image/png',
          name: 'KhmerREX_QR_${w.id}.png',
        );
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/KhmerREX_QR_${w.id}.png');
        await file.writeAsBytes(pngBytes, flush: true);
        xFile = XFile(file.path, mimeType: 'image/png');
      }

      await Share.shareXFiles(
        [xFile],
        text: 'KhmerREX QR · $userName (${w.currency})',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not share QR image: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[];

    // Resolve User Full Name (same logic as MainShell)
    final auth = ref.watch(authControllerProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    final fullName = (profile != null && profile.fullName.isNotEmpty)
        ? profile.fullName
        : (auth is AuthAuthenticated ? auth.user.fullName : 'User');
    final userName = fullName.trim().isNotEmpty
        ? fullName.trim()
        : (auth is AuthAuthenticated ? auth.user.username : 'User');

    return Scaffold(
      backgroundColor: _darkGreen,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'My QR Code',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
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
                  _lightGreen.withOpacity(0.50),
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildBrandHeader(),
                        const SizedBox(height: 14),

                        if (wallets.length > 1) ...[
                          _buildWalletSelector(wallets),
                          const SizedBox(height: 14),
                        ],

                        if (wallets.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.35),
                                width: 1.2,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'Create your main card first.',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          )
                        else if (_loading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 80),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                          )
                        else if (_payload != null && _wallet != null) ...[
                            _buildQrCard(_wallet!, _payload!, userName),
                            const SizedBox(height: 14),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'Save or share your QR card so friends can scan or upload it to transfer to you.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.85),
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                      ],
                    ),
                  ),
                ),

                // FROSTED BOTTOM ACTION BAR
                if (_payload != null && _wallet != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.25),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _FrostedQrActionButton(
                                icon: Icons.home_rounded,
                                label: 'Done',
                                onTap: () => Navigator.of(context).pop(),
                              ),
                              _FrostedQrActionButton(
                                icon: Icons.download_rounded,
                                label: 'Save QR',
                                isLoading: _savingImage,
                                onTap: () => _saveQrImage(_wallet!),
                              ),
                              _FrostedQrActionButton(
                                icon: Icons.share_rounded,
                                label: 'Share QR',
                                isLoading: _sharingImage,
                                onTap: () =>
                                    _shareQrImage(_wallet!, userName),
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
        ],
      ),
    );
  }

  Widget _buildBrandHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            'assets/images/logo.png',
            width: 42,
            height: 42,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.eco_rounded, color: _accentGold, size: 24),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'KhmerREX',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                height: 1.1,
              ),
            ),
            Text(
              'RECEIVE PAYMENT',
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWalletSelector(List<Wallet> wallets) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: wallets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final w = wallets[index];
          final selected = _wallet?.id == w.id;
          return ChoiceChip(
            label: Text('${w.currency} · ${_formatMasked16(w.maskedNumber)}'),
            selected: selected,
            onSelected: (_) => _loadPayload(w),
            selectedColor: Colors.white,
            backgroundColor: Colors.white.withOpacity(0.14),
            labelStyle: TextStyle(
              color: selected ? _darkGreen : Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            side: BorderSide(
              color: selected ? Colors.white : Colors.white.withOpacity(0.35),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            showCheckmark: false,
          );
        },
      ),
    );
  }

  Widget _buildQrCard(Wallet w, WalletQrPayload p, String userName) {
    final formattedCardNumber = _formatMasked16(w.maskedNumber);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SizedBox(
          width: double.infinity,
          child: RepaintBoundary(
            key: _qrCaptureKey,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.black.withOpacity(0.08),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(27),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // TOP CARD BANNER
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _darkGreen,
                              const Color(0xFF2B5226),
                            ],
                          ),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: Image.asset(
                                'assets/images/logo.png',
                                width: 34,
                                height: 34,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.eco_rounded,
                                  color: _accentGold,
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'KhmerREX QR',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _accentGold.withOpacity(0.20),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _accentGold.withOpacity(0.75),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                w.currency,
                                style: TextStyle(
                                  color: _accentGold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // USER FULL NAME + 16-DIGIT MASKED NUMBER + RESPONSIVE QR CODE
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final qrSize =
                            (constraints.maxWidth - 24).clamp(180.0, 270.0);
                            return Column(
                              children: [
                                Text(
                                  userName,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1A222C),
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  formattedCardNumber,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    color: Color(0xFF6B7280),
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 18),

                                CustomPaint(
                                  size: const Size(double.infinity, 1.5),
                                  painter: _QrDashedLinePainter(
                                    color: const Color(0xFFD1D5DB),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: const Color(0xFFE5E7EB),
                                      width: 1,
                                    ),
                                  ),
                                  child: QrImageView(
                                    data: p.deepLink,
                                    version: QrVersions.auto,
                                    size: qrSize,
                                    backgroundColor: Colors.white,
                                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Scan or Upload QR to Pay (${w.currency})',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFF6B7280),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QrDashedLinePainter extends CustomPainter {
  final Color color;
  _QrDashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    const dashWidth = 6.0;
    const dashSpace = 5.0;
    double startX = 0;
    final y = size.height / 2;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, y),
        Offset((startX + dashWidth).clamp(0, size.width), y),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _QrDashedLinePainter oldDelegate) => false;
}

class _FrostedQrActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLoading;

  const _FrostedQrActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: isLoading
                  ? const CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              )
                  : Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}