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
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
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
        leading: Navigator.canPop(context)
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
            Tab(text: 'global'.tr()),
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
                _FinalHistoryTab(records: hydration.finalHistory),
                _BodyHistoryTab(records: hydration.bodyHistory),
                _SkinHistoryTab(records: hydration.skinHistory),
              ],
            ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FINAL HISTORY TAB
// ═══════════════════════════════════════════════════════════════════════════

class _FinalHistoryTab extends StatelessWidget {
  final List<FinalHydrationRecord> records;
  const _FinalHistoryTab({required this.records});

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return _EmptyState(label: 'no_records'.tr());
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _StatusChart(
          data: records.map((r) => r.finalStatus).toList(),
          dates: records.map((r) => r.createdAt).toList(),
          title: 'global_results_over_time'.tr(),
        ),
        const SizedBox(height: 20),
        ...records.map((r) => _FinalRecordCard(record: r)),
      ],
    );
  }
}

class _FinalRecordCard extends StatelessWidget {
  final FinalHydrationRecord record;
  const _FinalRecordCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(record.finalStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              statusIcon(record.finalStatus),
              size: 22,
              color: color,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.finalStatus.tr(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  getLocalizedAdvice(
                    finalStatus: record.finalStatus,
                    bodyStatus: record.bodyRecord?.predictedHydrationLevel ?? 'Hydrated',
                    skinStatus: record.skinRecord?.predictedHydrationLevel ?? 'Hydrated',
                    bodyPercentage: record.bodyRecord?.hydrationPercentage ?? 100.0,
                    remainingWaterMl: record.bodyRecord?.remainingWaterMl ?? 0.0,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textMutedOf(context),
                    fontSize: 12,
                  ),
                ),
                // Final percentage badge
                if (record.finalPercentage > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${record.finalPercentage.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            DateFormat('MMM d\nHH:mm').format(record.createdAt.toLocal()),
            textAlign: TextAlign.right,
            style: TextStyle(
              color: AppColors.textMutedOf(context),
              fontSize: 11,
            ),
          ),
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.borderOf(context),
          width: 0.5,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  record.predictedHydrationLevel.tr(),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              // Hydration percentage
              if (record.hydrationPercentage > 0) ...[
                const SizedBox(width: 8),
                Text(
                  '${record.hydrationPercentage.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
              const Spacer(),
              Text(
                DateFormat('MMM d, HH:mm')
                    .format(record.createdAt.toLocal()),
                style: TextStyle(
                  color: AppColors.textMutedOf(context),
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${record.waterConsumedToday.toStringAsFixed(0)} / '
                      '${record.recommendedWaterGoalMl.toStringAsFixed(0)} ml',
                      style: TextStyle(
                        color: AppColors.textPrimaryOf(context),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: pct.toDouble(),
                        minHeight: 6,
                        backgroundColor:
                            AppColors.borderOf(context),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.wb_sunny_rounded,
                        size: 12,
                        color: AppColors.textMutedOf(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        record.weather,
                        style: TextStyle(
                          color: AppColors.textMutedOf(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.directions_run_rounded,
                        size: 12,
                        color: AppColors.textMutedOf(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        record.physicalActivity,
                        style: TextStyle(
                          color: AppColors.textMutedOf(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.borderOf(context),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              statusIcon(record.predictedHydrationLevel),
              size: 22,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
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
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    if (record.hydrationPercentage > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${record.hydrationPercentage.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                if (record.skinTemperature != null)
                  Text(
                    '${'skin'.tr()}: ${record.skinTemperature!.toStringAsFixed(1)}°C  '
                    '${'cap'.tr()}: ${record.electricalCapacitance?.toStringAsFixed(1)} pF',
                    style: TextStyle(
                      color: AppColors.textMutedOf(context),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            DateFormat('MMM d\nHH:mm').format(record.createdAt.toLocal()),
            textAlign: TextAlign.right,
            style: TextStyle(
              color: AppColors.textMutedOf(context),
              fontSize: 11,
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

