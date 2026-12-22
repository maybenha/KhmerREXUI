import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

enum AdminReportPeriod { day, week, month, year }

extension AdminReportPeriodX on AdminReportPeriod {
  String get label {
    switch (this) {
      case AdminReportPeriod.day:
        return 'Day';
      case AdminReportPeriod.week:
        return 'Week';
      case AdminReportPeriod.month:
        return 'Month';
      case AdminReportPeriod.year:
        return 'Year';
    }
  }
}

class AdminReportItem {
  final String id;
  final String fileName;
  final AdminReportPeriod period;
  final String periodRangeLabel;
  final DateTime generatedAt;
  final int totalUsers;
  final int activeUsers;
  final int suspendedUsers;
  final int totalCards;
  final int totalTransactions;
  final int pendingFunding;
  final int totalAds;
  final int activeAds;

  const AdminReportItem({
    required this.id,
    required this.fileName,
    required this.period,
    required this.periodRangeLabel,
    required this.generatedAt,
    required this.totalUsers,
    required this.activeUsers,
    required this.suspendedUsers,
    required this.totalCards,
    required this.totalTransactions,
    required this.pendingFunding,
    required this.totalAds,
    required this.activeAds,
  });

  double get activeUserRate =>
      totalUsers > 0 ? (activeUsers / totalUsers) * 100 : 0.0;

  double get suspendedUserRate =>
      totalUsers > 0 ? (suspendedUsers / totalUsers) * 100 : 0.0;

  double get pendingFundingRatio =>
      totalTransactions > 0 ? (pendingFunding / totalTransactions) * 100 : 0.0;

  String toPlainText() {
    return [
      'KHMERREX ADMIN - SYSTEM REPORT (A4)',
      'File: $fileName',
      'Period: ${period.label} ($periodRangeLabel)',
      'Generated: ${DateFormat('dd MMM yyyy, HH:mm').format(generatedAt)}',
      '----------------------------------------',
      'Total Users: $totalUsers',
      'Active Users: $activeUsers',
      'Suspended Users: $suspendedUsers',
      'Total Wallets: $totalCards',
      'Transactions: $totalTransactions',
      'Pending Funding: $pendingFunding',
      'Ads (Active / Total): $activeAds / $totalAds',
    ].join('\n');
  }
}

class AdminDownloadedReportsNotifier extends StateNotifier<List<AdminReportItem>> {
  AdminDownloadedReportsNotifier() : super(const []);

  void addReport(AdminReportItem report) {
    state = [report, ...state];
  }
}

final adminDownloadedReportsProvider =
StateNotifierProvider<AdminDownloadedReportsNotifier, List<AdminReportItem>>(
      (_) => AdminDownloadedReportsNotifier(),
);

class AdminReportDetailScreen extends StatelessWidget {
  final AdminReportItem report;

  const AdminReportDetailScreen({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0.5,
        title: Text(
          report.fileName,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111827),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Share Report',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => Share.share(report.toPlainText()),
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
              child: AdminA4ReportPaper(report: report),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAdminReportPopup(
    BuildContext context,
    AdminReportItem report, {
      bool isDownloadSuccess = false,
    }) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withOpacity(0.65),
    builder: (dialogCtx) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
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
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFD1D5DB), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isDownloadSuccess
                          ? Icons.check_circle_outline
                          : Icons.description_outlined,
                      color: const Color(0xFF111827),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isDownloadSuccess
                                ? 'Download Report Successfully'
                                : report.fileName,
                            style: const TextStyle(
                              color: Color(0xFF111827),
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Admin A4 Report · ${report.period.label} (${report.periodRangeLabel})',
                            style: const TextStyle(
                              color: Color(0xFF6B7280),
                              fontSize: 11.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(dialogCtx),
                      icon: const Icon(Icons.close, color: Color(0xFF374151), size: 20),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: AdminA4ReportPaper(report: report),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                  border: Border(
                    top: BorderSide(color: Color(0xFFD1D5DB), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Share.share(report.toPlainText()),
                        icon: const Icon(Icons.share_outlined, size: 17),
                        label: const Text('Share'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF111827),
                          side: const BorderSide(color: Color(0xFF9CA3AF)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(dialogCtx);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AdminReportDetailScreen(report: report),
                            ),
                          );
                        },
                        icon: const Icon(Icons.open_in_full, size: 17),
                        label: const Text('Full Screen'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1F2937),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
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
}

class AdminA4ReportThumbnail extends StatelessWidget {
  final AdminReportItem report;

  const AdminA4ReportThumbnail({super.key, required this.report});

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
            child: AdminA4ReportPaper(report: report, compact: true),
          ),
        ),
      ),
    );
  }
}

class AdminA4ReportPaper extends StatelessWidget {
  final AdminReportItem report;
  final bool compact;

  const AdminA4ReportPaper({
    super.key,
    required this.report,
    this.compact = false,
  });

