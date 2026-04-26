import 'dart:convert';
import 'dart:io';

void main() async {
  final newKeys = {
    "hydration_status": {"en": "Hydration Status", "fr": "État d'Hydratation", "ar": "حالة الترطيب"},
    "daily_goal_reset": {"en": "🔄 Daily goal — resets at midnight", "fr": "🔄 Objectif quotidien — se réinitialise à minuit", "ar": "🔄 الهدف اليومي — يُعاد تعيينه عند منتصف الليل"},
    "connect_to_see_data": {"en": "Connect bracelet\\nto see data", "fr": "Connectez le bracelet\\npour voir les données", "ar": "قم بتوصيل السوار\\nلرؤية البيانات"},
    "quick_log": {"en": "Quick Log", "fr": "Ajout Rapide", "ar": "تسجيل سريع"},
    "ml_remaining": {"en": "ml remaining", "fr": "ml restants", "ar": "مل متبقية"},
    "ml_pending": {"en": "ml pending", "fr": "ml en attente", "ar": "مل قيد الانتظار"},
    "log_water_now": {"en": "💡 Log water now — it will be counted when you start AI Analysis", "fr": "💡 Ajoutez de l'eau maintenant — cela sera compté lors de l'analyse IA", "ar": "💡 سجل الماء الآن — سيتم حسابه عند بدء تحليل الذكاء الاصطناعي"},
    "liter_short": {"en": "L", "fr": "L", "ar": "لتر"}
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
