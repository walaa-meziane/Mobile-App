import 'dart:convert';
import 'dart:io';

void main() async {
  final newKeys = {
    // App Title
    "app_title": {"en": "Smart Dehydration", "fr": "Déshydratation Intelligente", "ar": "الجفاف الذكي"},
    
    // Settings Screen
    "daily_goal_alerts": {"en": "Daily Goal Alerts", "fr": "Alertes d'Objectif Quotidien", "ar": "تنبيهات الهدف اليومي"},
    "daily_goal_alerts_sub": {"en": "Notify when you reach your daily goal", "fr": "Notifier lorsque vous atteignez votre objectif", "ar": "إشعار عند الوصول إلى هدفك اليومي"},
    "help_and_tips": {"en": "Help & Tips", "fr": "Aide et Astuces", "ar": "مساعدة ونصائح"},
    "how_to_use_app": {"en": "How to use the app", "fr": "Comment utiliser l'application", "ar": "كيفية استخدام التطبيق"},
    "how_to_use_step1": {"en": "1. Complete your profile (age, weight, gender)", "fr": "1. Complétez votre profil (âge, poids, sexe)", "ar": "1. أكمل ملفك الشخصي (العمر، الوزن، الجنس)"},
    "how_to_use_step2": {"en": "2. Connect your bracelet via Bluetooth", "fr": "2. Connectez votre bracelet via Bluetooth", "ar": "2. قم بتوصيل السوار عبر البلوتوث"},
    "how_to_use_step3": {"en": "3. Go to AI Analysis → Start a Session", "fr": "3. Allez à Analyse IA → Commencer une session", "ar": "3. اذهب إلى تحليل الذكاء الاصطناعي → ابدأ جلسة"},
    "how_to_use_step4": {"en": "4. Log water every time you drink", "fr": "4. Enregistrez l'eau à chaque fois que vous buvez", "ar": "4. سجل الماء في كل مرة تشرب فيها"},
    "how_to_use_step5": {"en": "5. Run AI Analysis to check your hydration", "fr": "5. Lancez l'analyse IA pour vérifier votre hydratation", "ar": "5. قم بتشغيل تحليل الذكاء الاصطناعي للتحقق من ترطيبك"},
    "connecting_bracelet": {"en": "Connecting the bracelet", "fr": "Connexion du bracelet", "ar": "توصيل السوار"},
    "connecting_step1": {"en": "1. Turn on the ESP32 bracelet", "fr": "1. Allumez le bracelet ESP32", "ar": "1. قم بتشغيل سوار ESP32"},
    "connecting_step2": {"en": "2. Go to Home → tap Connect button", "fr": "2. Allez à Accueil → appuyez sur le bouton Connecter", "ar": "2. اذهب للرئيسية → اضغط على زر اتصال"},
    "connecting_step3": {"en": "3. Wait for scanning to find the device", "fr": "3. Attendez que la recherche trouve l'appareil", "ar": "3. انتظر حتى يجد المسح الجهاز"},
    "connecting_step4": {"en": "4. Tap Connect next to your bracelet", "fr": "4. Appuyez sur Connecter à côté de votre bracelet", "ar": "4. اضغط اتصال بجوار سوارك"},
    "connecting_step5": {"en": "5. Wait for the green Connected status", "fr": "5. Attendez le statut vert Connecté", "ar": "5. انتظر الحالة الخضراء متصل"},
    "how_ai_works": {"en": "How the AI works", "fr": "Comment fonctionne l'IA", "ar": "كيف يعمل الذكاء الاصطناعي"},
    "ai_step1": {"en": "🧠 Body Model: uses your water intake vs daily goal", "fr": "🧠 Modèle Corporel : utilise votre apport en eau vs objectif", "ar": "🧠 نموذج الجسم: يستخدم استهلاكك للماء مقابل الهدف اليومي"},
    "ai_step2": {"en": "💧 Skin Model: uses sensor data from the bracelet", "fr": "💧 Modèle Cutané : utilise les données du capteur du bracelet", "ar": "💧 نموذج البشرة: يستخدم بيانات المستشعر من السوار"},
    "ai_step3": {"en": "🔀 Fusion: combines both results for final status", "fr": "🔀 Fusion : combine les deux résultats pour le statut final", "ar": "🔀 الدمج: يجمع بين النتيجتين للحصول على الحالة النهائية"},
    "ai_step4": {"en": "📊 Results: Hydrated / Warning / Dehydrated", "fr": "📊 Résultats : Hydraté / Avertissement / Déshydraté", "ar": "📊 النتائج: مرطب / تحذير / جاف"},
    "ai_step5": {"en": "⚡ Vibration: bracelet vibrates if dehydrated", "fr": "⚡ Vibration : le bracelet vibre si déshydraté", "ar": "⚡ الاهتزاز: يهتز السوار إذا كان هناك جفاف"},
    "how_goal_calculated": {"en": "How your daily goal is calculated", "fr": "Comment votre objectif quotidien est calculé", "ar": "كيف يتم حساب هدفك اليومي"},
    "goal_step1": {"en": "📐 Base: Weight (kg) × 35 ml", "fr": "📐 Base : Poids (kg) × 35 ml", "ar": "📐 الأساس: الوزن (كجم) × 35 مل"},
    "goal_step2": {"en": "🏃 Activity: +0ml / +350ml / +600ml", "fr": "🏃 Activité : +0ml / +350ml / +600ml", "ar": "🏃 النشاط: +0مل / +350مل / +600مل"},
    "goal_step3": {"en": "🌡️ Weather: -200ml / +0ml / +500ml", "fr": "🌡️ Météo : -200ml / +0ml / +500ml", "ar": "🌡️ الطقس: -200مل / +0مل / +500مل"},
    "goal_step4": {"en": "♀️ Gender: Female -200ml adjustment", "fr": "♀️ Sexe : Ajustement Femme -200ml", "ar": "♀️ الجنس: تعديل للأنثى -200مل"},
    "goal_step5": {"en": "🎂 Age: factor applied after 30 & 55 years", "fr": "🎂 Âge : facteur appliqué après 30 et 55 ans", "ar": "🎂 العمر: يُطبق عامل بعد 30 و 55 عامًا"},

    // Home Screen
    "no_analysis_yet": {"en": "No analysis yet", "fr": "Pas encore d'analyse", "ar": "لا يوجد تحليل بعد"},
    "run_ai_to_see": {"en": "Run AI Analysis to see your results here", "fr": "Lancez l'analyse IA pour voir vos résultats ici", "ar": "قم بتشغيل تحليل الذكاء الاصطناعي لرؤية نتائجك هنا"},
    "features": {"en": "Features", "fr": "Fonctionnalités", "ar": "المميزات"},
    "water": {"en": "water", "fr": "de l'eau", "ar": "ماء"},

    // Advice keys
    "advice_hydrated_excellent": {"en": "Excellent hydration! 💧 Your body and skin are well hydrated. Keep drinking water regularly to maintain this level.", "fr": "Excellente hydratation ! 💧 Votre corps et votre peau sont bien hydratés. Continuez à boire de l'eau régulièrement pour maintenir ce niveau.", "ar": "ترطيب ممتاز! 💧 جسمك وبشرتك رطبان بشكل جيد. استمر في شرب الماء بانتظام للحفاظ على هذا المستوى."},
    "advice_hydrated_good": {"en": "Great job! 🌊 You're well hydrated. Keep up your routine and drink water every 2 hours.", "fr": "Bon travail ! 🌊 Vous êtes bien hydraté. Maintenez votre routine et buvez de l'eau toutes les 2 heures.", "ar": "عمل رائع! 🌊 أنت مرطب جيدًا. حافظ على روتينك واشرب الماء كل ساعتين."},
    "advice_warning_skin_dry": {"en": "⚠️ Your body hydration is good, but your skin needs attention. Drink {} and consider using a moisturizer. Avoid direct sunlight and stay in a cool environment.", "fr": "⚠️ L'hydratation de votre corps est bonne, mais votre peau a besoin d'attention. Buvez {} et envisagez d'utiliser une crème hydratante. Évitez le soleil direct et restez au frais.", "ar": "⚠️ ترطيب جسمك جيد، لكن بشرتك تحتاج لاهتمام. اشرب {} وفكر في استخدام مرطب. تجنب أشعة الشمس المباشرة وابق في بيئة باردة."},
    "advice_warning_body_dry": {"en": "⚠️ Your skin is hydrated but your body needs more water. Drink {} to reach your daily goal. Try to drink a full glass of water right now.", "fr": "⚠️ Votre peau est hydratée mais votre corps a besoin de plus d'eau. Buvez {} pour atteindre votre objectif quotidien. Essayez de boire un grand verre d'eau maintenant.", "ar": "⚠️ بشرتك مرطبة لكن جسمك يحتاج للمزيد من الماء. اشرب {} للوصول لهدفك اليومي. حاول شرب كوب كامل من الماء الآن."},
    "advice_warning_both": {"en": "⚠️ Your hydration level is dropping. Drink {} to reach your daily goal. Take a break, drink water, and rest in a cool place.", "fr": "⚠️ Votre niveau d'hydratation baisse. Buvez {} pour atteindre votre objectif quotidien. Faites une pause, buvez de l'eau et reposez-vous dans un endroit frais.", "ar": "⚠️ مستوى ترطيبك ينخفض. اشرب {} للوصول لهدفك اليومي. خذ استراحة واشرب الماء واسترح في مكان بارد."},
    "advice_critical_both": {"en": "🚨 Critical dehydration detected in both body and skin! Drink {} immediately. Stop physical activity, rest in a cool place, and apply moisturizer to your skin. Seek medical attention if symptoms persist.", "fr": "🚨 Déshydratation critique détectée (corps et peau) ! Buvez {} immédiatement. Arrêtez toute activité physique, reposez-vous au frais et appliquez une crème hydratante. Consultez un médecin si les symptômes persistent.", "ar": "🚨 تم اكتشاف جفاف حرج في الجسم والبشرة! اشرب {} فورًا. أوقف النشاط البدني، واسترح في مكان بارد وضع مرطبًا. اطلب العناية الطبية إذا استمرت الأعراض."},
    "advice_critical_body": {"en": "🚨 Your body is severely dehydrated! Drink {} right now. Avoid caffeine and alcohol. Rest immediately.", "fr": "🚨 Votre corps est sévèrement déshydraté ! Buvez {} immédiatement. Évitez la caféine et l'alcool. Reposez-vous tout de suite.", "ar": "🚨 جسمك يعاني من جفاف شديد! اشرب {} الآن. تجنب الكافيين والكحول. استرح فورًا."},
    "advice_critical_skin": {"en": "🚨 Your skin is severely dehydrated! Drink water immediately and apply moisturizer. Avoid sun exposure and stay in a humid environment.", "fr": "🚨 Votre peau est sévèrement déshydratée ! Buvez de l'eau immédiatement et appliquez une crème hydratante. Évitez l'exposition au soleil et restez dans un environnement humide.", "ar": "🚨 بشرتك تعاني من جفاف شديد! اشرب الماء فورًا وضع مرطبًا. تجنب التعرض للشمس وابق في بيئة رطبة."},
  };

  final files = {
    "en": "assets/translations/en.json",
    "fr": "assets/translations/fr.json",
    "ar": "assets/translations/ar.json"
  };

  for (final lang in files.keys) {
    final path = files[lang]!;
    final file = File(path);
    if (!await file.exists()) {
      print('File not found: \$path');
      continue;
    }
    final content = await file.readAsString();
    final Map<String, dynamic> data = jsonDecode(content);
    
    // We overwrite app_title to force "Smart Dehydration"
    data["app_title"] = newKeys["app_title"]![lang];
    
    for (final key in newKeys.keys) {
      if (key == "app_title") continue;
      data[key] = newKeys[key]![lang]; // Also overwrite if needed
    }
    
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(data));
    print('Updated \$lang');
  }
}
