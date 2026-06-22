import 'package:flutter/material.dart';

class LocalizationService {
  static const String english = 'en';
  static const String russian = 'ru';
  static const String kazakh = 'kk';

  static const List<String> supportedLanguages = [english, russian, kazakh];

  static const Map<String, String> languageNames = {
    english: 'English',
    russian: 'Русский',
    kazakh: 'Қазақша',
  };

  static Locale getLocale(String languageCode) {
    switch (languageCode) {
      case russian:
        return const Locale('ru');
      case kazakh:
        return const Locale('kk');
      case english:
      default:
        return const Locale('en');
    }
  }

  static String getLanguageCode(Locale locale) {
    if (locale.languageCode == 'ru') return russian;
    if (locale.languageCode == 'kk') return kazakh;
    return english;
  }
}
