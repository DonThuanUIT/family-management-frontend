import 'package:go_router/go_router.dart';

import '../screens/report_hub_screen.dart';
import '../screens/transparency_report_entry_screen.dart';
import '../screens/operational_report_screens.dart';
import '../screens/attendance_report_screen.dart';
import '../screens/contributions_list_report_screen.dart';
import '../screens/branch_contributions_report_screen.dart';
import '../screens/financial_vouchers_report_screen.dart';
import '../screens/annual_fund_flow_report_screen.dart';

/// US-20 routes reuse report screens and their existing filters.
List<RouteBase> buildReportRoutes() => [
  GoRoute(
    path: '/reports',
    builder: (context, state) => const ReportHubScreen(),
  ),
  GoRoute(
    path: '/reports/transparency',
    builder: (context, state) => ReportEntryGuard(
      us: 'US-14',
      child: TransparencyReportEntryScreen(
        initialEventId: state.uri.queryParameters['eventId'],
      ),
    ),
  ),
  GoRoute(
    path: '/reports/genealogy',
    builder: (context, state) => const ReportEntryGuard(
      us: 'US-64',
      child: OperationalReportScreen(kind: 'genealogy'),
    ),
  ),
  GoRoute(
    path: '/reports/members',
    builder: (context, state) => const ReportEntryGuard(
      us: 'US-65',
      child: OperationalReportScreen(kind: 'members'),
    ),
  ),
  GoRoute(
    path: '/reports/task-progress',
    builder: (context, state) => const ReportEntryGuard(
      us: 'US-67',
      child: OperationalReportScreen(kind: 'task-progress'),
    ),
  ),
  GoRoute(
    path: '/reports/attendance',
    name: 'attendance-report',
    builder: (context, state) => ReportEntryGuard(
      us: 'US-66',
      child: AttendanceReportScreen(
        initialEventId: state.uri.queryParameters['eventId'],
      ),
    ),
  ),

  // Báo cáo Danh sách Đóng góp Sự kiện / Bảng Kê Công Đức tổng hợp (US-68)
  GoRoute(
    path: '/reports/contributions-list',
    name: 'contributions-list-report',
    builder: (context, state) {
      final eventId = state.uri.queryParameters['eventId'];
      final branchId = state.uri.queryParameters['branchId'];
      return ReportEntryGuard(
        us: 'US-68',
        child: ContributionsListReportScreen(
          initialEventId: eventId,
          initialBranchId: branchId,
        ),
      );
    },
  ),

  // Báo cáo Đóng góp theo Nhánh Gia đình tổng hợp (US-69)
  GoRoute(
    path: '/reports/branch-contributions',
    name: 'branch-contributions-report',
    builder: (context, state) {
      final eventId = state.uri.queryParameters['eventId'];
      final year = int.tryParse(state.uri.queryParameters['year'] ?? '');
      final branchId = state.uri.queryParameters['branchId'];
      return ReportEntryGuard(
        us: 'US-69',
        child: BranchContributionsReportScreen(
          initialEventId: eventId,
          initialYear: year,
          initialBranchId: branchId,
        ),
      );
    },
  ),

  // Báo cáo Chứng từ Tài chính Sự kiện tổng hợp (US-70)
  GoRoute(
    path: '/reports/financial-vouchers',
    name: 'financial-vouchers-report',
    builder: (context, state) {
      final eventId = state.uri.queryParameters['eventId'];
      final voucherType = state.uri.queryParameters['voucherType'];
      return ReportEntryGuard(
        us: 'US-70',
        child: FinancialVouchersReportScreen(
          initialEventId: eventId,
          initialVoucherType: voucherType,
        ),
      );
    },
  ),

  // Báo cáo Sức khỏe Tài chính Dòng họ nhiều năm (US-71)
  GoRoute(
    path: '/reports/annual-fund-flow',
    name: 'annual-fund-flow-report',
    builder: (context, state) {
      final fromYear = int.tryParse(
        state.uri.queryParameters['fromYear'] ?? '',
      );
      final toYear = int.tryParse(state.uri.queryParameters['toYear'] ?? '');
      return ReportEntryGuard(
        us: 'US-71',
        child: AnnualFundFlowReportScreen(
          initialFromYear: fromYear,
          initialToYear: toYear,
        ),
      );
    },
  ),
];
