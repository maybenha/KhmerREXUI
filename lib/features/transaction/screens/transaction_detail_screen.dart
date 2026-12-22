import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/localization/translation_provider.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_providers.dart';
import '../../wallet/providers/wallet_provider.dart';

class TransactionDetailScreen extends ConsumerStatefulWidget {
  final int transactionId;
  const TransactionDetailScreen({super.key, required this.transactionId});

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  // Brand Colors
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _accentGold = const Color(0xFFD4AF37);

  final GlobalKey _receiptKey = GlobalKey();
  bool _isSaving = false;
  bool _isSharing = false;

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  String get _dateLocale =>
      ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';

  Future<Uint8List?> _captureReceiptPngBytes() async {
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _receiptKey.currentContext?.findRenderObject()
      as RenderRepaintBoundary?;
      if (boundary == null) return null;

      // High-resolution lossless PNG capture of just the receipt card
      final image = await boundary.toImage(pixelRatio: 4.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();

      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveReceiptToGallery(TransactionItem t) async {
    if (_isSaving || _isSharing) return;
    setState(() => _isSaving = true);

    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
              TrText('Gallery permission is required to save receipt'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }

      final pngBytes = await _captureReceiptPngBytes();
      if (pngBytes == null) {
        throw Exception('Could not render receipt image');
      }

      final safeRef = t.reference.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      await Gal.putImageBytes(
        pngBytes,
        name: 'KhmerREX_Receipt_$safeRef',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const TrText('Receipt saved to gallery'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkGreen,
        ),
      );
    } on GalException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText('Save failed: ${e.type.message}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText('Save failed: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _shareReceiptImage(
      TransactionItem t,
      NumberFormat fmt,
      ) async {
    if (_isSaving || _isSharing) return;
    setState(() => _isSharing = true);

    try {
      final pngBytes = await _captureReceiptPngBytes();
      if (pngBytes == null) {
        throw Exception('Could not render receipt image');
      }

      final tempDir = await getTemporaryDirectory();
      final safeRef = t.reference.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${tempDir.path}/KhmerREX_Receipt_$safeRef.png');
      await file.writeAsBytes(pngBytes, flush: true);

      final lang = ref.read(localeProvider).languageCode;
      final svc = ref.read(autoTranslateServiceProvider);
      Future<String> tAsync(String s) => svc.translate(s, lang);

      final text = [
        'KhmerREX ${await tAsync('Receipt')}',
        '${await tAsync('Ref')}: ${t.reference}',
        '${await tAsync('Type')}: ${await tAsync(t.type)}',
        '${await tAsync('Amount')}: ${fmt.format(t.amount)} ${t.currency}',
        if (t.description != null)
          '${await tAsync('Description')}: ${await tAsync(t.description!)}',
        '${await tAsync('Date')}: ${DateFormat('dd MMM yyyy HH:mm', lang == 'km' ? 'km' : 'en_US').format(t.txnDate)}',
        '${await tAsync('Status')}: ${await tAsync(t.status)}',
      ].join('\n');

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: text,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText('Share failed: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(transactionsProvider);

    return Scaffold(
      backgroundColor: _darkGreen,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const TrText(
          'Receipt',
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
          // BACKGROUND IMAGE
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: _darkGreen),
          ),
          // GRADIENT OVERLAY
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
            child: async.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              error: (e, _) => Center(
                child: Text(
                  '${_tr('Failed')}: $e',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (items) {
                final t = items
                    .where((x) => x.id == widget.transactionId)
                    .firstOrNull;
                if (t == null) {
                  return const Center(
                    child: TrText(
                      'Transaction not found',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }
                return _buildContent(context, ref, t);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, TransactionItem t) {
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const [];
    String? walletName(int? id) =>
        wallets.where((w) => w.id == id).firstOrNull?.name;
    final fmt = NumberFormat.currency(symbol: '', decimalDigits: 2);

    Color typeColor;
    Color badgeBgColor;
    IconData typeIcon;
    if (t.isIncome) {
      typeColor = const Color(0xFF2E7D32);
      badgeBgColor = const Color(0xFF2E7D32);
      typeIcon = Icons.arrow_downward_rounded;
    } else if (t.isTransfer) {
      typeColor = const Color(0xFF0B5C7A);
      badgeBgColor = const Color(0xFF0B5C7A);
      typeIcon = Icons.swap_horiz_rounded;
    } else {
      typeColor = const Color(0xFFC62828);
      badgeBgColor = _darkGreen;
      typeIcon = Icons.arrow_upward_rounded;
    }

    final currencySymbol = t.currency == 'USD' ? '\$' : t.currency;
    final formattedAmount = '${fmt.format(t.amount)} $currencySymbol';
    final signedAmount =
        '${t.isExpense ? "-" : "+"}${fmt.format(t.amount)} ${t.currency}';

    void copyReference() {
      Clipboard.setData(ClipboardData(text: t.reference));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_tr('Copied reference')}: ${t.reference}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkGreen,
        ),
      );
    }

    final headlineTitle = t.recipientName ??
        t.description ??
        walletName(t.destinationCardId) ??
        walletName(t.sourceCardId) ??
        'KhmerREX';

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
            child: Column(
              children: [
                // SCREEN BRAND HEADER (Not included in captured receipt card)
                _buildBrandHeader(),
                const SizedBox(height: 12),

                // CAPTURE ONLY THIS RECEIPT CARD
                RepaintBoundary(
                  key: _receiptKey,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 10),
                    child: Stack(
                      alignment: Alignment.topCenter,
                      clipBehavior: Clip.none,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 38),
                          child: _TicketReceiptCard(
                            topSection: Column(
                              children: [
                                // Compact brand row inside card so exported card is branded
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(5),
                                      child: Image.asset(
                                        'assets/images/logo.png',
                                        width: 18,
                                        height: 18,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => Icon(
                                          Icons.eco_rounded,
                                          size: 16,
                                          color: _darkGreen,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'KhmerREX',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _darkGreen.withOpacity(0.85),
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                TrText(
                                  _formatStatusHeading(t.status),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1A222C),
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Summary Gray Box
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F6F8),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 58,
                                        height: 58,
                                        decoration: BoxDecoration(
                                          color: badgeBgColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: badgeBgColor
                                                  .withOpacity(0.25),
                                              blurRadius: 8,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          typeIcon,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            TrText(
                                              t.category ??
                                                  '${t.type} Transaction',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xFF5A6577),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            if (t.recipientName != null ||
                                                headlineTitle == 'KhmerREX')
                                              Text(
                                                headlineTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF1A222C),
                                                ),
                                              )
                                            else
                                              TrText(
                                                headlineTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF1A222C),
                                                ),
                                              ),
                                            const SizedBox(height: 4),
                                            Text(
                                              formattedAmount,
                                              style: TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                color: typeColor,
                                                letterSpacing: -0.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            bottomSection: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.bottomCenter,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(bottom: 18),
                                  padding: const EdgeInsets.fromLTRB(
                                      16, 16, 16, 26),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F6F8),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    children: [
                                      _detailRow(
                                        'Reference',
                                        t.reference,
                                        translateValue: false,
                                        trailing: InkWell(
                                          onTap: copyReference,
                                          borderRadius:
                                          BorderRadius.circular(8),
                                          child: Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Icon(
                                              Icons.copy_rounded,
                                              size: 18,
                                              color:
                                              _darkGreen.withOpacity(0.75),
                                            ),
                                          ),
                                        ),
                                      ),
                                      _detailRow(
                                        'Date & Time',
                                        DateFormat('dd MMM yyyy | hh:mm a',
                                            _dateLocale)
                                            .format(t.txnDate),
                                        translateValue: false,
                                      ),
                                      _detailRow('Status', t.status),

                                      _innerDashedDivider(),

                                      if (t.sourceCardId != null)
                                        _detailRow(
                                          'From Account',
                                          walletName(t.sourceCardId) ?? '-',
                                        ),
                                      _detailRow('Type', t.type),
                                      if (t.category != null)
                                        _detailRow('Category', t.category!),
                                      _detailRow(
                                        'Amount',
                                        signedAmount,
                                        valueColor: typeColor,
                                        boldValue: true,
                                        translateValue: false,
                                      ),

                                      if (t.destinationCardId != null ||
                                          t.recipientName != null ||
                                          t.recipientPhone != null ||
                                          t.description != null) ...[
                                        _innerDashedDivider(),
                                        if (t.destinationCardId != null)
                                          _detailRow(
                                            'To Account',
                                            walletName(t.destinationCardId) ??
                                                '-',
                                          ),
                                        if (t.recipientName != null)
                                          _detailRow(
                                            'Recipient',
                                            t.recipientName!,
                                            translateValue: false,
                                          ),
                                        if (t.recipientPhone != null)
                                          _detailRow(
                                            'Phone',
                                            t.recipientPhone!,
                                            translateValue: false,
                                          ),
                                        if (t.description != null)
                                          _detailRow(
                                              'Description', t.description!),
                                      ],
                                    ],
                                  ),
                                ),

                                Positioned(
                                  bottom: 0,
                                  child: Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.favorite_border_rounded,
                                      color: _accentGold,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // OVERLAPPING TOP CIRCULAR EMBLEM
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: _darkGreen,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.20),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            t.isIncome
                                ? Icons.verified_rounded
                                : t.isTransfer
                                ? Icons.swap_horiz_rounded
                                : Icons.receipt_long_rounded,
                            color: _accentGold,
                            size: 34,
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

        // FROSTED BOTTOM ACTION BAR
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                    _FrostedActionButton(
                      icon: Icons.home_rounded,
                      label: 'Done',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    _FrostedActionButton(
                      icon: Icons.download_rounded,
                      label: 'Save',
                      isLoading: _isSaving,
                      onTap: () => _saveReceiptToGallery(t),
                    ),
                    _FrostedActionButton(
                      icon: Icons.share_rounded,
                      label: 'Share',
                      isLoading: _isSharing,
                      onTap: () => _shareReceiptImage(t, fmt),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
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
            width: 44,
            height: 44,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.eco_rounded, color: _accentGold, size: 26),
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
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                height: 1.1,
              ),
            ),
            TrText(
              'TRANSACTION RECEIPT',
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

  String _formatStatusHeading(String status) {
    final s = status.trim().toLowerCase();
    if (s == 'completed' || s == 'success' || s == 'succeeded') {
      return 'Success';
    }
    if (status.isEmpty) return 'Receipt';
    return status[0].toUpperCase() + status.substring(1);
  }

  Widget _detailRow(
      String label,
      String value, {
        Color? valueColor,
        bool boldValue = false,
        bool translateValue = true,
        Widget? trailing,
      }) {
    final valueStyle = TextStyle(
      color: valueColor ?? const Color(0xFF1F2937),
      fontSize: 13.5,
      fontWeight: boldValue ? FontWeight.w700 : FontWeight.w500,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: TrText(
              label,
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Text(
            ':  ',
            style: TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: translateValue
                ? TrText(value, style: valueStyle)
                : Text(value, style: valueStyle),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _innerDashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: CustomPaint(
        size: const Size(double.infinity, 1),
        painter: _DashedLinePainter(
          color: const Color(0xFFD1D5DB),
          dashWidth: 5,
          dashSpace: 4,
        ),
      ),
    );
  }
}

class _TicketReceiptCard extends StatefulWidget {
  final Widget topSection;
  final Widget bottomSection;

  const _TicketReceiptCard({
    required this.topSection,
    required this.bottomSection,
  });

  @override
  State<_TicketReceiptCard> createState() => _TicketReceiptCardState();
}

class _TicketReceiptCardState extends State<_TicketReceiptCard> {
  final GlobalKey _cardKey = GlobalKey();
  final GlobalKey _dividerKey = GlobalKey();
  double _notchY = 220.0;

  @override
  void initState() {
    super.initState();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant _TicketReceiptCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleMeasure();
  }

  void _scheduleMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cardBox = _cardKey.currentContext?.findRenderObject() as RenderBox?;
      final divBox =
      _dividerKey.currentContext?.findRenderObject() as RenderBox?;
      if (cardBox != null &&
          divBox != null &&
          cardBox.hasSize &&
          divBox.hasSize) {
        final offset = divBox.localToGlobal(Offset.zero, ancestor: cardBox);
        final centerY = offset.dy + divBox.size.height / 2;
        if ((centerY - _notchY).abs() > 0.5) {
          setState(() => _notchY = centerY);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final clipper = _TicketClipper(notchY: _notchY);

    return NotificationListener<SizeChangedLayoutNotification>(
      onNotification: (_) {
        _scheduleMeasure();
        return false;
      },
      child: CustomPaint(
        painter: _TicketShadowAndBorderPainter(clipper: clipper),
        child: ClipPath(
          key: _cardKey,
          clipper: clipper,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(18, 46, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizeChangedLayoutNotifier(child: widget.topSection),
                Padding(
                  key: _dividerKey,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: CustomPaint(
                    size: const Size(double.infinity, 1.5),
                    painter: _DashedLinePainter(
                      color: const Color(0xFFD1D5DB),
                      dashWidth: 6,
                      dashSpace: 5,
                      strokeWidth: 1.5,
                    ),
                  ),
                ),
                widget.bottomSection,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketClipper extends CustomClipper<Path> {
  final double notchY;
  final double topRadius = 22.0;
  final double notchRadius = 12.0;
  final double scallopRadius = 7.0;

  _TicketClipper({required this.notchY});

  @override
  Path getClip(Size size) {
    final path = Path();
    final safeNotchY = notchY.clamp(
      topRadius + notchRadius + 4,
      size.height - notchRadius - 20,
    );

    path.moveTo(0, topRadius);
    path.quadraticBezierTo(0, 0, topRadius, 0);

    path.lineTo(size.width - topRadius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, topRadius);

    path.lineTo(size.width, safeNotchY - notchRadius);
    path.arcToPoint(
      Offset(size.width, safeNotchY + notchRadius),
      radius: Radius.circular(notchRadius),
      clockwise: false,
    );

    path.lineTo(size.width, size.height);

    const sideMargin = 14.0;
    final usableWidth = size.width - (sideMargin * 2);
    const minGap = 10.0;
    final count =
    (usableWidth / (scallopRadius * 2 + minGap)).floor().clamp(4, 20);
    final step = usableWidth / count;

    for (int i = count - 1; i >= 0; i--) {
      final centerX = sideMargin + step * i + step / 2;
      final rightX = centerX + scallopRadius;
      final leftX = centerX - scallopRadius;
      path.lineTo(rightX, size.height);
      path.arcToPoint(
        Offset(leftX, size.height),
        radius: Radius.circular(scallopRadius),
        clockwise: false,
      );
    }

    path.lineTo(0, size.height);

    path.lineTo(0, safeNotchY + notchRadius);
    path.arcToPoint(
      Offset(0, safeNotchY - notchRadius),
      radius: Radius.circular(notchRadius),
      clockwise: false,
    );

    path.lineTo(0, topRadius);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _TicketClipper oldClipper) =>
      oldClipper.notchY != notchY;
}

class _TicketShadowAndBorderPainter extends CustomPainter {
  final CustomClipper<Path> clipper;
  _TicketShadowAndBorderPainter({required this.clipper});

  @override
  void paint(Canvas canvas, Size size) {
    final path = clipper.getClip(size);
    canvas.drawShadow(path, Colors.black.withOpacity(0.28), 10, true);

    final borderPaint = Paint()
      ..color = Colors.black.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _TicketShadowAndBorderPainter oldDelegate) =>
      true;
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double dashSpace;
  final double strokeWidth;

  _DashedLinePainter({
    required this.color,
    this.dashWidth = 5,
    this.dashSpace = 4,
    this.strokeWidth = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth;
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
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) => false;
}

class _FrostedActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLoading;

  const _FrostedActionButton({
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
            TrText(
              label,
              maxLines: 1,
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