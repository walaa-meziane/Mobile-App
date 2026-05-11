import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_theme.dart';
import '../../core/utils/advice_translator.dart';
import '../../core/providers/hydration_provider.dart';
import '../../models/hydration_models.dart';
import 'package:easy_localization/easy_localization.dart';

class HistoryScreen extends StatefulWidget {
  final bool isMain;
  const HistoryScreen({super.key, this.isMain = false});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HydrationProvider>().loadAllHistory();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hydration = context.watch<HydrationProvider>();
    final primary   = AppColors.primaryOf(context);

    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.backgroundOf(context),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: (!widget.isMain && Navigator.canPop(context))
            ? IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_rounded,
                  color: AppColors.textPrimaryOf(context),
                  size: 20,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const SizedBox.shrink(),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: primary,
          indicatorWeight: 3,
          labelColor: primary,
          unselectedLabelColor: AppColors.textMutedOf(context),
          tabs: [
            Tab(text: 'body'.tr()),
            Tab(text: 'skin'.tr()),
          ],
        ),
      ),
      body: hydration.isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(primary),
              ),
            )
          : TabBarView(
              controller: _tab,
              children: [
                _BodyHistoryTab(records: hydration.bodyHistory),
                _SkinHistoryTab(records: hydration.skinHistory),
              ],
            ),
    );
  }
}



// ═══════════════════════════════════════════════════════════════════════════
// BODY HISTORY TAB
// ═══════════════════════════════════════════════════════════════════════════

class _BodyHistoryTab extends StatelessWidget {
  final List<BodyHydrationRecord> records;
  const _BodyHistoryTab({required this.records});

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return _EmptyState(label: 'no_body_records'.tr());
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _WaterIntakeChart(records: records),
        const SizedBox(height: 20),
        ...records.map((r) => _BodyRecordCard(record: r)),
      ],
    );
  }
}

class _BodyRecordCard extends StatelessWidget {
  final BodyHydrationRecord record;
  const _BodyRecordCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(record.predictedHydrationLevel);
    final pct   = record.recommendedWaterGoalMl > 0
        ? (record.waterConsumedToday / record.recommendedWaterGoalMl)
            .clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  record.predictedHydrationLevel.tr(),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (record.hydrationPercentage > 0)
                Text(
                  '${record.hydrationPercentage.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              const Spacer(),
              Text(
                DateFormat('MMM d, HH:mm')
                    .format(record.createdAt.toLocal()),
                style: TextStyle(
                  color: AppColors.textMutedOf(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${record.waterConsumedToday.toInt()} / '
                      '${record.recommendedWaterGoalMl.toInt()} ml',
                      style: TextStyle(
                        color: AppColors.textPrimaryOf(context),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: pct.toDouble(),
                        minHeight: 10,
                        backgroundColor:
                            AppColors.borderOf(context).withValues(alpha: 0.5),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _InfoBadge(
                icon: Icons.directions_run_rounded,
                label: record.physicalActivity,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderOf(context), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMutedOf(context)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: AppColors.textMutedOf(context),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SKIN HISTORY TAB
// ═══════════════════════════════════════════════════════════════════════════

class _SkinHistoryTab extends StatelessWidget {
  final List<SkinHydrationRecord> records;
  const _SkinHistoryTab({required this.records});

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return _EmptyState(label: 'no_skin_records'.tr());
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _StatusChart(
          data: records
              .map((r) => r.predictedHydrationLevel)
              .toList(),
          dates: records.map((r) => r.createdAt).toList(),
          title: 'skin_history_over_time'.tr(),
        ),
        const SizedBox(height: 20),
        ...records.map((r) => _SkinRecordCard(record: r)),
      ],
    );
  }
}

class _SkinRecordCard extends StatelessWidget {
  final SkinHydrationRecord record;
  const _SkinRecordCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(record.predictedHydrationLevel);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              statusIcon(record.predictedHydrationLevel),
              size: 28,
              color: color,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      record.predictedHydrationLevel.tr(),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    if (record.hydrationPercentage > 0) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${record.hydrationPercentage.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                if (record.skinTemperature != null)
                  Text(
                    '${'skin'.tr()}: ${record.skinTemperature!.toStringAsFixed(1)}°C | '
                    '${'cap'.tr()}: ${record.electricalCapacitance?.toStringAsFixed(1)} pF',
                    style: TextStyle(
                      color: AppColors.textMutedOf(context),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            DateFormat('MMM d\nHH:mm').format(record.createdAt.toLocal()),
            textAlign: TextAlign.right,
            style: TextStyle(
              color: AppColors.textMutedOf(context),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CHARTS
// ═══════════════════════════════════════════════════════════════════════════

class _StatusChart extends StatelessWidget {
  final List<String> data;
  final List<DateTime> dates;
  final String title;

  const _StatusChart({
    required this.data,
    required this.dates,
    required this.title,
  });

  double _statusToY(String s) {
    if (s == 'Hydrated') return 2;
    if (s == 'Warning') return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    final primary = AppColors.primaryOf(context);
    final spots   = List.generate(
      data.length,
      (i) => FlSpot(i.toDouble(), _statusToY(data[i])),
    );

    return Container(
      height: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.borderOf(context),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LineChart(
              LineChartData(
                minY: -0.2,
                maxY: 2.2,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        if (v == 2) {
                          return const Text('✓',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.hydrated));
                        }
                        if (v == 1) {
                          return const Text('⚠',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.warning));
                        }
                        if (v == 0) {
                          return const Text('✗',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.dehydrated));
                        }
                        return const SizedBox.shrink();
                      },
                      reservedSize: 24,
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: primary,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      getDotPainter: (spot, pct, bar, idx) =>
                          FlDotCirclePainter(
                        radius: 4,
                        color: statusColor(data[spot.x.toInt()]),
                        strokeWidth: 0,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: primary.withValues(alpha: 0.08),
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
}

class _WaterIntakeChart extends StatelessWidget {
  final List<BodyHydrationRecord> records;
  const _WaterIntakeChart({required this.records});

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) return const SizedBox.shrink();

    final primary = AppColors.primaryOf(context);
    final intake  = records.take(10).toList().reversed.toList();
    final spots   = List.generate(
      intake.length,
      (i) => FlSpot(i.toDouble(), intake[i].waterConsumedToday),
    );
    final goalSpots = List.generate(
      intake.length,
      (i) => FlSpot(i.toDouble(), intake[i].recommendedWaterGoalMl),
    );

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.borderOf(context),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'water_intake_vs_goal'.tr(),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _Legend(color: primary, label: 'consumed'.tr()),
              const SizedBox(width: 16),
              _Legend(color: AppColors.warning, label: 'goal'.tr()),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: AppColors.borderOf(context),
                    strokeWidth: 0.5,
                  ),
                  drawVerticalLine: false,
                ),
                borderData: FlBorderData(show: false),
                titlesData: const FlTitlesData(
                  rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: primary,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: primary.withValues(alpha: 0.1),
                    ),
                  ),
                  LineChartBarData(
                    spots: goalSpots,
                    isCurved: true,
                    color: AppColors.warning,
                    barWidth: 1.5,
                    dashArray: [5, 4],
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// HELPERS
// ═══════════════════════════════════════════════════════════════════════════

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textMutedOf(context),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String label;
  const _EmptyState({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.history_toggle_off_rounded,
            size: 64,
            color: AppColors.borderOf(context),
          ),
          const SizedBox(height: 16),
          Text(
            label,
            style: TextStyle(
              color: AppColors.textMutedOf(context),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