  static const Color _ink = Color(0xFF111827);
  static const Color _mutedInk = Color(0xFF4B5563);
  static const Color _border = Color(0xFFD1D5DB);
  static const Color _headerBg = Color(0xFFE5E7EB);
  static const Color _subHeaderBg = Color(0xFFF3F4F6);

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');
    final periodCol = '[ ${report.period.label.toUpperCase()} ]';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border, width: 1),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin System Report (A4)',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '[ KHMERREX ADMINISTRATION ]',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'SYSTEM SHEET',
                    style: TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    report.periodRangeLabel,
                    style: const TextStyle(color: _mutedInk, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          _AdminSheetTable(
            headers: ['USER & ACCOUNT METRICS', periodCol, '[ SHARE ]'],
            rows: [
              _AdminSheetRow.section('USER ACCOUNTS'),
              _AdminSheetRow.data(
                'Total Registered Users',
                '${report.totalUsers}',
                '100.0%',
              ),
              _AdminSheetRow.data(
                'Active Users',
                '${report.activeUsers}',
                '${report.activeUserRate.toStringAsFixed(1)}%',
              ),
              _AdminSheetRow.data(
                'Suspended Accounts',
                '${report.suspendedUsers}',
                '${report.suspendedUserRate.toStringAsFixed(1)}%',
              ),
              _AdminSheetRow.total(
                'TOTAL TRACKED ACCOUNTS',
                '${report.totalUsers}',
                '100.0%',
              ),
            ],
          ),
          const SizedBox(height: 12),

          _AdminSheetTable(
            headers: ['WALLETS, TRANSACTIONS & ADS', periodCol, '[ STATUS ]'],
            rows: [
              _AdminSheetRow.section('PLATFORM ACTIVITY'),
              _AdminSheetRow.data(
                'Total Digital Wallets',
                '${report.totalCards}',
                'Active',
              ),
              _AdminSheetRow.data(
                'Processed Transactions',
                '${report.totalTransactions}',
                'Recorded',
              ),
              _AdminSheetRow.data(
                'Pending Funding Requests',
                '${report.pendingFunding}',
                'Awaiting',
              ),
              _AdminSheetRow.data(
                'Advertisements (Active / Total)',
                '${report.activeAds} / ${report.totalAds}',
                'Published',
              ),
            ],
          ),

          if (!compact) ...[
            const SizedBox(height: 12),
            _AdminSheetTable(
              headers: const ['SYSTEM HEALTH RATIOS', '[ VALUE ]', '[ NOTE ]'],
              rows: [
                _AdminSheetRow.data(
                  'Active User Ratio (Active / Total)',
                  '${report.activeUserRate.toStringAsFixed(1)}%',
                  'Healthy',
                ),
                _AdminSheetRow.data(
                  'Suspension Ratio (Suspended / Total)',
                  '${report.suspendedUserRate.toStringAsFixed(1)}%',
                  'Monitored',
                ),
                _AdminSheetRow.data(
                  'Pending Funding Rate (Pending / Txns)',
                  '${report.pendingFundingRatio.toStringAsFixed(1)}%',
                  'Queue',
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),
          Center(
            child: Text(
              'KhmerREX Admin System Statement · Generated ${dateFmt.format(report.generatedAt)}',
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

class _AdminSheetRow {
  final String col1;
  final String col2;
  final String col3;
  final bool isSection;
  final bool isTotal;

  const _AdminSheetRow({
    required this.col1,
    this.col2 = '',
    this.col3 = '',
    this.isSection = false,
    this.isTotal = false,
  });

  factory _AdminSheetRow.section(String title) =>
      _AdminSheetRow(col1: title, isSection: true);

  factory _AdminSheetRow.data(String c1, String c2, String c3) =>
      _AdminSheetRow(col1: c1, col2: c2, col3: c3);

  factory _AdminSheetRow.total(String c1, String c2, String c3) =>
      _AdminSheetRow(col1: c1, col2: c2, col3: c3, isTotal: true);
}

class _AdminSheetTable extends StatelessWidget {
  final List<String> headers;
  final List<_AdminSheetRow> rows;

  const _AdminSheetTable({required this.headers, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AdminA4ReportPaper._border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AdminA4ReportPaper._headerBg,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    headers[0],
                    style: const TextStyle(
                      color: AdminA4ReportPaper._ink,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    headers[1],
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AdminA4ReportPaper._ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    headers[2],
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AdminA4ReportPaper._ink,
                      fontSize: 10,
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
                    ? AdminA4ReportPaper._headerBg
                    : r.isSection
                    ? AdminA4ReportPaper._subHeaderBg
                    : Colors.white,
                border: const Border(
                  top: BorderSide(color: AdminA4ReportPaper._border, width: 0.7),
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
                        color: AdminA4ReportPaper._ink,
                        fontSize: r.isSection ? 9.5 : 10,
                        fontWeight: (r.isTotal || r.isSection)
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (!r.isSection) ...[
                    Expanded(
                      flex: 2,
                      child: Text(
                        r.col2,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: AdminA4ReportPaper._ink,
                          fontSize: 10,
                          fontWeight: r.isTotal ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        r.col3,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: AdminA4ReportPaper._ink,
                          fontSize: 10,
                          fontWeight: r.isTotal ? FontWeight.w700 : FontWeight.w500,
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