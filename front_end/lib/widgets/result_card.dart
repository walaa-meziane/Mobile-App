import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../core/constants/app_theme.dart';
import '../models/hydration_models.dart';
import '../core/utils/advice_translator.dart';

class ResultCard extends StatelessWidget {
  final AnalysisResult result;
  const ResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final mainColor = statusColor(result.finalStatus);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: mainColor.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: mainColor.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: mainColor.withValues(alpha: 0.10),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: mainColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(statusIcon(result.finalStatus),
                    size: 26, color: mainColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('analysis_completed'.tr(),
                        style: TextStyle(
                          color: AppColors.textMutedOf(context),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text('detailed_metrics'.tr(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: mainColor,
                          letterSpacing: -0.3)),
                    ],
                  ),
                ),
                if (result.vibrate)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.dehydrated
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.dehydrated
                            .withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.vibration_rounded,
                          size: 13, color: AppColors.dehydrated),
                        const SizedBox(width: 4),
                        Text('alert'.tr(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dehydrated)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: HydrationRing(
                      label: 'body'.tr(),
                      status: result.bodyStatus.tr(),
                      percentage: result.bodyPercentage,
                      isLarge: true,
                    )),
                    const SizedBox(width: 16),
                    Expanded(child: HydrationRing(
                      label: 'skin'.tr(),
                      status: result.skinStatus.tr(),
                      percentage: result.skinPercentage,
                      isLarge: true,
                    )),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryOf(context)
                        .withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primaryOf(context)
                          .withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOf(context)
                              .withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.water_drop_rounded,
                          size: 20,
                          color: AppColors.primaryOf(context)),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('water_still_needed'.tr(),
                            style: TextStyle(
                              color: AppColors.textMutedOf(context),
                              fontSize: 12)),
                          Text(
                            '${result.remainingWaterMl.toStringAsFixed(0)} ${'ml'.tr()}',
                            style: TextStyle(
                              color: AppColors.primaryOf(context),
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                              letterSpacing: -0.3)),
                        ],
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('goal'.tr(),
                            style: TextStyle(
                              color:
                                  AppColors.textMutedOf(context),
                              fontSize: 11)),
                          Text(
                            '${result.recommendedGoalMl.toStringAsFixed(0)} ${'ml'.tr()}',
                            style: TextStyle(
                              color:
                                  AppColors.textPrimaryOf(context),
                              fontWeight: FontWeight.w600,
                              fontSize: 14)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.borderOf(context),
                      width: 0.5)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_rounded,
                        size: 16, color: AppColors.warning),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          getLocalizedAdvice(
                            finalStatus: result.finalStatus,
                            bodyStatus: result.bodyStatus,
                            skinStatus: result.skinStatus,
                            bodyPercentage: result.bodyPercentage,
                            remainingWaterMl: result.remainingWaterMl,
                          ),
                          style: TextStyle(
                            color:
                                AppColors.textPrimaryOf(context),
                            fontSize: 13,
                            height: 1.5)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: ConfidenceBar(
                      label: 'body_ai'.tr(),
                      confidence: result.bodyConfidence,
                      color: statusColor(result.bodyStatus),
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: ConfidenceBar(
                      label: 'skin_ai'.tr(),
                      confidence: result.skinConfidence,
                      color: statusColor(result.skinStatus),
                    )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HydrationRing extends StatelessWidget {
  final String label;
  final String status;
  final double percentage;
  final double size;
  final bool isLarge;

  const HydrationRing({
    super.key,
    required this.label,
    required this.status,
    required this.percentage,
    this.size = 90,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    final value = (percentage / 100).clamp(0.0, 1.0);
    final ringSize = isLarge ? 110.0 : 80.0;

    return Container(
      padding: EdgeInsets.all(isLarge ? 20 : 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            width: ringSize,
            height: ringSize,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: ringSize,
                  height: ringSize,
                  child: CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: isLarge ? 12 : 8,
                    color: color.withValues(alpha: 0.1),
                  ),
                ),
                SizedBox(
                  width: ringSize,
                  height: ringSize,
                  child: CircularProgressIndicator(
                    value: value,
                    strokeWidth: isLarge ? 12 : 8,
                    color: color,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${percentage.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: isLarge ? 24 : 16,
                        fontWeight: FontWeight.w900,
                        color: color,
                        letterSpacing: -0.5,
                      )),
                    if (isLarge)
                      Text(status,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: color,
                          letterSpacing: 0.2,
                        )),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryOf(context).withValues(alpha: 0.8),
              letterSpacing: 0.5,
            )),
          if (!isLarge) ...[
            const SizedBox(height: 2),
            Text(status,
              style: TextStyle(
                fontSize: 10,
                color: color,
                fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}

class ConfidenceBar extends StatelessWidget {
  final String label;
  final double confidence;
  final Color color;

  const ConfidenceBar({
    super.key,
    required this.label,
    required this.confidence,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMutedOf(context),
              fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (confidence / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 4),
          Text('${confidence.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color)),
        ],
      ),
    );
  }
}
