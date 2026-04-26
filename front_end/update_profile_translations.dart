import 'dart:convert';
import 'dart:io';

void main() async {
  final newKeys = {
    "profile_updated": {"en": "Profile updated ✅", "fr": "Profil mis à jour ✅", "ar": "تم تحديث الملف الشخصي ✅"},
    "update_failed": {"en": "Update failed", "fr": "La mise à jour a échoué", "ar": "فشل التحديث"},
    "cancel": {"en": "Cancel", "fr": "Annuler", "ar": "إلغاء"},
    "edit": {"en": "Edit", "fr": "Modifier", "ar": "تعديل"},
    "profile_complete": {"en": "Profile Complete", "fr": "Profil Complet", "ar": "الملف الشخصي مكتمل"},
    "complete_your_profile": {"en": "Complete your profile", "fr": "Complétez votre profil", "ar": "أكمل ملفك الشخصي"},
    "age": {"en": "Age", "fr": "Âge", "ar": "العمر"},
    "weight": {"en": "Weight", "fr": "Poids", "ar": "الوزن"},
    "height": {"en": "Height", "fr": "Taille", "ar": "الطول"},
    "personal_info": {"en": "Personal Information", "fr": "Informations Personnelles", "ar": "المعلومات الشخصية"},
    "invalid_age": {"en": "Invalid age", "fr": "Âge invalide", "ar": "عمر غير صالح"},
    "age_must_be": {"en": "Age must be 5-120", "fr": "L'âge doit être 5-120", "ar": "يجب أن يكون العمر 5-120"},
    "invalid_weight": {"en": "Invalid weight", "fr": "Poids invalide", "ar": "وزن غير صالح"},
    "invalid_height": {"en": "Invalid height", "fr": "Taille invalide", "ar": "طول غير صالح"},
    "enter_height_cm": {"en": "Enter height in cm (e.g. 165)", "fr": "Entrez la taille en cm (ex. 165)", "ar": "أدخل الطول بالسم (مثل 165)"},
    "home": {"en": "Home", "fr": "Accueil", "ar": "الرئيسية"},
    "history": {"en": "History", "fr": "Historique", "ar": "السجل"},
    "profile": {"en": "Profile", "fr": "Profil", "ar": "الملف الشخصي"},
    "settings": {"en": "Settings", "fr": "Paramètres", "ar": "الإعدادات"},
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
    
    for (final key in newKeys.keys) {
      if (!data.containsKey(key)) {
        data[key] = newKeys[key]![lang];
      }
    }
    
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(data));
    print('Updated \$lang');
  }
}
