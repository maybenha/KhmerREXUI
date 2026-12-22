import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/localization/translation_provider.dart';
import '../data/qr_repository.dart';
import 'qr_payment_screen.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});
  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _ctrl = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handling = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _extractToken(String raw) {
    final trimmed = raw.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('token')) {
      return uri.queryParameters['token']!.trim();
    }
    return trimmed;
  }

  Future<void> _resolveAndOpenPayment(String rawValue) async {
    final token = _extractToken(rawValue);
    if (token.isEmpty) {
      _snack('Invalid QR code');
      return;
    }

    if (!_handling) {
      setState(() => _handling = true);
    }

    try {
      final repo = await ref.read(qrRepositoryProvider.future);
      final infoFuture = repo.resolve(token);

      // Ensure at least ~950ms smooth processing feedback
      await Future.wait([
        infoFuture,
        Future.delayed(const Duration(milliseconds: 950)),
      ]);

      final info = await infoFuture;
      if (!mounted) return;
      try {
        await _ctrl.stop();
      } catch (_) {}
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => QrPaymentScreen(info: info)),
      );
    } catch (e) {
      if (mounted) {
        _snack(e.toString().replaceFirst('Exception: ', ''));
        setState(() => _handling = false);
      }
    }
  }

  Future<void> _onDetect(BarcodeCapture cap) async {
    if (_handling) return;
    final raw =
        cap.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (raw == null || raw.trim().isEmpty) return;
    await _resolveAndOpenPayment(raw);
  }

  Future<void> _pickAndScanImage() async {
    if (_handling) return;
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted) return;

      setState(() => _handling = true);
      final analyzeFuture = _ctrl.analyzeImage(picked.path);

      // Smooth processing pause while decoding uploaded QR image
      await Future.wait([
        analyzeFuture,
        Future.delayed(const Duration(milliseconds: 500)),
      ]);

      final cap = await analyzeFuture;
      final raw =
          cap?.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;

      if (raw == null || raw.trim().isEmpty) {
        if (mounted) {
          setState(() => _handling = false);
          _snack('No QR code found in the selected image.');
        }
        return;
      }

      await _resolveAndOpenPayment(raw);
    } catch (e) {
      if (mounted) {
        setState(() => _handling = false);
        _snack('Failed to read QR image: $e');
      }
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: TrText(msg),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final flashTooltip =
        ref.watch(translatedTextProvider('Flashlight')).valueOrNull ??
            'Flashlight';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const TrText(
          'Scan to Pay',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: flashTooltip,
            icon: const Icon(Icons.flash_on, color: Colors.white),
            onPressed: () => _ctrl.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _ctrl, onDetect: _onDetect),

          ColorFiltered(
            colorFilter:
            ColorFilter.mode(Colors.black.withOpacity(0.6), BlendMode.srcOut),
            child: Stack(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.black,
                    backgroundBlendMode: BlendMode.dstOut,
                  ),
                ),
                Center(
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF7AC35D), width: 4),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7AC35D).withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
            ),
          ),

          if (_handling)
            Container(
              color: Colors.black54,
              child: Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 36),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B3A1B).withOpacity(0.92),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFF7AC35D),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.35),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Color(0xFF7AC35D)),
                      SizedBox(height: 16),
                      TrText(
                        'Processing...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6),
                      TrText(
                        'Reading QR & finding account...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          Positioned(
            left: 24,
            right: 24,
            bottom: 44,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TrText(
                  'Align QR code within the frame or upload a QR image',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                      fontSize: 13),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _handling ? null : _pickAndScanImage,
                    icon: const Icon(Icons.photo_library_outlined,
                        color: Colors.white),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TrText(
                        'Upload QR Code Image',
                        maxLines: 1,
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF7AC35D),
                      padding: const EdgeInsets.symmetric(
                          vertical: 15, horizontal: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      side: const BorderSide(color: Colors.white, width: 1.5),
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
}