import 'package:dio/dio.dart';
import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:familyfund_app/features/auth/data/models/auth_models.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:familyfund_app/features/auth/presentation/screens/register_creator_otp_screen.dart';
import 'package:familyfund_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeOtpRemoteDataSource extends AuthRemoteDataSource {
  final List<SendRegistrationOtpRequestDto> sentRequests = [];
  bool returnDebugOtp = false;

  _FakeOtpRemoteDataSource() : super(Dio());

  @override
  Future<SendRegistrationOtpResponseDto> sendRegistrationOtp(
    SendRegistrationOtpRequestDto request,
  ) async {
    sentRequests.add(request);
    final seq = sentRequests.length;
    return SendRegistrationOtpResponseDto(
      challengeId: 'CHG_$seq',
      maskedDestination: request.channel == 'EMAIL'
          ? 'ho***@gmail.com'
          : '036****03',
      channel: request.channel,
      expiresInSeconds: 300,
      debugOtpCode: returnDebugOtp ? '123456' : null,
    );
  }
}

class _SpyAuthNotifier extends AuthNotifier {
  final List<RegisterCreatorRequestDto> submittedRequests = [];
  Exception? errorToThrow;

  @override
  AuthState build() => const AuthState(status: AuthStatus.unauthenticated);

  @override
  Future<void> registerCreator(RegisterCreatorRequestDto request) async {
    submittedRequests.add(request);
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    state = const AuthState(status: AuthStatus.authenticated);
  }
}

