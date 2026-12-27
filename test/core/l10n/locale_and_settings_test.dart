import 'package:dio/dio.dart';
import 'package:familyfund_app/core/l10n/locale_provider.dart';
import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/core/storage/secure_token_storage.dart';
import 'package:familyfund_app/features/auth/data/models/auth_models.dart';
import 'package:familyfund_app/core/l10n/app_translator.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:familyfund_app/features/finance/presentation/providers/common_fund_disbursement_providers.dart';
import 'package:familyfund_app/features/finance/presentation/providers/immutable_ledger_providers.dart';
import 'package:familyfund_app/features/settings/presentation/screens/settings_screen.dart';
import 'package:familyfund_app/l10n/generated/app_localizations.dart';
import 'package:familyfund_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

bool _bundledFontsLoaded = false;

Future<void> _ensureBundledAppFontsLoaded() async {
  if (_bundledFontsLoaded) return;
  const fontMap = {
    'JetBrains Mono': 'assets/fonts/JetBrainsMono-Variable.ttf',
    'Roboto': 'assets/fonts/BeVietnamPro-Regular.ttf',
    'Be Vietnam Pro': 'assets/fonts/BeVietnamPro-Regular.ttf',
    'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
  };
  for (final entry in fontMap.entries) {
    final loader = FontLoader(entry.key)..addFont(rootBundle.load(entry.value));
    await loader.load();
  }
  _bundledFontsLoaded = true;
}

class _TestClanHeadSessionNotifier extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_HEAD',
    memberId: 'MEM_HEAD',
    fullName: 'Nguyen Trong Hoang',
    branchName: 'Chi Goc',
    managedBranchId: 'BR_ROOT',
    globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
  );
}

class _TestAuthenticatedNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(
    status: AuthStatus.authenticated,
    user: AuthTokenResponseDto(
      accessToken: 'mock-access-token',
      refreshToken: 'mock-refresh-token',
      tokenType: 'Bearer',
      expiresIn: 3600,
      accountId: 'ACC_HEAD',
      phoneNumber: '0912345678',
      memberId: 'MEM_HEAD',
      clanId: 'CLAN_TEST',
      fullName: 'Nguyen Trong Hoang',
      roles: ['ROLE_CLAN_HEAD', 'ROLE_MEMBER'],
    ),
  );
}

class _StubTokenStorage extends SecureTokenStorage {
  _StubTokenStorage() : super(const FlutterSecureStorage());

  @override
  Future<String?> getAccessToken() async => 'test-jwt';

  @override
  Future<String?> getActiveClanId() async => 'CLAN_TEST';
}

