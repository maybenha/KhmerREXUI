import 'package:flutter/material.dart';

/// Returns true if [error] looks like a slow/timeout connection issue.
bool isSlowConnectionError(Object? error) {
  if (error == null) return false;
  final msg = error.toString().toLowerCase();
  return msg.contains('connection timeout') ||
      msg.contains('send timeout') ||
      msg.contains('receive timeout') ||
      msg.contains('connection timed out') ||
      msg.contains('took longer than') ||
      msg.contains('slow internet') ||
      msg.contains('slow or unstable');
}

/// Returns true if [error] (an Exception, Error, or String message)
/// looks like a network / Wi-Fi / timeout / server-unreachable connection issue.
bool isNetworkError(Object? error) {
  if (error == null) return false;
  final msg = error.toString().toLowerCase();
  return isSlowConnectionError(error) ||
      msg.contains('no internet') ||
      msg.contains('lost internet') ||
      msg.contains('socketexception') ||
      msg.contains('connection error') ||
      msg.contains('connection errored') ||
      msg.contains('connection failed') ||
      msg.contains('connection refused') ||
      msg.contains('connection reset') ||
      msg.contains('network is unreachable') ||
      msg.contains('failed host lookup') ||
      msg.contains('no address associated with hostname') ||
      msg.contains('software caused connection abort') ||
      msg.contains('dioexception [connection') ||
      msg.contains('dioexception [unknown') ||
      msg.contains('errno = 101') ||
      msg.contains('errno = 111') ||
      msg.contains('errno = 110') ||
      msg.contains('xmlhttprequest error');
}

/// Converts raw technical exceptions into a clean user-facing message.
String friendlyErrorMessage(Object error) {
  if (isSlowConnectionError(error)) {
    return 'Slow internet connection. Please check your connection and try again.';
  }
  if (isNetworkError(error)) {
    return 'No Internet connection found. Please check your connection.';
  }
  final raw = error.toString().replaceFirst('Exception: ', '');
  if (raw.toLowerCase().contains('dioexception')) {
    return 'Connection problem. Please try again.';
  }
  return raw;
}

/// Full-screen/inline widget used on data screens (e.g. AdminDashboardScreen).
class NoInternetView extends StatelessWidget {
  final VoidCallback onRetry;
  final String title;
  final String message;
  final String buttonText;

  const NoInternetView({
    super.key,
    required this.onRetry,
    this.title = 'Ooops!',
    this.message = 'No Internet connection found.\nCheck your connection.',
    this.buttonText = 'Try Again',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: NoInternetCard(
          title: title,
          message: message,
          buttonText: buttonText,
          onRetry: onRetry,
        ),
      ),
    );
  }
}

/// Modal popup used on form screens (e.g. LoginScreen, RegisterScreen).
class NoInternetDialog extends StatelessWidget {
  final VoidCallback? onRetry;
  final String title;
  final String message;
  final String buttonText;

  const NoInternetDialog({
    super.key,
    this.onRetry,
    this.title = 'Ooops!',
    this.message = 'No Internet connection found.\nCheck your connection.',
    this.buttonText = 'Try Again',
  });

  static Future<void> show(
      BuildContext context, {
        VoidCallback? onRetry,
        Object? error,
      }) {
    final isSlow = isSlowConnectionError(error);
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: NoInternetCard(
          title: isSlow ? 'Slow Connection!' : 'Ooops!',
          message: isSlow
              ? 'Your internet connection is too slow.\nPlease check your connection and try again.'
              : 'No Internet connection found.\nCheck your connection.',
          onRetry: () {
            Navigator.of(dialogContext).pop();
            onRetry?.call();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: NoInternetCard(
        title: title,
        message: message,
        buttonText: buttonText,
        onRetry: () {
          Navigator.of(context).pop();
          onRetry?.call();
        },
      ),
    );
  }
}

/// The clean white card matching the "Ooops! No Internet connection" design.
class NoInternetCard extends StatelessWidget {
  final VoidCallback onRetry;
  final String title;
  final String message;
  final String buttonText;

