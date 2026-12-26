import 'package:dio/dio.dart';
import 'package:familyfund_app/core/l10n/locale_provider.dart';
import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/core/theme/app_theme.dart';
import 'package:familyfund_app/features/auth/data/datasources/profile_remote_datasource.dart';
import 'package:familyfund_app/features/auth/data/models/auth_models.dart';
import 'package:familyfund_app/features/auth/data/models/profile_models.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:familyfund_app/features/finance/data/models/immutable_ledger_integrity_models.dart';
import 'package:familyfund_app/features/finance/data/models/ledger_adjustment_models.dart';
import 'package:familyfund_app/features/finance/data/models/ledger_annual_audit_models.dart';
import 'package:familyfund_app/features/finance/data/repositories/ledger_repository_impl.dart';
import 'package:familyfund_app/features/finance/domain/repositories/ledger_repository.dart';
import 'package:familyfund_app/features/finance/presentation/screens/immutable_ledger_screen.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/notification/presentation/providers/notification_providers.dart';
import 'package:familyfund_app/l10n/generated/app_localizations.dart';
import 'package:familyfund_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/event_fixtures.dart';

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
      roles: ['ROLE_CLAN_HEAD'],
    ),
  );
}

class _IdleNotificationListNotifier extends NotificationListNotifier {
  @override
  NotificationListState build() => const NotificationListState();
}

class _FakeProfileDataSource implements ProfileRemoteDataSource {
  @override
  Future<UserProfileDto> getMyProfile() async => UserProfileDto(
    accountId: 'ACC_HEAD',
    memberId: 'MEM_HEAD',
    clanId: 'CLAN_TEST',
    accountStatus: 'ACTIVE',
    roles: const ['ROLE_CLAN_HEAD'],
    phoneNumber: '0912345678',
    email: 'head@example.invalid',
    address: 'Hanoi',
    fullName: 'Nguyen Trong Hoang',
    dateOfBirth: DateTime(1975, 5, 15),
    gender: 'MALE',
    generation: 2,
    branchId: 'BR_ROOT',
    branchName: 'Chi Goc',
  );

  @override
  Future<UserProfileDto> updateContactProfile(
    UpdateContactProfileRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<void> changePassword(ChangePasswordRequestDto request) =>
      throw UnimplementedError();
}

class _FakeLedgerRepository implements LedgerRepository {
  static const _hash1 =
      '2ed2315728656968864bd1684e9c5a38d15734cc6e9b33e13ea020a100d8e5e1';
  static const _hash2 =
      'f5ca443d668b5adf5c58c21c7d55187b11db87544d10ca8ff61e14fe18cfe2ff';

  final List<LedgerHistoryItemModel> _items = [
    LedgerHistoryItemModel(
      transactionId: 'LDG20260002',
      clanId: 'CLAN_TEST',
      transactionType: LedgerTransactionTypeEnum.commonFundDisbursement,
      amount: -15000000,
      runningBalance: 85000000,
      description: 'Annual ancestor hall maintenance',
      createdByName: 'Nguyen Van Hung',
      approvedByName: 'Nguyen Trong Hoang',
      previousHash: _hash1,
      recordHash: _hash2,
      createdAt: DateTime(2026, 11, 27, 15, 40),
      netAdjustedAmount: -15000000,
    ),
    LedgerHistoryItemModel(
      transactionId: 'LDG20260001',
      clanId: 'CLAN_TEST',
      transactionType: LedgerTransactionTypeEnum.surplusTransfer,
      amount: 100000000,
      runningBalance: 100000000,
      description: 'Opening contribution for annual fund',
      createdByName: 'Nguyen Trong Hoang',
      approvedByName: 'Nguyen Trong Hoang',
      previousHash: '0' * 64,
      recordHash: _hash1,
      createdAt: DateTime(2026, 1, 10, 9, 0),
      netAdjustedAmount: 100000000,
    ),
  ];

  @override
  Future<LedgerHistoryPageModel> searchLedgerHistory({
    String? keyword,
    LedgerTransactionTypeEnum? transactionType,
    bool? onlyWithAdjustments,
    String sortDirection = 'DESC',
    String? from,
    String? to,
    int page = 0,
    int size = 20,
  }) async => LedgerHistoryPageModel(
    clanId: 'CLAN_TEST',
    items: _items,
    page: page,
    size: size,
    totalElements: _items.length,
    totalPages: 1,
    summary: LedgerFlowSummaryModel(
      currentFundBalance: 85000000,
      latestTransactionId: _items.first.transactionId,
      latestTransactionAt: _items.first.createdAt,
      openingBalanceBeforePeriod: 0,
      closingBalanceAtPeriodEnd: 85000000,
      filteredTransactionCount: _items.length,
      filteredTotalInflow: 100000000,
      filteredTotalOutflow: 15000000,
      filteredNetAmount: 85000000,
    ),
  );

  @override
  Future<LedgerIntegrityReportModel> verifyLedgerIntegrity() async =>
      LedgerIntegrityReportModel(
        clanId: 'CLAN_TEST',
        totalEntries: _items.length,
        verifiedEntries: _items.length,
        valid: true,
        latestTransactionId: _items.first.transactionId,
        latestRecordHash: _hash2,
        verifiedAt: DateTime(2026, 12, 24, 10, 0),
      );

  @override
  Future<LedgerHistoryItemModel> getTransactionDetail(
    String transactionId,
  ) async => _items.firstWhere((e) => e.transactionId == transactionId);

