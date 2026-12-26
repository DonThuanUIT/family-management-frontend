import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared synchronous locale holder for non-BuildContext code such as
/// [AuthInterceptor], enum display labels, and domain formatters.
class AppLocaleStore {
  static const Locale vietnamese = Locale('vi', 'VN');
  static const Locale english = Locale('en', 'US');

  static Locale currentLocale = vietnamese;

  static bool get isEnglish => currentLocale.languageCode == 'en';

  static String get acceptLanguageHeader => isEnglish ? 'en-US' : 'vi-VN';

  static Locale normalize(Locale locale) {
    return locale.languageCode == 'en' ? english : vietnamese;
  }

  static Locale fromCode(String? code) {
    if (code != null && code.trim().toLowerCase().startsWith('en')) {
      return english;
    }
    return vietnamese;
  }
}

/// Manages the active display language (`vi_VN` default, `en_US` English)
/// and persists the user's selection in [SharedPreferences].
class LocaleNotifier extends Notifier<Locale> {
  static const String storageKey = 'app_locale_code';

  bool _explicitlySet = false;

  @override
  Locale build() {
    AppLocaleStore.currentLocale = AppLocaleStore.vietnamese;
    Future.microtask(_restoreSavedLocale);
    return AppLocaleStore.vietnamese;
  }

  Future<void> _restoreSavedLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCode = prefs.getString(storageKey);
      if (savedCode == null || savedCode.trim().isEmpty || _explicitlySet) {
        return;
      }
      final restored = AppLocaleStore.fromCode(savedCode);
      if (ref.mounted && restored != state) {
        AppLocaleStore.currentLocale = restored;
        state = restored;
      }
    } catch (_) {
      // Ignore storage read errors in headless widget tests or restricted browsers.
    }
  }

  Future<void> setLocale(Locale locale) async {
    final normalized = AppLocaleStore.normalize(locale);
    _explicitlySet = true;
    AppLocaleStore.currentLocale = normalized;
    state = normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, normalized.languageCode);
    } catch (_) {
      // Ignore storage write errors in headless widget tests or restricted browsers.
    }
  }
}

final appLocaleProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