  const NoInternetCard({
    super.key,
    required this.onRetry,
    this.title = 'Ooops!',
    this.message = 'No Internet connection found.\nCheck your connection.',
    this.buttonText = 'Try Again',
  });

  static const Color _coralRed = Color(0xFFFF5A4E);

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 34),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 150,
              height: 120,
              child: CustomPaint(painter: _NoWifiIllustrationPainter()),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: Color(0xFF555555),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: Color(0xFF9E9E9E),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: _coralRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  buttonText,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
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

class _NoWifiIllustrationPainter extends CustomPainter {
  const _NoWifiIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final strokeSoft = Paint()
      ..color = const Color(0xFFCFD8E3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final phoneFill = Paint()..color = const Color(0xFFF7F9FC);
    final phoneBorder = Paint()
      ..color = const Color(0xFFC5D0DE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    final wifiPaint = Paint()
      ..color = const Color(0xFFFF5A4E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;

    // Ground line
    canvas.drawLine(
      Offset(cx - 56, size.height - 8),
      Offset(cx + 56, size.height - 8),
      strokeSoft,
    );

    // Phone body
    final phoneRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(cx - 4, size.height * 0.48), width: 64, height: 96),
      const Radius.circular(6),
    );
    canvas.drawRRect(phoneRect, phoneFill);
    canvas.drawRRect(phoneRect, phoneBorder);

    // Inner screen
    final screenRect = Rect.fromCenter(
      center: Offset(cx - 4, size.height * 0.48),
      width: 50,
      height: 76,
    );
    canvas.drawRect(screenRect, Paint()..color = Colors.white);

    // Red Wi-Fi arcs inside phone
    final wifiCenter = Offset(cx - 4, size.height * 0.44);
    for (final r in [10.0, 17.0, 24.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: wifiCenter, radius: r),
        -2.35,
        1.56,
        false,
        wifiPaint,
      );
    }
    canvas.drawCircle(
        wifiCenter, 2.8, Paint()..color = const Color(0xFFFF5A4E));

    // Router body overlapping bottom-right
    final routerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 22, size.height - 38, 66, 30),
      const Radius.circular(6),
    );
    canvas.drawRRect(routerRect, Paint()..color = Colors.white);
    canvas.drawRRect(routerRect, phoneBorder);

    // Router antennas
    canvas.drawLine(
      Offset(cx - 6, size.height - 38),
      Offset(cx - 6, size.height - 56),
      phoneBorder,
    );
    canvas.drawLine(
      Offset(cx + 26, size.height - 38),
      Offset(cx + 26, size.height - 56),
      phoneBorder,
    );

    // Router status lights (red + green)
    canvas.drawCircle(
      Offset(cx - 8, size.height - 23),
      2.5,
      Paint()..color = const Color(0xFFFF5A4E),
    );
    canvas.drawCircle(
      Offset(cx + 2, size.height - 23),
      2.5,
      Paint()..color = const Color(0xFF6BB558),
    );

    // Router vents
    for (var i = 0; i < 3; i++) {
      final x = cx + 22 + i * 6.0;
      canvas.drawLine(
        Offset(x, size.height - 28),
        Offset(x, size.height - 18),
        strokeSoft,
      );
    }

    // Decorative circles/dots
    canvas.drawCircle(Offset(cx - 56, size.height * 0.56), 4, strokeSoft);
    canvas.drawCircle(Offset(cx + 58, size.height * 0.34), 4.5, strokeSoft);
    canvas.drawCircle(Offset(cx - 48, size.height * 0.22), 2,
        Paint()..color = const Color(0xFFCFD8E3));
    canvas.drawCircle(Offset(cx + 46, size.height * 0.16), 2,
        Paint()..color = const Color(0xFFCFD8E3));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}