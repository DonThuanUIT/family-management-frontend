import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/widgets/heritage_bronze_drum_background.dart';
import 'package:familyfund_app/features/auth/data/datasources/biometric_session_storage.dart';
import 'package:familyfund_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _EnrolledBiometricStorage extends BiometricSessionStorage {
  @override
  bool get isSupported => true;

  @override
  Future<bool> isEnabled() async => true;
}

void main() {
  testWidgets(
    'LoginScreen renders empty fields without hardcoded credentials (#273)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialLocationProvider.overrideWithValue('/login')],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đăng Nhập Gia Tộc'), findsOneWidget);
      expect(find.text('Số điện thoại hoặc Email *'), findsOneWidget);
      expect(find.text('Mật khẩu *'), findsOneWidget);
      expect(find.text('0901234567'), findsNothing);
      expect(find.text('123456'), findsNothing);
      expect(find.text('Đăng Nhập Vào Dòng Họ'), findsOneWidget);
      expect(find.text('Quên mật khẩu?'), findsOneWidget);
      expect(find.byIcon(Icons.fingerprint), findsNothing);
      expect(
        find.text('Đăng Ký Khởi Lập Dòng Họ Mới (Trưởng Tộc)'),
        findsOneWidget,
      );
      expect(
        find.text('Gia Nhập Bằng Mã Mời Gia Tộc (Thành Viên)'),
        findsOneWidget,
      );
      expect(
        find.text('Xem trang giới thiệu & hướng dẫn đăng ký'),
        findsOneWidget,
      );
      expect(find.text('Đăng Ký'), findsOneWidget);
    },
  );

  testWidgets('LoginScreen offers biometric login on an enrolled device', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue('/login'),
          biometricSessionStorageProvider.overrideWithValue(
            _EnrolledBiometricStorage(),
          ),
        ],
        child: const FamilyFundApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập bằng sinh trắc học'), findsOneWidget);
    expect(find.text('Bật sinh trắc học trên thiết bị này'), findsNothing);
  });

  testWidgets(
    'LoginScreen navigates to RegisterCreatorScreen when clicking register button',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialLocationProvider.overrideWithValue('/login')],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      final registerBtn = find.text(
        'Đăng Ký Khởi Lập Dòng Họ Mới (Trưởng Tộc)',
      );
      await tester.ensureVisible(registerBtn);
      await tester.tap(registerBtn);
      await tester.pumpAndSettle();

      expect(find.text('Khởi Lập Dòng Họ'), findsOneWidget);
      expect(find.text('1. Thông Tin Dòng Họ'), findsOneWidget);
    },
  );

  testWidgets(
    'InviteCodeScreen renders manual code input without fake QR trigger',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/invite-code'),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Thư Mời Gia Tộc'), findsOneWidget);
      expect(find.text('Nhập Mã Tham Gia Dòng Họ'), findsOneWidget);
      expect(find.text('Mã Gia Tộc (Bắt buộc) *'), findsOneWidget);
      expect(find.text('Quét mã QR Thư Mời Gia Tộc'), findsNothing);
      expect(find.text('Kiểm tra'), findsOneWidget);
    },
  );

  testWidgets(
    'RegisterMemberScreen renders full name, phone, password and security assurance',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/register-member'),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SỔ VÀNG GIA TỘC'), findsOneWidget);
      expect(find.text('Ghi Tên Vào Gia Phả'), findsWidgets);
      expect(find.text('Họ và tên khai sinh *'), findsOneWidget);
      expect(find.text('Số điện thoại liên lạc *'), findsOneWidget);
      expect(find.text('Mật khẩu bảo vệ tài khoản *'), findsOneWidget);
      expect(find.text('Nhập lại mật khẩu *'), findsOneWidget);
      expect(find.text('Hoàn tất đăng ký & Vào dòng họ'), findsOneWidget);
      expect(
        find.text(
          'Quyền bảo vệ danh dự & sự minh bạch của dòng họ được đảm bảo.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('RegisterCreatorScreen renders clan and creator fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue('/register-creator'),
        ],
        child: const FamilyFundApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Khởi Lập Dòng Họ'), findsOneWidget);
    expect(find.text('Quyền Hạn Trưởng Tộc (Clan Head)'), findsOneWidget);
    expect(find.text('1. Thông Tin Dòng Họ'), findsOneWidget);
    expect(find.text('2. Thông Tin Trưởng Tộc'), findsOneWidget);
    expect(find.text('Đăng Ký & Xác Thực OTP'), findsOneWidget);
    expect(find.byType(HeritageBronzeDrumBackground), findsWidgets);
    expect(find.text('Mô tả / Lời răn dạy của dòng họ'), findsNothing);
    // Inline OTP and 'Khác' gender removed; Male/Female icons share one row with Date of Birth
    expect(find.text('Xác thực OTP *'), findsNothing);
    expect(find.text('Gửi mã OTP'), findsNothing);
    expect(find.text('Khác'), findsNothing);
    expect(find.byKey(const ValueKey('gender_male_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('gender_female_btn')), findsOneWidget);
    expect(find.text('Ngày sinh'), findsOneWidget);

    final maleTop = tester
        .getCenter(find.byKey(const ValueKey('gender_male_btn')))
        .dy;
    final dobTop = tester.getCenter(find.text('Ngày sinh')).dy;
    expect((maleTop - dobTop).abs(), lessThan(24.0));
  });
}