void main() {
  test(
    'English copy covers account, family, registration, task and report labels',
    () {
      const en = Locale('en');
      expect(appTrForLocale('Lưu mật khẩu mới', en), 'Save new password');
      expect(
        appTrForLocale('Thêm nhiều thành viên', en),
        'Add multiple members',
      );
      expect(appTrForLocale('Xin hủy đăng ký', en), 'Request cancellation');
      expect(appTrForLocale('Công việc cần chuẩn bị', en), 'Preparation tasks');
      expect(
        appTrForLocale('Chọn nhánh gia đình', en),
        'Choose a family branch',
      );
      expect(
        appTrArgs('Còn {left} trong tổng số {total} chỗ.', {
          'left': '3',
          'total': '5',
        }, en),
        '3 of 5 places left.',
      );
    },
  );
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(_ensureBundledAppFontsLoaded);

  tearDown(() {
    AppLocaleStore.currentLocale = AppLocaleStore.vietnamese;
  });

  group('LocaleNotifier and translation helpers', () {
    test(
      'defaults to vi_VN, persists en_US, and restores saved locale',
      () async {
        SharedPreferences.setMockInitialValues({});
        final container = ProviderContainer();
        addTearDown(container.dispose);

        expect(container.read(appLocaleProvider), const Locale('vi', 'VN'));
        expect(AppLocaleStore.acceptLanguageHeader, 'vi-VN');

        await container
            .read(appLocaleProvider.notifier)
            .setLocale(const Locale('en', 'US'));
        expect(container.read(appLocaleProvider), const Locale('en', 'US'));
        expect(AppLocaleStore.acceptLanguageHeader, 'en-US');

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(LocaleNotifier.storageKey), 'en');

        // Re-create container and verify async restore picks up saved 'en'.
        final restoredContainer = ProviderContainer();
        addTearDown(restoredContainer.dispose);
        restoredContainer.read(appLocaleProvider);
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(
          restoredContainer.read(appLocaleProvider),
          const Locale('en', 'US'),
        );
      },
    );

    test(
      'AuthInterceptor attaches Accept-Language header for active locale',
      () async {
        String? capturedHeader;
        final dio = Dio(BaseOptions(baseUrl: 'https://ci-api.invalid/api/v1/'));
        dio.httpClientAdapter = _CapturingAdapter((options) async {
          capturedHeader = options.headers['Accept-Language']?.toString();
          return ResponseBody.fromString('{"success":true}', 200);
        });
        dio.interceptors.add(AuthInterceptor(dio, _StubTokenStorage()));

        AppLocaleStore.currentLocale = AppLocaleStore.vietnamese;
        await dio.get<dynamic>('health');
        expect(capturedHeader, 'vi-VN');

        AppLocaleStore.currentLocale = AppLocaleStore.english;
        await dio.get<dynamic>('health');
        expect(capturedHeader, 'en-US');
      },
    );

    test('finance filter enums and mobile short labels translate cleanly', () {
      AppLocaleStore.currentLocale = AppLocaleStore.vietnamese;
      expect(ImmutableLedgerFilter.all.label, 'Tất cả');
      expect(ImmutableLedgerPeriod.all.label, 'Tất cả kỳ');
      expect(DisbursementReviewStatusFilter.pending.shortLabel, 'Chờ duyệt');
      expect(appTr('Thu quỹ'), 'Thu quỹ');

      AppLocaleStore.currentLocale = AppLocaleStore.english;
      expect(ImmutableLedgerFilter.all.label, 'All');
      expect(
        ImmutableLedgerFilter.surplusTransfer.label,
        'Transfer Event Surplus',
      );
      expect(ImmutableLedgerPeriod.all.label, 'All Periods');
      expect(DisbursementReviewStatusFilter.pending.shortLabel, 'Pending');
      expect(DisbursementReviewStatusFilter.approved.shortLabel, 'Approved');
      expect(appTr('Thu quỹ'), 'Receive');
      expect(appTr('Mã mời'), 'Invites');
    });

    test('updated vietnamese labels and admin fallback translate cleanly', () {
      AppLocaleStore.currentLocale = AppLocaleStore.vietnamese;
      expect(appTr('3 sự kiện trong năm'), '3 sự kiện trong năm');
      expect(appTr('Xem tổng đóng góp theo chi'), 'Xem tổng đóng góp theo chi');
      expect(appTr('Tên cụ tổ (nếu rõ)'), 'Tên cụ tổ (nếu rõ)');
      expect(appTr('VD: Cụ Nguyễn Văn A'), 'VD: Cụ Nguyễn Văn A');
      expect(appTr('Toàn hệ thống'), 'Toàn hệ thống');
      expect(
        'ACC-1 • 0901234567 • ${appTr('Toàn hệ thống')}',
        'ACC-1 • 0901234567 • Toàn hệ thống',
      );

      AppLocaleStore.currentLocale = AppLocaleStore.english;
      expect(appTr('3 sự kiện trong năm'), '3 Annual Events');
      expect(
        appTr('Xem tổng đóng góp theo chi'),
        'View Branch Contribution Summary',
      );
      expect(appTr('Tên cụ tổ (nếu rõ)'), 'Founding Ancestor Name (if known)');
      expect(appTr('VD: Cụ Nguyễn Văn A'), 'e.g., Ancestor Nguyễn Văn A');
      expect(appTr('Toàn hệ thống'), 'System-Wide');
      expect(
        'ACC-1 • 0901234567 • ${appTr('Toàn hệ thống')}',
        'ACC-1 • 0901234567 • System-Wide',
      );
    });

    test('polished wording and jargon-free labels translate cleanly', () {
      AppLocaleStore.currentLocale = AppLocaleStore.vietnamese;
      expect(appTr('Tổ chức sự kiện chu đáo'), 'Tổ chức sự kiện chu đáo');
      expect(appTr('Số dư Sổ cái hiện tại'), 'Số dư Sổ cái hiện tại');
      expect(appTr('Xem thay đổi'), 'Xem thay đổi');
      expect(
        appTr('TỔNG ĐÓNG GÓP THEO CHI (NĂM 2026)'),
        'TỔNG ĐÓNG GÓP THEO CHI (NĂM 2026)',
      );
      expect(appTr('Chưa có Trưởng chi'), 'Chưa có Trưởng chi');
      expect(appTr('Cụ tổ'), 'Cụ tổ');
      expect(
        appTr('Đang làm việc với dòng họ: CLAN_1'),
        'Đang làm việc với dòng họ: CLAN_1',
      );

      AppLocaleStore.currentLocale = AppLocaleStore.english;
      expect(appTr('Tổ chức sự kiện chu đáo'), 'Well-organized clan events');
      expect(appTr('Số dư Sổ cái hiện tại'), 'Current Ledger Balance');
      expect(appTr('Xem thay đổi'), 'View Changes');
      expect(
        appTr('TỔNG ĐÓNG GÓP THEO CHI (NĂM 2026)'),
        'BRANCH CONTRIBUTION SUMMARY (NĂM 2026)',
      );
      expect(appTr('Chưa có Trưởng chi'), 'No Branch Head');
      expect(appTr('Cụ tổ'), 'Founding Ancestor');
      expect(appTr('Đang làm việc với dòng họ: CLAN_1'), 'Active clan: CLAN_1');
    });
  });

  group('SettingsScreen language switching and responsive layout', () {
    testWidgets('switches live between Vietnamese and English inside shell', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/settings'),
            authStateProvider.overrideWith(_TestAuthenticatedNotifier.new),
            dualRbacSessionProvider.overrideWith(
              _TestClanHeadSessionNotifier.new,
            ),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ngôn ngữ hiển thị'), findsOneWidget);
      expect(find.textContaining('dd/MM/yyyy'), findsOneWidget);
      expect(find.textContaining('VND'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings_lang_en')));
      await tester.pumpAndSettle();

      expect(find.text('Display Language'), findsOneWidget);
      expect(find.text('Personal Profile'), findsWidgets);
      expect(find.textContaining('dd/MM/yyyy'), findsOneWidget);
      expect(find.textContaining('đ / VND'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('settings_lang_vi')));
      await tester.pumpAndSettle();

      expect(find.text('Ngôn ngữ hiển thị'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final size in const [
      Size(320, 568),
      Size(390, 844),
      Size(1024, 844),
      Size(1440, 900),
    ]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets(
          'SettingsScreen renders without overflow at ${size.width.toInt()}x${size.height.toInt()} scale=${scale}x in EN',
          (WidgetTester tester) async {
            SharedPreferences.setMockInitialValues({'app_locale_code': 'en'});
            AppLocaleStore.currentLocale = AppLocaleStore.english;
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  authStateProvider.overrideWith(
                    _TestAuthenticatedNotifier.new,
                  ),
                  dualRbacSessionProvider.overrideWith(
                    _TestClanHeadSessionNotifier.new,
                  ),
                ],
                child: const MaterialApp(
                  locale: Locale('en', 'US'),
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  home: SettingsScreen(),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('Display Language'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}

class _CapturingAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) _handler;
  _CapturingAdapter(this._handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);

  @override
  void close({bool force = false}) {}
}
