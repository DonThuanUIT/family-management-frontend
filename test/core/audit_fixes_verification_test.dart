import 'package:familyfund_app/core/l10n/app_translator.dart';
import 'package:familyfund_app/core/utils/formatters.dart';
import 'package:familyfund_app/features/role/data/models/role_models.dart';
import 'package:familyfund_app/features/role/presentation/providers/role_providers.dart';
import 'package:familyfund_app/features/role/presentation/widgets/audit_log_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

class _FixedRoleManagementNotifier extends RoleManagementNotifier {
  final RoleManagementState _fixed;
  _FixedRoleManagementNotifier(this._fixed);

  @override
  RoleManagementState build() => _fixed;
}

void main() {
  test('AppFormatters.formatDateTime converts UTC timestamp to local time', () {
    final utcTime = DateTime.utc(2026, 11, 27, 8, 30);
    final expected = DateFormat('HH:mm - dd/MM/yyyy').format(utcTime.toLocal());

    expect(AppFormatters.formatDateTime(utcTime), expected);
  });

  testWidgets(
    'AuditLogTab renders non-ASSIGN/REVOKE action as generic activity',
    (WidgetTester tester) async {
      final log = AuditLogModel(
        auditId: 'AUD_OTHER_1',
        clanId: 'CLAN_1',
        actorAccountId: 'ACC_1',
        actorFullName: 'Nguyễn Trọng Hoàng',
        targetMemberId: 'MEM_1',
        targetFullName: 'Giỗ Tổ 2026',
        actionType: 'STATUS_CHANGE',
        roleCode: '',
        roleDisplayName: '',
        scopeType: 'EVENT',
        scopeId: 'EVT_1',
        scopeName: 'Sự kiện Giỗ Tổ',
        description: 'Chuyển trạng thái',
        createdAt: DateTime.utc(2026, 11, 27, 8, 30).toLocal(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            roleManagementProvider.overrideWith(
              () => _FixedRoleManagementNotifier(
                RoleManagementState(auditLogs: [log]),
              ),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: AuditLogTab())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Thao tác khác'), findsOneWidget);
      expect(find.text('Thu Hồi Vai Trò'), findsNothing);
      expect(find.text('Chỉ Định Vai Trò'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test('English catalog translates restored and split audit/role labels', () {
    const en = Locale('en');
    expect(
      appTrForLocale('CỤ KHỞI TỔ • ĐỜI 1', en),
      'FOUNDING ANCESTOR • GEN 1',
    );
    expect(appTrForLocale('Sắp tới', en), 'Upcoming');
    expect(appTrForLocale('Đang có', en), 'Current');
    expect(appTrForLocale('Chưa có Trưởng chi', en), 'No Branch Head');
    expect(appTrForLocale(' đã thực hiện ', en), ' performed ');
  });
}