  @override
  Future<LedgerAdjustmentRequestModel> proposeAdjustment(
    ProposeLedgerAdjustmentRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<List<LedgerAdjustmentRequestModel>> searchAdjustmentRequests({
    String? originalTransactionId,
    LedgerAdjustmentStatusEnum? status,
  }) => throw UnimplementedError();

  @override
  Future<LedgerAdjustmentRequestModel> getAdjustmentRequestById(
    String requestId,
  ) => throw UnimplementedError();

  @override
  Future<ReviewLedgerAdjustmentResponseModel> reviewAdjustment(
    ReviewLedgerAdjustmentRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<LedgerEvidenceUploadResult> uploadEvidence({
    required Uint8List bytes,
    required String filename,
    String? originalTransactionId,
  }) => throw UnimplementedError();

  @override
  Future<Uint8List> downloadEvidenceBytes(String evidenceUrl) =>
      throw UnimplementedError();

  @override
  Future<LedgerAnnualAuditModel> performAnnualAudit(
    AnnualLedgerAuditRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<List<LedgerAnnualAuditModel>> searchAnnualAudits({
    int? auditYear,
    LedgerAnnualAuditStatusEnum? status,
  }) => throw UnimplementedError();

  @override
  Future<LedgerAnnualAuditModel> getAnnualAuditById(String auditId) =>
      throw UnimplementedError();
}

Dio _mockEventsDio() => Dio()
  ..interceptors.add(
    InterceptorsWrapper(
      onRequest: (request, handler) {
        final path = request.path;
        final Object? data;
        if (path == 'events') {
          data = testEvents.map((event) => event.toJson()).toList();
        } else if (path == 'branches/tree') {
          data = {
            'branchId': 'BR_ROOT',
            'clanName': 'Nguyen Family',
            'children': [],
          };
        } else if (path.endsWith('/notifications')) {
          data = [];
        } else if (path.startsWith('events/') &&
            !path.endsWith('/registrations/me')) {
          final eventId = path.split('/').last;
          final event = testEvents.firstWhere((e) => e.eventId == eventId);
          data = {
            ...event.toJson(),
            'personnel': event.personnel.map((m) => m.toJson()).toList(),
          };
        } else {
          data = null;
        }
        handler.resolve(
          Response(
            requestOptions: request,
            data: {'success': true, 'data': data},
          ),
        );
      },
    ),
  );

class _EnglishLocaleNotifier extends LocaleNotifier {
  @override
  Locale build() {
    AppLocaleStore.currentLocale = AppLocaleStore.english;
    return AppLocaleStore.english;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(_ensureBundledAppFontsLoaded);

  tearDown(() {
    AppLocaleStore.currentLocale = AppLocaleStore.vietnamese;
  });

  const viewports = [
    Size(320, 568),
    Size(390, 844),
    Size(1024, 844),
    Size(1440, 900),
  ];

  group('English locale layout without overflow', () {
    for (final size in viewports) {
      final label = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets('LoginScreen EN at $label', (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({'app_locale_code': 'en'});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appLocaleProvider.overrideWith(_EnglishLocaleNotifier.new),
              initialLocationProvider.overrideWithValue('/login'),
            ],
            child: const FamilyFundApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sign In to Clan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('HomeScreen EN at $label', (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({'app_locale_code': 'en'});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appLocaleProvider.overrideWith(_EnglishLocaleNotifier.new),
              initialLocationProvider.overrideWithValue('/home'),
              dualRbacSessionProvider.overrideWith(
                _TestClanHeadSessionNotifier.new,
              ),
              branchTreeProvider.overrideWith(
                (ref) => Future.value(
                  const BranchTreeNodeDto(
                    branchId: 'BR_ROOT',
                    clanId: 'CLAN_TEST',
                    branchName: 'Chi Goc',
                    clanName: 'Nguyen Family',
                    generationLevel: 1,
                    representativeId: 'MEM_HEAD',
                    representativeName: 'Nguyen Trong Hoang',
                    memberCount: 1,
                    children: [],
                  ),
                ),
              ),
              branchMembersProvider('BR_ROOT')
                  .overrideWith((ref) => Future.value(const [])),
            ],
            child: const FamilyFundApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });

      testWidgets('EventListScreen EN at $label', (WidgetTester tester) async {
        final dio = _mockEventsDio();
        addTearDown(dio.close);
        SharedPreferences.setMockInitialValues({'app_locale_code': 'en'});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appLocaleProvider.overrideWith(_EnglishLocaleNotifier.new),
              initialLocationProvider.overrideWithValue('/events'),
              dioClientProvider.overrideWithValue(dio),
              dualRbacSessionProvider.overrideWith(
                _TestClanHeadSessionNotifier.new,
              ),
            ],
            child: const FamilyFundApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });

      testWidgets('ImmutableLedgerScreen EN at $label', (
        WidgetTester tester,
      ) async {
        AppLocaleStore.currentLocale = AppLocaleStore.english;
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appLocaleProvider.overrideWith(_EnglishLocaleNotifier.new),
              ledgerRepositoryProvider.overrideWithValue(
                _FakeLedgerRepository(),
              ),
              dualRbacSessionProvider.overrideWith(
                _TestClanHeadSessionNotifier.new,
              ),
              notificationListProvider.overrideWith(
                _IdleNotificationListNotifier.new,
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en', 'US'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.lightTheme,
              home: const ImmutableLedgerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });

      testWidgets('MyProfileScreen EN at $label', (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({'app_locale_code': 'en'});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appLocaleProvider.overrideWith(_EnglishLocaleNotifier.new),
              profileRemoteDataSourceProvider.overrideWithValue(
                _FakeProfileDataSource(),
              ),
              authStateProvider.overrideWith(_TestAuthenticatedNotifier.new),
              dualRbacSessionProvider.overrideWith(
                _TestClanHeadSessionNotifier.new,
              ),
              initialLocationProvider.overrideWithValue('/profile'),
            ],
            child: const FamilyFundApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  });
}
