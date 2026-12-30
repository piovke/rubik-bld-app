/// Lightweight runtime localization helper (English default, Polish toggle).
class AppStrings {
  AppStrings._();

  static String languageCode = 'en';

  static bool get isPl => languageCode == 'pl';

  static String t(String en, String pl) => isPl ? pl : en;
}