void main() {
  group('RegisterCreator -> Dedicated OTP Screen flow', () {
    Future<void> fillRegistrationForm(
      WidgetTester tester, {
      String email = 'hoang@gmail.com',
    }) async {
      final fields = find.byType(TextFormField);
      // Order: [0] clanName, [1] ancestor, [2] origin, [3] year,
      // [4] fullName, [5] phone, [6] email, [7] password, [8] confirmPassword
      await tester.enterText(fields.at(0), 'Dòng Họ Nguyễn Minh');
      await tester.enterText(fields.at(4), 'Nguyễn Minh Hoàng');
      await tester.enterText(fields.at(5), '0362125103');
      if (email.isNotEmpty) {
        await tester.enterText(fields.at(6), email);
      }
      await tester.enterText(fields.at(7), 'Family@2026');
      await tester.enterText(fields.at(8), 'Family@2026');
    }

    testWidgets(
      'Submitting with Gmail navigates to OTP screen and auto-sends EMAIL OTP',
      (tester) async {
        final fakeDs = _FakeOtpRemoteDataSource();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialLocationProvider.overrideWithValue('/register-creator'),
              authRemoteDataSourceProvider.overrideWithValue(fakeDs),
            ],
            child: const FamilyFundApp(),
          ),
        );
        await tester.pumpAndSettle();

        await fillRegistrationForm(tester, email: 'hoang@gmail.com');

        final submitBtn = find.text('Đăng Ký & Xác Thực OTP');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Xác Minh Mã OTP'), findsOneWidget);
        expect(find.text('Nhập Mã Xác Thực OTP'), findsOneWidget);
        expect(fakeDs.sentRequests.length, 1);
        expect(fakeDs.sentRequests.first.channel, 'EMAIL');
        expect(fakeDs.sentRequests.first.destination, 'hoang@gmail.com');
        expect(
          find.text('Đã gửi mã OTP qua Email tới ho***@gmail.com'),
          findsOneWidget,
        );
        expect(find.textContaining('Chế độ dev'), findsNothing);
      },
    );

    testWidgets(
      'Submitting without Email navigates to OTP screen and auto-sends PHONE OTP',
      (tester) async {
        final fakeDs = _FakeOtpRemoteDataSource();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialLocationProvider.overrideWithValue('/register-creator'),
              authRemoteDataSourceProvider.overrideWithValue(fakeDs),
            ],
            child: const FamilyFundApp(),
          ),
        );
        await tester.pumpAndSettle();

        await fillRegistrationForm(tester, email: '');

        final submitBtn = find.text('Đăng Ký & Xác Thực OTP');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Xác Minh Mã OTP'), findsOneWidget);
        expect(fakeDs.sentRequests.length, 1);
        expect(fakeDs.sentRequests.first.channel, 'PHONE');
        expect(fakeDs.sentRequests.first.destination, '0362125103');
        expect(
          find.text('Đã gửi mã OTP qua SMS tới 036****03'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Switching channel on OTP screen sends new OTP and hides debug code when null',
      (tester) async {
        final fakeDs = _FakeOtpRemoteDataSource();
        const draft = RegisterCreatorDraft(
          clanName: 'Dòng Họ Nguyễn Minh',
          ancestorName: '',
          originLocation: 'Nam Định',
          establishedYear: 1850,
          fullName: 'Nguyễn Minh Hoàng',
          phoneNumber: '0362125103',
          email: 'hoang@gmail.com',
          password: 'Family@2026',
          gender: 'Female',
          generation: 1,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRemoteDataSourceProvider.overrideWithValue(fakeDs)],
            child: const MaterialApp(
              home: RegisterCreatorOtpScreen(draft: draft),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(fakeDs.sentRequests.length, 1);
        expect(fakeDs.sentRequests.first.channel, 'EMAIL');

        await tester.tap(find.text('SĐT (SMS)'));
        await tester.pumpAndSettle();

        expect(fakeDs.sentRequests.length, 2);
        expect(fakeDs.sentRequests.last.channel, 'PHONE');
        expect(fakeDs.sentRequests.last.destination, '0362125103');
        expect(find.textContaining('Chế độ dev'), findsNothing);
      },
    );

    testWidgets(
      'Invalid OTP keeps user on OTP screen; valid OTP navigates to /home',
      (tester) async {
        final fakeDs = _FakeOtpRemoteDataSource();
        final spyAuth = _SpyAuthNotifier()
          ..errorToThrow = Exception('Mã xác thực OTP không chính xác');
        const draft = RegisterCreatorDraft(
          clanName: 'Dòng Họ Nguyễn Minh',
          ancestorName: '',
          originLocation: 'Nam Định',
          establishedYear: 1850,
          fullName: 'Nguyễn Minh Hoàng',
          phoneNumber: '0362125103',
          email: 'hoang@gmail.com',
          password: 'Family@2026',
          gender: 'Male',
          generation: 1,
        );

        final router = GoRouter(
          initialLocation: '/register-creator/verify-otp',
          routes: [
            GoRoute(
              path: '/register-creator/verify-otp',
              builder: (_, _) => const RegisterCreatorOtpScreen(draft: draft),
            ),
            GoRoute(
              path: '/home',
              builder: (_, _) =>
                  const Scaffold(body: Center(child: Text('HOME_SCREEN'))),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRemoteDataSourceProvider.overrideWithValue(fakeDs),
              authStateProvider.overrideWith(() => spyAuth),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        final verifyBtn = find.text('Xác Minh & Vào Màn Hình Chính');
        await tester.enterText(find.byType(TextFormField), '999999');
        await tester.ensureVisible(verifyBtn);
        await tester.tap(verifyBtn);
        await tester.pumpAndSettle();

        expect(spyAuth.submittedRequests.length, 1);
        expect(spyAuth.submittedRequests.first.otpCode, '999999');
        expect(find.text('Mã xác thực OTP không chính xác'), findsWidgets);
        expect(find.text('HOME_SCREEN'), findsNothing);

        spyAuth.errorToThrow = null;
        await tester.enterText(find.byType(TextFormField), '654321');
        await tester.ensureVisible(verifyBtn);
        await tester.tap(verifyBtn);
        await tester.pumpAndSettle();

        expect(spyAuth.submittedRequests.length, 2);
        expect(spyAuth.submittedRequests.last.otpChallengeId, 'CHG_1');
        expect(spyAuth.submittedRequests.last.otpCode, '654321');
        expect(find.text('HOME_SCREEN'), findsOneWidget);
      },
    );

    test('resolveAppRouteRedirect allows unauthenticated /register-creator/verify-otp', () {
      final redirect = resolveAppRouteRedirect(
        path: '/register-creator/verify-otp',
        isDebugMode: false,
        auth: const AuthState(status: AuthStatus.unauthenticated),
        session: const DualRbacSession(
          accountId: '',
          memberId: '',
          fullName: '',
          branchName: '',
          globalRoles: {},
        ),
      );
      expect(redirect, isNull);
    });
  });
}
