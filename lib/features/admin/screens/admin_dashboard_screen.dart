import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/api/api_client.dart';
import '../../../core/widget/no_internet_view.dart';
import '../../ads/providers/ad_provider.dart';
import 'admin_report_screen.dart';

final adminStatsProvider = FutureProvider((ref) async {
  final api = await ref.watch(apiClientProvider.future);
  final res = await api.get('/api/admin/dashboard');
  return res.data['stats'] as Map<String, dynamic>;
});

class AdminDashboardScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onSelectTab;

  const AdminDashboardScreen({super.key, this.onSelectTab});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF284324);

  AdminReportPeriod _selectedDownloadPeriod = AdminReportPeriod.month;
  AdminReportPeriod? _historyFilter;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminStatsProvider);
    final downloadedReports = ref.watch(adminDownloadedReportsProvider);
    final bottomSpace =
    math.max(110.0, MediaQuery.of(context).padding.bottom + 24.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. BACKGROUND IMAGE
        Image.asset(
          'assets/images/farm_background.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(color: _darkGreen),
        ),

        // 2. OVERLAY
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _darkGreen.withOpacity(0.85),
                _darkGreen.withOpacity(0.60),
                _darkGreen.withOpacity(0.40),
              ],
            ),
          ),
        ),

        // 3. FOREGROUND CONTENT
        async.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          error: (e, _) => isNetworkError(e)
              ? NoInternetView(
            onRetry: () => ref.invalidate(adminStatsProvider),
          )
              : Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Failed to load: ${friendlyErrorMessage(e)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref.invalidate(adminStatsProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (stats) {
            return SafeArea(
              bottom: false,
              child: RefreshIndicator(
                color: _darkGreen,
                onRefresh: () async {
                  ref.invalidate(adminStatsProvider);
                  await ref.read(adminStatsProvider.future);
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(20, 16, 20, bottomSpace),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Overview',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap any card to open its management page',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // RESPONSIVE CLICKABLE GRID
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final crossAxisCount = width >= 900
                              ? 3
                              : width >= 560
                              ? 3
                              : width < 300
                              ? 1
                              : 2;

                          final cards = [
                            (
                            title: 'Total Users',
                            value: '${stats['totalUsers'] ?? 0}',
                            description: 'Registered accounts',
                            icon: Icons.people_alt_rounded,
                            targetTab: 1, // Users page
                            ),
                            (
                            title: 'Active Users',
                            value: '${stats['activeUsers'] ?? 0}',
                            description: 'Currently active',
                            icon: Icons.check_circle_outline,
                            targetTab: 1, // Users page
                            ),
                            (
                            title: 'Suspended',
                            value: '${stats['suspendedUsers'] ?? 0}',
                            description: 'Blocked accounts',
                            icon: Icons.block,
                            targetTab: 1, // Users page
                            ),
                            (
                            title: 'Total Wallets',
                            value: '${stats['totalCards'] ?? 0}',
                            description: 'Active digital cards',
                            icon: Icons.account_balance_wallet_outlined,
                            targetTab: 1, // Users page
                            ),
                            (
                            title: 'Transactions',
                            value: '${stats['totalTransactions'] ?? 0}',
                            description: 'View system logs',
                            icon: Icons.swap_horiz_rounded,
                            targetTab: 3, // Logs page
                            ),
                            (
                            title: 'Pending Funding',
                            value: '${stats['pendingFunding'] ?? 0}',
                            description: 'Awaiting approval',
                            icon: Icons.hourglass_bottom_rounded,
                            targetTab: 3, // Logs page
                            ),
                          ];

                          const spacing = 14.0;
                          final textScale = MediaQuery.textScalerOf(context)
                              .scale(1.0)
                              .clamp(1.0, 1.4);
                          final cardHeight = 152.0 * textScale;

                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: spacing,
                              mainAxisSpacing: spacing,
                              mainAxisExtent: cardHeight,
                            ),
                            itemCount: cards.length,
                            itemBuilder: (context, index) {
                              final item = cards[index];
                              return _buildPremiumGlassCard(
                                title: item.title,
                                value: item.value,
                                description: item.description,
                                icon: item.icon,
                                onTap: () => widget.onSelectTab?.call(item.targetTab),
                              );
                            },
                          );
                        },
                      ),

                      const SizedBox(height: 20),

                      // DOWNLOAD REPORT SECTION (A4)
                      _buildDownloadReportCard(stats),
                      const SizedBox(height: 20),

                      // DOWNLOADED REPORTS CONTAINER (GRADIENT + WHITE STROKE)
                      _buildDownloadedReportsListCard(downloadedReports),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDownloadReportCard(Map<String, dynamic> stats) {
    return _buildGradientContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Download System Report (A4)',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Export system metrics as an A4 financial sheet by Day, Week, Month, or Year.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (int i = 0; i < AdminReportPeriod.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(
                          () => _selectedDownloadPeriod = AdminReportPeriod.values[i],
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _selectedDownloadPeriod ==
                            AdminReportPeriod.values[i]
                            ? _buttonGreen
                            : Colors.black.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _selectedDownloadPeriod ==
                              AdminReportPeriod.values[i]
                              ? Colors.white
                              : Colors.white.withOpacity(0.35),
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        AdminReportPeriod.values[i].label,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: _selectedDownloadPeriod ==
                              AdminReportPeriod.values[i]
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () =>
                  _handleDownloadReport(stats, _selectedDownloadPeriod),
              icon: const Icon(Icons.download_rounded, color: Colors.white),
              label: Text(
                'Download ${_selectedDownloadPeriod.label} Report',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _buttonGreen,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                side: const BorderSide(color: Colors.white, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadedReportsListCard(List<AdminReportItem> allReports) {
    final filtered = _historyFilter == null
        ? allReports
        : allReports.where((r) => r.period == _historyFilter).toList();

    return _buildGradientContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Downloaded Reports',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: Text(
                  '${filtered.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _historyFilterChip(label: 'All', value: null),
                const SizedBox(width: 8),
                for (final p in AdminReportPeriod.values) ...[
                  _historyFilterChip(label: p.label, value: p),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 38,
                    color: Colors.white.withOpacity(0.45),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No downloaded system reports yet.\nSelect Day, Week, Month, or Year above and tap Download.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (int i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildReportListTile(filtered[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _historyFilterChip({
    required String label,
    required AdminReportPeriod? value,
  }) {
    final isSelected = _historyFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _historyFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? _buttonGreen : Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white.withOpacity(0.35),
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildReportListTile(AdminReportItem report) {
    return GestureDetector(
      onTap: () => showAdminReportPopup(context, report, isDownloadSuccess: false),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDADCE0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF1F2937),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${report.period.label} A4 · ${DateFormat('dd MMM yyyy, HH:mm').format(report.generatedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF5F6368),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: 1,
              height: 76,
              color: const Color(0xFFE0E0E0),
            ),
            AdminA4ReportThumbnail(report: report),
          ],
        ),
      ),
    );
  }

  void _handleDownloadReport(
      Map<String, dynamic> stats,
      AdminReportPeriod period,
      ) {
    final now = DateTime.now();
    final ads = ref.read(adminAdsProvider).valueOrNull?.items ?? const [];

    late String rangeLabel;
    late String fileSlug;

    switch (period) {
      case AdminReportPeriod.day:
        rangeLabel = DateFormat('dd MMM yyyy').format(now);
        fileSlug = DateFormat('dd_MMM_yyyy').format(now);
        break;
      case AdminReportPeriod.week:
        final weekStart = now.subtract(const Duration(days: 6));
        rangeLabel =
        '${DateFormat('dd MMM').format(weekStart)} - ${DateFormat('dd MMM yyyy').format(now)}';
        fileSlug =
        '${DateFormat('ddMMM').format(weekStart)}_${DateFormat('ddMMMyyyy').format(now)}';
        break;
      case AdminReportPeriod.month:
        rangeLabel = DateFormat('MMMM yyyy').format(now);
        fileSlug = DateFormat('MMM_yyyy').format(now);
        break;
      case AdminReportPeriod.year:
        rangeLabel = 'Year ${now.year}';
        fileSlug = '${now.year}';
        break;
    }

    final report = AdminReportItem(
      id: '${now.microsecondsSinceEpoch}',
      fileName: 'Admin_${period.label}_Report_$fileSlug.pdf',
      period: period,
      periodRangeLabel: rangeLabel,
      generatedAt: now,
      totalUsers: (stats['totalUsers'] as num?)?.toInt() ?? 0,
      activeUsers: (stats['activeUsers'] as num?)?.toInt() ?? 0,
      suspendedUsers: (stats['suspendedUsers'] as num?)?.toInt() ?? 0,
      totalCards: (stats['totalCards'] as num?)?.toInt() ?? 0,
      totalTransactions: (stats['totalTransactions'] as num?)?.toInt() ?? 0,
      pendingFunding: (stats['pendingFunding'] as num?)?.toInt() ?? 0,
      totalAds: ads.length,
      activeAds: ads.where((a) => a.active).length,
    );

    ref.read(adminDownloadedReportsProvider.notifier).addReport(report);
    showAdminReportPopup(context, report, isDownloadSuccess: true);
  }

  Widget _buildGradientContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _gradientStart.withOpacity(0.95),
            _gradientEnd.withOpacity(0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildPremiumGlassCard({
    required String title,
    required String value,
    required String description,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF2A4B2A).withOpacity(0.9),
                  const Color(0xFF0F1C0F).withOpacity(0.95),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withOpacity(0.8),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.15),
                  blurRadius: 4,
                  offset: const Offset(0, -1),
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.2)),
                      ),
                      child: Icon(icon, color: Colors.white, size: 22),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ],
                ),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.1,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.7),
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}