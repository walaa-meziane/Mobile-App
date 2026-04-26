import 'package:easy_localization/easy_localization.dart';

String getLocalizedAdvice({
  required String finalStatus,
  required String bodyStatus,
  required String skinStatus,
  required double bodyPercentage,
  required double remainingWaterMl,
}) {
  final remaining = remainingWaterMl > 0 ? '${remainingWaterMl.toStringAsFixed(0)} ml' : 'water'.tr();

  if (finalStatus == "Hydrated") {
    if (bodyPercentage >= 90) {
      return 'advice_hydrated_excellent'.tr();
    }
    return 'advice_hydrated_good'.tr();
  } else if (finalStatus == "Warning") {
    if (bodyStatus == "Hydrated" && skinStatus == "Dehydrated") {
      return 'advice_warning_skin_dry'.tr(args: [remaining]);
    } else if (bodyStatus == "Dehydrated" && skinStatus == "Hydrated") {
      return 'advice_warning_body_dry'.tr(args: [remaining]);
    } else {
      return 'advice_warning_both'.tr(args: [remaining]);
    }
  } else {
    if (bodyStatus == "Dehydrated" && skinStatus == "Dehydrated") {
      return 'advice_critical_both'.tr(args: [remaining]);
    } else if (bodyStatus == "Dehydrated") {
      return 'advice_critical_body'.tr(args: [remaining]);
    } else {
      return 'advice_critical_skin'.tr();
    }
  }
}
