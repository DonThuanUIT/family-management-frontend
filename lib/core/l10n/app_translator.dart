import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../l10n/generated/app_localizations_vi.dart';
import 'catalogs/en_catalogs.dart';
import 'catalogs/dynamic_patterns_en.dart';
import 'locale_provider.dart';

/// Translates a Vietnamese UI string into English when [locale] is English.
/// When [locale] is Vietnamese (default), returns [viText] unchanged.
String appTrForLocale(String viText, Locale locale) {
  if (locale.languageCode != 'en' || viText.isEmpty) {
    return viText;
  }
  final direct = kEnTranslations[viText];
  if (direct != null) {
    return direct;
  }
  final trimmed = viText.trim();
  if (trimmed != viText && trimmed.isNotEmpty) {
    final trimmedDirect = kEnTranslations[trimmed];
    if (trimmedDirect != null) {
      final leadingLen = viText.indexOf(trimmed);
      final leading = viText.substring(0, leadingLen);
      final trailing = viText.substring(leadingLen + trimmed.length);
      return '$leading$trimmedDirect$trailing';
    }
  }
  return translateDynamicViToEn(viText);
}

/// Translates a Vietnamese UI string using [AppLocaleStore.currentLocale].
String appTr(String viText) =>
    appTrForLocale(viText, AppLocaleStore.currentLocale);

/// Translates [viTemplate] and replaces `{key}` tokens with [args].
String appTrArgs(
  String viTemplate,
  Map<String, String> args, [
  Locale? locale,
]) {
  var result = appTrForLocale(
    viTemplate,
    locale ?? AppLocaleStore.currentLocale,
  );
  args.forEach((key, value) {
    result = result.replaceAll('{$key}', value);
  });
  return result;
}

/// Ergonomic localization accessors on [BuildContext].
extension L10nContextX on BuildContext {
  /// Returns generated [AppLocalizations] or falls back to Vietnamese when
  /// mounted inside minimal test harnesses without `localizationsDelegates`.
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsVi();

  /// Translates [viText] using the app's authoritative [AppLocaleStore.currentLocale]
  /// (defaults to Vietnamese `vi_VN` even on English OS/test bindings until changed in Settings).
  String tr(String viText) =>
      appTrForLocale(viText, AppLocaleStore.currentLocale);

  /// Translates [viTemplate] and substitutes `{key}` placeholders using [AppLocaleStore.currentLocale].
  String trArgs(String viTemplate, Map<String, String> args) =>
      appTrArgs(viTemplate, args, AppLocaleStore.currentLocale);

  /// Active locale for widgets such as `showDatePicker`.
  Locale get appLocale => AppLocaleStore.currentLocale;
}
