import 'dart:convert';
import 'dart:io';

void main() async {
  final newKeys = {
    // Statuses
    "Hydrated": {"en": "Hydrated", "fr": "Hydraté", "ar": "مرطب"},
    "Warning": {"en": "Warning", "fr": "Avertissement", "ar": "تحذير"},
    "Dehydrated": {"en": "Dehydrated", "fr": "Déshydraté", "ar": "جاف"},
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
