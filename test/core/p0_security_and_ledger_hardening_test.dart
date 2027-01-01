import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:familyfund_app/core/error/failures.dart';
import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/core/storage/secure_token_storage.dart';
import 'package:familyfund_app/core/widgets/error_message_box.dart';
import 'package:familyfund_app/features/auth/data/models/auth_models.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:familyfund_app/features/finance/data/models/immutable_ledger_integrity_models.dart';
import 'package:familyfund_app/features/finance/data/models/ledger_adjustment_models.dart';
import 'package:familyfund_app/features/finance/data/models/ledger_annual_audit_models.dart';
import 'package:familyfund_app/features/finance/data/repositories/ledger_repository_impl.dart';
import 'package:familyfund_app/features/finance/domain/repositories/ledger_repository.dart';
import 'package:familyfund_app/features/finance/presentation/providers/ledger_annual_audit_providers.dart';
import 'package:familyfund_app/features/finance/presentation/screens/review_ledger_adjustment_screen.dart';
import 'package:familyfund_app/features/finance/presentation/widgets/immutable_ledger_widgets.dart';
import 'package:familyfund_app/features/finance/presentation/widgets/review_decision_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryTokenStorage extends SecureTokenStorage {
  String? accessToken;
  String? refreshToken;
  final String? clanId = 'CLAN_TEST';
  int clearCount = 0;
  int sessionChangeCount = 0;

  _InMemoryTokenStorage({this.accessToken, this.refreshToken})
    : super(const FlutterSecureStorage());

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<String?> getActiveClanId() async => clanId;

  @override
  Future<void> saveRefreshedTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    this.accessToken = accessToken;
    if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      this.refreshToken = refreshToken;
    }
  }

  @override
  Future<void> clearAll() async {
    clearCount++;
    accessToken = null;
    refreshToken = null;
    sessionChangeCount++;
  }
}

class _FakeHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _FakeHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

class _FixedRbacNotifier extends DualRbacSessionNotifier {
  final DualRbacSession _fixed;
  _FixedRbacNotifier(this._fixed);

  @override
  DualRbacSession build() => _fixed;
}

class _MakerCheckerLedgerRepository implements LedgerRepository {
  final List<LedgerHistoryItemModel> ledgerItems;
  final List<LedgerAdjustmentRequestModel> adjustmentItems;

