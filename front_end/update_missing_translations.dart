import 'dart:convert';
import 'dart:io';

void main() async {
  final newKeys = {
    // English statuses
    "Hydrated": {"en": "Hydrated", "fr": "Hydraté", "ar": "مرطب"},
    "Warning": {"en": "Warning", "fr": "Avertissement", "ar": "تحذير"},
    "Dehydrated": {"en": "Dehydrated", "fr": "Déshydraté", "ar": "جاف"},
    
    // New un-translated things
    "last_analysis_results": {"en": "Last Analysis Results", "fr": "Derniers résultats d'analyse", "ar": "نتائج التحليل الأخير"},
    "select_preferred_language": {"en": "Select your preferred language", "fr": "Sélectionnez votre langue", "ar": "اختر لغتك المفضلة"},
    "cm": {"en": "cm", "fr": "cm", "ar": "سم"},
    "kg": {"en": "kg", "fr": "kg", "ar": "كجم"},
    
    // Activity and Weather
    "Low": {"en": "Low", "fr": "Faible", "ar": "منخفض"},
    "Moderate": {"en": "Moderate", "fr": "Modéré", "ar": "متوسط"},
    "High": {"en": "High", "fr": "Élevé", "ar": "عالي"},
    "Normal": {"en": "Normal", "fr": "Normal", "ar": "عادي"},
    "Cold": {"en": "Cold", "fr": "Froid", "ar": "بارد"},
    "Hot": {"en": "Hot", "fr": "Chaud", "ar": "حار"},
  };

  final files = {
    "en": "assets/translations/en.json",
    "fr": "assets/translations/fr.json",
    "ar": "assets/translations/ar.json"
  };

  for (final lang in files.keys) {
    final path = files[lang]!;
    final file = File(path);
    if (!await file.exists()) continue;
    
    final content = await file.readAsString();
    final Map<String, dynamic> data = jsonDecode(content);
    
    for (final key in newKeys.keys) {
      data[key] = newKeys[key]![lang];
    }
    
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(data));
    print('Updated \$lang');
  }
}
