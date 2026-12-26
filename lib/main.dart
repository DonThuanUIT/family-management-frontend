import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'core/l10n/app_translator.dart';
import 'core/l10n/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'l10n/generated/app_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: FamilyFundApp()));
}

/// Ứng dụng Đa nền tảng (Web App & Mobile App) Quản lý Sự kiện và Quỹ Đại Gia Đình.
/// Hỗ trợ đồng thời cả 2 phân hệ:
/// - Phân hệ Thành viên / Con cháu
/// - Phân hệ Quản trị / Trưởng tộc & Ban Tổ Chức (Dual-RBAC)
class FamilyFundApp extends ConsumerWidget {
  const FamilyFundApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(appLocaleProvider);
    AppLocaleStore.currentLocale = locale;

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        FlutterQuillLocalizations.delegate,
      ],
      builder: (context, child) => KeyedSubtree(
        key: ValueKey('locale_${locale.languageCode}'),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
