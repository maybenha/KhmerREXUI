import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/localization/translation_provider.dart';
import '../models/analytics_models.dart';
import '../../wallet/providers/wallet_provider.dart';

const double _rptKhrPerUsd = 4000.0;

String _fmtRptMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

double _convertRptMoney(double amount, String fromCurrency, String toCurrency) {
  final from = fromCurrency.toUpperCase();
  final to = toCurrency.toUpperCase();
  if (from == to) return amount;
  if (from == 'KHR' && to == 'USD') return amount / _rptKhrPerUsd;
  if (from == 'USD' && to == 'KHR') return amount * _rptKhrPerUsd;
  return amount;
}

enum _ReportAction { saveImage, shareImage, exportPdf, printPdf }

class _ReportExportHelper {
  static String _baseFileName(FinancialReportItem report) {
    final clean = report.fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
    return clean.isEmpty ? 'KhmerREX_Report' : clean;
  }

  static Future<Uint8List?> capturePaperPng(GlobalKey key) async {
    await WidgetsBinding.instance.endOfFrame;
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final boundary = ctx.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  static Future<Uint8List> buildA4PdfFromPng(Uint8List pngBytes) async {
    final doc = pw.Document();
    final memImage = pw.MemoryImage(pngBytes);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(16),
        build: (_) => pw.Center(
          child: pw.Image(memImage, fit: pw.BoxFit.contain),
        ),
      ),
    );
    return doc.save();
  }

  static Future<File> _writeTempFile(String name, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> runAction(
      BuildContext context, {
        required GlobalKey paperKey,
        required FinancialReportItem report,
        required _ReportAction action,
      }) async {
    try {
      final pngBytes = await capturePaperPng(paperKey);
      if (pngBytes == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: TrText('Could not capture report image. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final baseName = _baseFileName(report);

      switch (action) {
        case _ReportAction.saveImage:
          final hasAccess = await Gal.hasAccess(toAlbum: true);
          if (!hasAccess) {
            await Gal.requestAccess(toAlbum: true);
          }
          final pngFile = await _writeTempFile('$baseName.png', pngBytes);
          await Gal.putImage(pngFile.path, album: 'KhmerREX');
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: TrText('Saved report image to Gallery'),
              backgroundColor: Color(0xFF1B3A1B),
            ),
          );
          break;

        case _ReportAction.shareImage:
          final pngFile = await _writeTempFile('$baseName.png', pngBytes);
          await Share.shareXFiles(
            [XFile(pngFile.path, mimeType: 'image/png', name: '$baseName.png')],
            subject: baseName,
          );
          break;

        case _ReportAction.exportPdf:
          final pdfBytes = await buildA4PdfFromPng(pngBytes);
          final pdfFile = await _writeTempFile('$baseName.pdf', pdfBytes);
          await Share.shareXFiles(
            [
              XFile(pdfFile.path,
                  mimeType: 'application/pdf', name: '$baseName.pdf')
            ],
            subject: '$baseName.pdf',
          );
          break;

        case _ReportAction.printPdf:
          final pdfBytes = await buildA4PdfFromPng(pngBytes);
          await Printing.layoutPdf(
            name: '$baseName.pdf',
            format: PdfPageFormat.a4,
            onLayout: (_) async => pdfBytes,
          );
          break;
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText('Failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

Widget _reportCurrencyPill({
  required String label,
  required bool isActive,
  required VoidCallback onTap,
}) {
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF1F2937) : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isActive ? const Color(0xFF1F2937) : const Color(0xFFD1D5DB),
          width: 1.0,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isActive ? Colors.white : const Color(0xFF4B5563),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

class ReportDetailScreen extends ConsumerStatefulWidget {
  final FinancialReportItem report;
  final String? sourceCurrency;

  const ReportDetailScreen({
    super.key,
    required this.report,
    this.sourceCurrency,
  });

  @override
  ConsumerState<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends ConsumerState<ReportDetailScreen> {
  final GlobalKey _paperKey = GlobalKey();
  bool _processing = false;

  Future<void> _handleAction(_ReportAction action) async {
    if (_processing) return;
    setState(() => _processing = true);
    try {
      await _ReportExportHelper.runAction(
        context,
        paperKey: _paperKey,
        report: widget.report,
        action: action,
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const [];
    final cardCur = (widget.sourceCurrency ??
        (wallets.isNotEmpty ? wallets.first.currency : 'USD'))
        .toUpperCase();
    final viewCurrency =
    (ref.watch(homeDisplayCurrencyProvider) ?? cardCur).toUpperCase();
    String tr(String t) =>
        ref.watch(translatedTextProvider(t)).valueOrNull ?? t;

    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0.5,
        title: Text(
          widget.report.fileName,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111827),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _reportCurrencyPill(
                  label: '\$',
                  isActive: viewCurrency == 'USD',
                  onTap: () => ref
                      .read(homeDisplayCurrencyProvider.notifier)
                      .state = 'USD',
                ),
                const SizedBox(width: 5),
                _reportCurrencyPill(
                  label: 'KHR',
                  isActive: viewCurrency == 'KHR',
                  onTap: () => ref
                      .read(homeDisplayCurrencyProvider.notifier)
                      .state = 'KHR',
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: tr('Share Image'),
            icon: const Icon(Icons.share_outlined),
            onPressed:
            _processing ? null : () => _handleAction(_ReportAction.shareImage),
          ),
        ],
      ),
      body: InteractiveViewer(
        minScale: 0.6,
        maxScale: 3.0,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: RepaintBoundary(
                key: _paperKey,
                child: A4ReportPaper(
                  report: widget.report,
                  sourceCurrency: cardCur,
                  displayCurrency: viewCurrency,
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFD1D5DB), width: 1)),
          ),
          child: _processing
              ? const SizedBox(
            height: 44,
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),
          )
              : Row(
            children: [
              Expanded(
                child: _bottomActionBtn(
                  icon: Icons.image_outlined,
                  label: 'Save PNG',
                  onTap: () => _handleAction(_ReportAction.saveImage),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _bottomActionBtn(
                  icon: Icons.share_outlined,
                  label: 'Share PNG',
                  onTap: () => _handleAction(_ReportAction.shareImage),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _bottomActionBtn(
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'Export PDF',
                  onTap: () => _handleAction(_ReportAction.exportPdf),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _bottomActionBtn(
                  icon: Icons.print_outlined,
                  label: 'Print',
                  filled: true,
                  onTap: () => _handleAction(_ReportAction.printPdf),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomActionBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    const dark = Color(0xFF1F2937);
    if (filled) {
      return FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: dark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: TrText(
                label,
                maxLines: 1,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }

    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: dark,
        side: const BorderSide(color: Color(0xFF9CA3AF)),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: TrText(
              label,
              maxLines: 1,
              style:
              const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showReportPaperPopup(
    BuildContext context,
    FinancialReportItem report, {
      bool isDownloadSuccess = false,
      String sourceCurrency = 'USD',
    }) {
  final paperKey = GlobalKey();
  bool busy = false;

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withOpacity(0.65),
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> runPopupAction(_ReportAction action) async {
            if (busy) return;
            setDialogState(() => busy = true);
            try {
              await _ReportExportHelper.runAction(
                dialogCtx,
                paperKey: paperKey,
                report: report,
                action: action,
              );
            } finally {
              if (dialogCtx.mounted) {
                setDialogState(() => busy = false);
              }
            }
          }

          return Consumer(
            builder: (ctx, ref, _) {
              String tr(String t) =>
                  ref.watch(translatedTextProvider(t)).valueOrNull ?? t;

              final wallets =
                  ref.watch(walletsProvider).valueOrNull ?? const [];
              final cardCur = (wallets.isNotEmpty
                  ? wallets.first.currency
                  : sourceCurrency)
                  .toUpperCase();
              final viewCurrency =
              (ref.watch(homeDisplayCurrencyProvider) ?? cardCur)
                  .toUpperCase();

              return Dialog(
                backgroundColor: Colors.transparent,
                insetPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // POPUP HEADER
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16)),
                          border: Border(
                            bottom:
                            BorderSide(color: Color(0xFFD1D5DB), width: 1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isDownloadSuccess
                                  ? Icons.check_circle_outline
                                  : Icons.description_outlined,
                              color: const Color(0xFF111827),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isDownloadSuccess
                                        ? tr('Download Report Successfully')
                                        : report.fileName,
                                    style: const TextStyle(
                                      color: Color(0xFF111827),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'A4 ${tr('Report')} · ${tr(report.period.label)} (${report.periodRangeLabel})',
                                    style: const TextStyle(
                                      color: Color(0xFF6B7280),
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            _reportCurrencyPill(
                              label: '\$',
                              isActive: viewCurrency == 'USD',
                              onTap: () => ref
                                  .read(homeDisplayCurrencyProvider.notifier)
                                  .state = 'USD',
                            ),
                            const SizedBox(width: 4),
                            _reportCurrencyPill(
                              label: 'KHR',
                              isActive: viewCurrency == 'KHR',
                              onTap: () => ref
                                  .read(homeDisplayCurrencyProvider.notifier)
                                  .state = 'KHR',
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(dialogCtx),
                              icon: const Icon(Icons.close,
                                  color: Color(0xFF374151), size: 20),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),

                      // SCROLLABLE A4 PAPER AREA
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(12),
                          child: RepaintBoundary(
                            key: paperKey,
                            child: A4ReportPaper(
                              report: report,
                              sourceCurrency: cardCur,
                              displayCurrency: viewCurrency,
                            ),
                          ),
                        ),
                      ),

                      // POPUP FOOTER BUTTONS (Image, PDF, Print, Full Screen)
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(16)),
                          border: Border(
                            top:
                            BorderSide(color: Color(0xFFD1D5DB), width: 1),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () => runPopupAction(
                                        _ReportAction.saveImage),
                                    icon: const Icon(Icons.image_outlined,
                                        size: 16),
                                    label: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: TrText('Save PNG', maxLines: 1),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF111827),
                                      side: const BorderSide(
                                          color: Color(0xFF9CA3AF)),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10, horizontal: 8),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () => runPopupAction(
                                        _ReportAction.shareImage),
                                    icon: const Icon(Icons.share_outlined,
                                        size: 16),
                                    label: const Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child:
                                        TrText('Share PNG', maxLines: 1),
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF111827),
                                      side: const BorderSide(
                                          color: Color(0xFF9CA3AF)),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10, horizontal: 8),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () => runPopupAction(
                                        _ReportAction.exportPdf),
                                    icon: const Icon(
                                        Icons.picture_as_pdf_outlined,
                                        size: 16),
                                    label: const Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: TrText('PDF', maxLines: 1),
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF111827),
                                      side: const BorderSide(
                                          color: Color(0xFF9CA3AF)),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10, horizontal: 6),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () => runPopupAction(
                                        _ReportAction.printPdf),
                                    icon: const Icon(Icons.print_outlined,
                                        size: 16),
                                    label: const Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: TrText('Print', maxLines: 1),
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF111827),
                                      side: const BorderSide(
                                          color: Color(0xFF9CA3AF)),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10, horizontal: 6),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () {
                                      Navigator.pop(dialogCtx);
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ReportDetailScreen(
                                                report: report,
                                                sourceCurrency: cardCur,
                                              ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.open_in_full,
                                        size: 16),
                                    label: const Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child:
                                        TrText('Full Screen', maxLines: 1),
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF1F2937),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10, horizontal: 6),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    },
  );
}

class A4ReportThumbnail extends StatelessWidget {
  final FinancialReportItem report;
  final String sourceCurrency;
  final String displayCurrency;

  const A4ReportThumbnail({
    super.key,
    required this.report,
    this.sourceCurrency = 'USD',
    this.displayCurrency = 'USD',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 76,
      color: const Color(0xFFF3F4F6),
      padding: const EdgeInsets.all(4),
      child: ClipRect(
        child: FittedBox(
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 520,
            child: A4ReportPaper(
              report: report,
              compact: true,
              sourceCurrency: sourceCurrency,
              displayCurrency: displayCurrency,
            ),
          ),
        ),
      ),
    );
  }
}

class A4ReportPaper extends ConsumerWidget {
  final FinancialReportItem report;
  final bool compact;
  final String sourceCurrency;
  final String displayCurrency;

  const A4ReportPaper({
    super.key,
    required this.report,
    this.compact = false,
    this.sourceCurrency = 'USD',
    this.displayCurrency = 'USD',
  });

  static const Color _ink = Color(0xFF111827);
  static const Color _mutedInk = Color(0xFF4B5563);
  static const Color _border = Color(0xFFD1D5DB);
  static const Color _headerBg = Color(0xFFE5E7EB);
  static const Color _subHeaderBg = Color(0xFFF3F4F6);

  String _m(double v) => _fmtRptMoney(
    _convertRptMoney(v, sourceCurrency, displayCurrency),
    displayCurrency,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String tr(String t) =>
        ref.watch(translatedTextProvider(t)).valueOrNull ?? t;
    final dateLocale =
    ref.watch(localeProvider).languageCode == 'km' ? 'km' : 'en_US';
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm', dateLocale);

    final periodHeader = '[ ${tr(report.period.label).toUpperCase()} ]';
    final overallHeader = '[ ${tr('OVERALL')} ]';
    final amountHeader = '[ ${tr('AMOUNT')} ]';
    final shareHeader = '[ ${tr('SHARE')} ]';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD1D5DB), width: 1),
        boxShadow: compact
            ? null
            : [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // TOP PAPER HEADER
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TrText(
                      'Financial Statement (A4)',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '[ KHMERREX PERSONAL FINANCE ]',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TrText(
                        'BALANCE SHEET',
                        maxLines: 1,
                        style: TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    Text(
                      report.periodRangeLabel,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: _mutedInk,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // TABLE 1: ASSETS & ALLOCATIONS
          _SheetTable(
            headers: [
              tr('ASSETS & ALLOCATIONS'),
              periodHeader,
              overallHeader,
            ],
            rows: [
              _SheetRow.section(tr('CURRENT LIQUIDITY')),
              _SheetRow.data(
                '${tr('Main Card')} (${tr(report.cardName)})',
                _m(report.cardBalance),
                _m(report.cardBalance),
              ),
              _SheetRow.data(
                tr('Saving Goals Funded'),
                _m(report.goalsFunded),
                _m(report.goalsFunded),
              ),
              _SheetRow.data(
                tr('Budgets Allocated'),
                _m(report.budgetsAllocated),
                _m(report.budgetsAllocated),
              ),
              _SheetRow.total(
                tr('TOTAL LIQUIDITY & ALLOCATED'),
                _m(report.totalLiquidity),
                _m(report.totalLiquidity),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // TABLE 2: CASHFLOW SUMMARY
          _SheetTable(
            headers: [
              tr('CASHFLOW SUMMARY'),
              periodHeader,
              overallHeader,
            ],
            rows: [
              _SheetRow.section(tr('INCOME & EXPENSES')),
              _SheetRow.data(
                tr('Total Income'),
                _m(report.periodIncome),
                _m(report.overallIncome),
              ),
              _SheetRow.data(
                tr('Total Expenses'),
                _m(report.periodExpense),
                _m(report.overallExpense),
              ),
              _SheetRow.data(
                tr('Transactions Recorded'),
                '${report.periodTxnCount}',
                '${report.overallTxnCount}',
              ),
              _SheetRow.total(
                tr('NET CASHFLOW'),
                _m(report.periodNet),
                _m(report.overallNet),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // TABLE 3: COMMON FINANCIAL RATIOS
          _SheetTable(
            headers: [
              tr('COMMON FINANCIAL RATIO'),
              periodHeader,
              overallHeader,
            ],
            rows: [
              _SheetRow.data(
                tr('Expense-to-Income Ratio (Expenses / Income)'),
                '${(report.expenseRatio * 100).toStringAsFixed(1)}%',
                '${(report.overallExpenseRatio * 100).toStringAsFixed(1)}%',
              ),
              _SheetRow.data(
                tr('Savings Retention Rate (Net / Income)'),
                '${(report.savingsRate * 100).toStringAsFixed(1)}%',
                '${(report.overallSavingsRate * 100).toStringAsFixed(1)}%',
              ),
              _SheetRow.data(
                tr('Working Capital (Net Cashflow)'),
                _m(report.periodNet),
                _m(report.overallNet),
              ),
            ],
          ),

          if (!compact) ...[
            const SizedBox(height: 12),

            // TABLE 4: EXPENSE BREAKDOWN
            _SheetTable(
              headers: [
                tr('EXPENSE BY CATEGORY'),
                amountHeader,
                shareHeader,
              ],
              rows: report.expenseCategories.isEmpty
                  ? [
                _SheetRow.data(
                    tr('No expenses in this period'), _m(0), '0.0%')
              ]
                  : [
                for (final c in report.expenseCategories)
                  _SheetRow.data(
                    tr(c.category),
                    _m(c.amount),
                    '${c.percentage.toStringAsFixed(1)}%',
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // TABLE 5: INCOME BREAKDOWN
            _SheetTable(
              headers: [
                tr('INCOME BY CATEGORY'),
                amountHeader,
                shareHeader,
              ],
              rows: report.incomeCategories.isEmpty
                  ? [
                _SheetRow.data(
                    tr('No income in this period'), _m(0), '0.0%')
              ]
                  : [
                for (final c in report.incomeCategories)
                  _SheetRow.data(
                    tr(c.category),
                    _m(c.amount),
                    '${c.percentage.toStringAsFixed(1)}%',
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // TABLE 6: PERIOD TRANSACTIONS
            _SheetTable(
              headers: [
                tr('PERIOD TRANSACTIONS'),
                '[ ${tr('TYPE')} ]',
                amountHeader,
              ],
              rows: report.transactions.isEmpty
                  ? [
                _SheetRow.data(
                    tr('No transactions recorded in this period'),
                    '—',
                    _m(0))
              ]
                  : [
                for (final t in report.transactions.take(15))
                  _SheetRow.data(
                    '${DateFormat('dd MMM', dateLocale).format(t.date)} · ${tr(t.title)}',
                    tr(t.type),
                    '${t.isIncome ? '+' : '-'}${_m(t.amount)}',
                  ),
              ],
            ),
          ],

          const SizedBox(height: 14),
          Center(
            child: Text(
              'KhmerREX ${tr('Financial Statement')} · ${tr('Generated')} ${dateFmt.format(report.generatedAt)} ($displayCurrency)',
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 9.5,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetRow {
  final String col1;
  final String col2;
  final String col3;
  final bool isSection;
  final bool isTotal;

  const _SheetRow({
    required this.col1,
    this.col2 = '',
    this.col3 = '',
    this.isSection = false,
    this.isTotal = false,
  });

  factory _SheetRow.section(String title) =>
      _SheetRow(col1: title, isSection: true);

  factory _SheetRow.data(String c1, String c2, String c3) =>
      _SheetRow(col1: c1, col2: c2, col3: c3);

  factory _SheetRow.total(String c1, String c2, String c3) =>
      _SheetRow(col1: c1, col2: c2, col3: c3, isTotal: true);
}

class _SheetTable extends StatelessWidget {
  final List<String> headers;
  final List<_SheetRow> rows;

  const _SheetTable({required this.headers, required this.rows});

  Widget _rightCell(String text, TextStyle style) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.right,
        style: style,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: A4ReportPaper._border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: A4ReportPaper._headerBg,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    headers[0],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: A4ReportPaper._ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 3,
                  child: _rightCell(
                    headers[1],
                    const TextStyle(
                      color: A4ReportPaper._ink,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 3,
                  child: _rightCell(
                    headers[2],
                    const TextStyle(
                      color: A4ReportPaper._ink,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              decoration: BoxDecoration(
                color: r.isTotal
                    ? A4ReportPaper._headerBg
                    : r.isSection
                    ? A4ReportPaper._subHeaderBg
                    : Colors.white,
                border: const Border(
                  top: BorderSide(color: A4ReportPaper._border, width: 0.7),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      r.col1,
                      style: TextStyle(
                        color: A4ReportPaper._ink,
                        fontSize: r.isSection ? 9.5 : 10,
                        fontWeight: (r.isTotal || r.isSection)
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!r.isSection) ...[
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: _rightCell(
                        r.col2,
                        TextStyle(
                          color: A4ReportPaper._ink,
                          fontSize: 10,
                          fontWeight:
                          r.isTotal ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: _rightCell(
                        r.col3,
                        TextStyle(
                          color: A4ReportPaper._ink,
                          fontSize: 10,
                          fontWeight:
                          r.isTotal ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}