  _MakerCheckerLedgerRepository({
    required this.ledgerItems,
    required this.adjustmentItems,
  });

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
  }) async {
    return LedgerHistoryPageModel(
      clanId: 'CLAN_01',
      items: ledgerItems,
      page: page,
      size: size,
      totalElements: ledgerItems.length,
      totalPages: 1,
      summary: const LedgerFlowSummaryModel(currentFundBalance: 100000000),
    );
  }

  @override
  Future<LedgerIntegrityReportModel> verifyLedgerIntegrity() async {
    return LedgerIntegrityReportModel(
      clanId: 'CLAN_01',
      valid: true,
      totalEntries: ledgerItems.length,
      verifiedEntries: ledgerItems.length,
      verifiedAt: DateTime(2026, 11, 27),
    );
  }

  @override
  Future<LedgerHistoryItemModel> getTransactionDetail(
    String transactionId,
  ) async {
    return ledgerItems.firstWhere((e) => e.transactionId == transactionId);
  }

  @override
  Future<List<LedgerAdjustmentRequestModel>> searchAdjustmentRequests({
    String? originalTransactionId,
    LedgerAdjustmentStatusEnum? status,
  }) async {
    return adjustmentItems;
  }

  @override
  Future<LedgerAdjustmentRequestModel> getAdjustmentRequestById(
    String requestId,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<ReviewLedgerAdjustmentResponseModel> reviewAdjustment(
    ReviewLedgerAdjustmentRequestDto request,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<Uint8List> downloadEvidenceBytes(String evidenceUrl) {
    throw UnimplementedError();
  }

  @override
  Future<LedgerAdjustmentRequestModel> proposeAdjustment(
    ProposeLedgerAdjustmentRequestDto request,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<LedgerEvidenceUploadResult> uploadEvidence({
    required Uint8List bytes,
    required String filename,
    String? originalTransactionId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<LedgerAnnualAuditModel> performAnnualAudit(
    AnnualLedgerAuditRequestDto request,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<List<LedgerAnnualAuditModel>> searchAnnualAudits({
    int? auditYear,
    LedgerAnnualAuditStatusEnum? status,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<LedgerAnnualAuditModel> getAnnualAuditById(String auditId) {
    throw UnimplementedError();
  }
}

void main() {
  group('#268 Error formatting & Failure.toString()', () {
    test('Failure.toString returns message instead of Instance of', () {
      const failure = BusinessInvariantFailure(
        message: 'Số dư Quỹ chung không đủ.',
        statusCode: 400,
      );
      expect(failure.toString(), 'Số dư Quỹ chung không đủ.');
      expect(formatErrorMessage(failure), 'Số dư Quỹ chung không đủ.');
      expect(
        formatErrorMessage(const ServerFailure(message: 'Lỗi hệ thống')),
        'Lỗi hệ thống',
      );
    });

    test(
      'formatErrorMessage parses UTF-8 List<int> JSON payload on DioException',
      () {
        final err = DioException(
          requestOptions: RequestOptions(path: '/ledger/review-adjustment'),
          response: Response(
            requestOptions: RequestOptions(path: '/ledger/review-adjustment'),
            statusCode: 400,
            data: utf8.encode('{"message":"Mật khẩu xác nhận không đúng"}'),
          ),
        );
        expect(formatErrorMessage(err), 'Mật khẩu xác nhận không đúng');
      },
    );
  });

  group('#268 AuthInterceptor coalesced 401 refresh & session expiry', () {
    test('Coalesces concurrent 401 responses into a single refresh-token call and retries', () async {
      final storage = _InMemoryTokenStorage(
        accessToken: 'expired-jwt',
        refreshToken: 'valid-refresh',
      );
      var refreshCalls = 0;
      var expiredCallbacks = 0;

      final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'));
      refreshDio.httpClientAdapter = _FakeHttpAdapter((options) async {
        refreshCalls++;
        expect(options.path, 'auth/refresh-token');
        expect(options.headers['X-Clan-Id'], 'CLAN_TEST');
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'data': {
              'accessToken': 'fresh-jwt',
              'refreshToken': 'fresh-refresh',
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'));
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        final authHeader = options.headers['Authorization'];
        if (authHeader == 'Bearer fresh-jwt') {
          return ResponseBody.fromString(
            jsonEncode({'ok': true, 'path': options.path}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode({'message': 'Expired token'}),
          401,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      dio.interceptors.add(
        AuthInterceptor(
          dio,
          storage,
          refreshDio: refreshDio,
          onSessionExpired: () async {
            expiredCallbacks++;
          },
        ),
      );

      final responses = await Future.wait([
        dio.get<Map<String, dynamic>>('events'),
        dio.get<Map<String, dynamic>>('members'),
      ]);

      expect(refreshCalls, 1);
      expect(expiredCallbacks, 0);
      expect(storage.sessionChangeCount, 0);
      expect(storage.accessToken, 'fresh-jwt');
      expect(storage.refreshToken, 'fresh-refresh');
      expect(responses[0].data?['path'], 'events');
      expect(responses[1].data?['path'], 'members');
    });

    test(
      'Clears storage and triggers session expiry when refresh fails',
      () async {
        final storage = _InMemoryTokenStorage(
          accessToken: 'expired-jwt',
          refreshToken: 'revoked-refresh',
        );
        var expiredCallbacks = 0;

        final refreshDio = Dio(
          BaseOptions(baseUrl: 'http://localhost/api/v1/'),
        );
        refreshDio.httpClientAdapter = _FakeHttpAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Refresh token expired'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'));
        dio.httpClientAdapter = _FakeHttpAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Unauthorized'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });
        dio.interceptors.add(
          AuthInterceptor(
            dio,
            storage,
            refreshDio: refreshDio,
            onSessionExpired: () async {
              expiredCallbacks++;
            },
          ),
        );

        await expectLater(
          dio.get<dynamic>('ledger'),
          throwsA(isA<DioException>()),
        );
        expect(storage.clearCount, 1);
        expect(storage.accessToken, isNull);
        expect(expiredCallbacks, 1);
      },
    );

    test('Public login 401 skips refresh and session expiry', () async {
      final storage = _InMemoryTokenStorage(refreshToken: 'valid-refresh');
      var refreshCalls = 0;
      var expiredCallbacks = 0;

      final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'));
      refreshDio.httpClientAdapter = _FakeHttpAdapter((_) async {
        refreshCalls++;
        return ResponseBody.fromString('{}', 200);
      });

      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'));
      dio.httpClientAdapter = _FakeHttpAdapter((_) async {
        return ResponseBody.fromString(
          jsonEncode({'message': 'Sai mật khẩu'}),
          401,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      dio.interceptors.add(
        AuthInterceptor(
          dio,
          storage,
          refreshDio: refreshDio,
          onSessionExpired: () async {
            expiredCallbacks++;
          },
        ),
      );

      await expectLater(
        dio.post<dynamic>('auth/login', data: {}),
        throwsA(isA<DioException>()),
      );
      expect(refreshCalls, 0);
      expect(expiredCallbacks, 0);
    });
  });

  group('#268 Router auth & per-route RBAC redirects', () {
    const emptySession = DualRbacSession(
      accountId: '',
      memberId: '',
      fullName: '',
      branchName: '',
      globalRoles: {},
    );
    const memberSession = DualRbacSession(
      accountId: 'ACC_MEM',
      memberId: 'MEM_10',
      fullName: 'Thành Viên',
      branchName: 'Chi 1',
      globalRoles: {SystemRole.roleMember},
    );
    const clanHeadSession = DualRbacSession(
      accountId: 'ACC_HEAD',
      memberId: 'MEM_01',
      fullName: 'Trưởng Tộc',
      branchName: 'Chi Gốc',
      globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
    );
    const adminSession = DualRbacSession(
      accountId: 'ACC_ADMIN',
      memberId: 'MEM_00',
      fullName: 'Quản Trị',
      branchName: 'Chi Gốc',
      globalRoles: {SystemRole.roleAdmin},
    );
    final eventTreasurerSession = const DualRbacSession(
      accountId: 'ACC_TR',
      memberId: 'MEM_03',
      fullName: 'Thủ Quỹ Sự Kiện',
      branchName: 'Chi 2',
      globalRoles: {SystemRole.roleMember},
      eventRolesByEventId: {
        'EVT_1': [
          EventPermissionContext(
            eventId: 'EVT_1',
            role: EventContextualRole.eventTreasurer,
            eventStatus: EventLifecycleStatus.ended,
          ),
        ],
      },
    );
    const unauth = AuthState(status: AuthStatus.unauthenticated);
    const authed = AuthState(
      status: AuthStatus.authenticated,
      user: AuthTokenResponseDto(
        accessToken: 'jwt',
        refreshToken: 'ref',
        tokenType: 'Bearer',
        expiresIn: 3600,
        accountId: 'ACC_1',
        phoneNumber: '0900000001',
        fullName: 'User',
        roles: ['ROLE_MEMBER'],
      ),
    );

    test('Blocks unauthenticated navigation to protected routes and hides /auth outside debug', () {
      expect(
        resolveAppRouteRedirect(
          path: '/roles',
          isDebugMode: true,
          auth: unauth,
          session: emptySession,
        ),
        '/login',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/ledger',
          isDebugMode: true,
          auth: unauth,
          session: emptySession,
        ),
        '/login',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/forgot-password',
          isDebugMode: false,
          auth: unauth,
          session: emptySession,
        ),
        isNull,
      );
      expect(
        resolveAppRouteRedirect(
          path: '/auth',
          isDebugMode: false,
          auth: authed,
          session: clanHeadSession,
        ),
        '/login',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/auth',
          isDebugMode: true,
          auth: unauth,
          session: emptySession,
        ),
        isNull,
      );
    });

    test('Enforces global and contextual RBAC redirects', () {
      expect(
        resolveAppRouteRedirect(
          path: '/roles',
          isDebugMode: false,
          auth: authed,
          session: memberSession,
        ),
        '/home',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/admin/backups',
          isDebugMode: false,
          auth: authed,
          session: clanHeadSession,
        ),
        '/home',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/admin/backups',
          isDebugMode: false,
          auth: authed,
          session: adminSession,
        ),
        isNull,
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/ledger/review-adjustments',
          isDebugMode: false,
          auth: authed,
          session: memberSession,
        ),
        '/finance/ledger',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/ledger/review-adjustments',
          isDebugMode: false,
          auth: authed,
          session: clanHeadSession,
        ),
        isNull,
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/disbursements/propose',
          isDebugMode: false,
          auth: authed,
          session: eventTreasurerSession,
        ),
        isNull,
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/disbursements/review',
          isDebugMode: false,
          auth: authed,
          session: eventTreasurerSession,
        ),
        '/finance/ledger',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/disbursements/review',
          isDebugMode: false,
          auth: authed,
          session: const DualRbacSession(
            accountId: 'ACC_ADM',
            memberId: 'MEM_ADM',
            fullName: 'System Admin',
            branchName: 'Chi Gốc',
            globalRoles: {SystemRole.roleAdmin},
          ),
        ),
        '/finance/ledger',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/disbursements/review',
          isDebugMode: false,
          auth: authed,
          session: clanHeadSession,
        ),
        isNull,
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/ledger/annual-audit',
          isDebugMode: false,
          auth: authed,
          session: const DualRbacSession(
            accountId: 'ACC_MEM',
            memberId: 'MEM_MEM',
            fullName: 'Member',
            branchName: 'Chi 2',
            globalRoles: {SystemRole.roleMember},
          ),
        ),
        '/finance/ledger',
      );
      expect(
        resolveAppRouteRedirect(
          path: '/finance/ledger/annual-audit',
          isDebugMode: false,
          auth: authed,
          session: clanHeadSession,
        ),
        isNull,
      );
    });
  });

  group('#269 Fail-closed SHA-256 & Maker-Checker + Password Confirm', () {
    test(
      'LedgerAnnualAuditState fails closed when integrityReport is null',
      () {
        const state = LedgerAnnualAuditState(selectedYear: 2026);
        expect(state.isShaValid, isFalse);
        expect(state.isPreFlightBlocked, isTrue);
      },
    );

    testWidgets(
      'ImmutableLedgerHeritageBanner displays unverified state when report is null',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ImmutableLedgerHeritageBanner(
                report: null,
                totalElements: 5,
                isAuditing: false,
                onRunAudit: () {},
              ),
            ),
          ),
        );
        expect(find.text('Chưa xác minh SHA-256'), findsOneWidget);
        expect(find.textContaining('Bất biến'), findsNothing);
      },
    );

    testWidgets(
      'Maker-Checker disables Approve and Reject when session account matches proposer',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final repo = _MakerCheckerLedgerRepository(
          ledgerItems: [
            LedgerHistoryItemModel(
              transactionId: 'LDG_1',
              clanId: 'CLAN_01',
              transactionType: LedgerTransactionTypeEnum.surplusTransfer,
              amount: 100000000,
              runningBalance: 100000000,
              description: 'Chuyển thặng dư',
              createdAt: DateTime(2026, 11, 25),
              netAdjustedAmount: 100000000,
            ),
          ],
          adjustmentItems: [
            LedgerAdjustmentRequestModel(
              requestId: 'LAR_SELF_01',
              originalTransactionId: 'LDG_1',
              clanId: 'CLAN_01',
              originalTransactionType:
                  LedgerTransactionTypeEnum.surplusTransfer,
              originalTransactionAmount: 100000000,
              proposedAdjustmentAmount: 5000000,
              adjustmentReason: 'Tự lập đề xuất để kiểm thử Maker-Checker.',
              proposedByAccountId: 'ACC_TRUONG_TOC',
              approvalStatus: LedgerAdjustmentStatusEnum.pending,
              createdAt: DateTime(2026, 11, 27),
            ),
          ],
        );

        const sameAccountSession = DualRbacSession(
          accountId: 'ACC_TRUONG_TOC',
          memberId: 'MEM_01',
          fullName: 'Trưởng Tộc',
          branchName: 'Chi Gốc',
          globalRoles: {SystemRole.roleClanHead},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ledgerRepositoryProvider.overrideWithValue(repo),
              dualRbacSessionProvider.overrideWith(
                () => _FixedRbacNotifier(sameAccountSession),
              ),
            ],
            child: const MaterialApp(home: ReviewLedgerAdjustmentScreen()),
          ),
        );
        await tester.pumpAndSettle();

        final approveBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('approve_adjustment_button')),
        );
        final rejectBtn = tester.widget<OutlinedButton>(
          find.byKey(const Key('reject_adjustment_button')),
        );
        expect(approveBtn.onPressed, isNull);
        expect(rejectBtn.onPressed, isNull);
        expect(
          find.textContaining('Nguyên tắc kiểm soát chéo'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ApproveLedgerAdjustmentDialog requires confirmPassword before calling onConfirm',
      (tester) async {
        var confirmed = false;
        final request = LedgerAdjustmentRequestModel(
          requestId: 'LAR_OTHER_01',
          originalTransactionId: 'LDG_1',
          clanId: 'CLAN_01',
          originalTransactionType: LedgerTransactionTypeEnum.surplusTransfer,
          originalTransactionAmount: 100000000,
          proposedAdjustmentAmount: 5000000,
          adjustmentReason: 'Bổ sung thu quỹ.',
          proposedByAccountId: 'ACC_THU_QUY',
          approvalStatus: LedgerAdjustmentStatusEnum.pending,
          createdAt: DateTime(2026, 11, 27),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ApproveLedgerAdjustmentDialog(
                request: request,
                currentFundBalance: 100000000,
                onConfirm:
                    ({description, rejectionReason, confirmPassword}) async {
                      confirmed = true;
                      throw UnimplementedError();
                    },
              ),
            ),
          ),
        );

        await tester.tap(
          find.byKey(const Key('confirm_approve_adjustment_button')),
        );
        await tester.pumpAndSettle();

        expect(confirmed, isFalse);
        expect(
          find.textContaining('Vui lòng nhập mật khẩu xác thực'),
          findsOneWidget,
        );
      },
    );
  });
}
