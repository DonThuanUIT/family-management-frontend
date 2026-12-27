import 'package:flutter/material.dart';

import '../../../../core/l10n/app_translator.dart';
import '../../../../core/security/rbac_models.dart';
import '../../../event/data/models/event_models.dart';

/// Fixed catalogue from US-20 / the nine reports in the original specification.
class ReportDefinition {
  final String us, _title, route, _criteria, _access;
  final IconData icon;
  String get title => appTr(_title);
  String get criteria => appTr(_criteria);
  String get access => appTr(_access);
  const ReportDefinition(
    this.us,
    this._title,
    this.route,
    this._criteria,
    this._access,
    this.icon,
  );
  bool needsEventPermissions(DualRbacSession s) =>
      !s.isAdmin &&
      !s.isClanHead &&
      (us == 'US-66' || ((us == 'US-65' || us == 'US-67') && !s.isBranchHead));
  bool canOpen(DualRbacSession s, List<EventModel> events) {
    if (s.accountId.isEmpty) return false;
    final manager = s.isAdmin || s.isClanHead;
    final organizer = events.any(
      (e) => hasEventRole(s, e, includeTreasurer: false),
    );
    return switch (us) {
      'US-64' || 'US-14' => true,
      'US-65' =>
        manager ||
            s.isBranchHead ||
            events.any(
              (e) => !e.isClosed && hasEventRole(s, e, includeTreasurer: false),
            ),
      'US-67' => manager || s.isBranchHead || organizer,
      'US-66' =>
        manager ||
            events.any((e) => hasEventRole(s, e, includeTreasurer: true)),
      'US-68' => s.canViewContributionsListReport,
      'US-69' => s.canViewBranchContributionsReport,
      'US-70' => s.canViewFinancialVouchersReport,
      'US-71' => s.canViewAnnualFundFlowReport,
      _ => false,
    };
  }
}

bool hasEventRole(
  DualRbacSession session,
  EventModel event, {
  required bool includeTreasurer,
}) {
  if (session.memberId.isEmpty) return false;
  return event.personnel.any(
    (p) =>
        p.memberId == session.memberId &&
        (p.eventRole == 'HeadOfOrganizer' ||
            p.eventRole == 'OrganizerMember' ||
            (includeTreasurer && p.eventRole == 'EventTreasurer')),
  );
}

const reportCatalog = <ReportDefinition>[
  ReportDefinition(
    'US-64',
    'Cây gia phả',
    '/reports/genealogy',
    'Toàn dòng họ hoặc từng nhánh, gồm cả nhánh con.',
    'Thành viên cùng dòng họ',
    Icons.account_tree_outlined,
  ),
  ReportDefinition(
    'US-65',
    'Danh sách thành viên',
    '/reports/members',
    'Xem thành viên theo thế hệ hoặc theo nhánh.',
    'Trưởng tộc, Quản trị viên, Trưởng chi trong phạm vi phụ trách và Ban tổ chức',
    Icons.people_outline,
  ),
  ReportDefinition(
    'US-66',
    'Danh sách người đăng ký tham dự',
    '/reports/attendance',
    'Xem người và gia đình đã đăng ký theo sự kiện và nhánh.',
    'Trưởng tộc, Quản trị viên, Ban tổ chức và Thủ quỹ của sự kiện',
    Icons.groups_outlined,
  ),
  ReportDefinition(
    'US-67',
    'Tiến độ công việc',
    '/reports/task-progress',
    'Xem việc đã xong, đang làm và quá hạn theo sự kiện.',
    'Trưởng tộc, Quản trị viên, Trưởng chi trong phạm vi phụ trách và Ban tổ chức của sự kiện',
    Icons.task_alt,
  ),
  ReportDefinition(
    'US-68',
    'Đóng góp tiền mặt và hiện vật',
    '/reports/contributions-list',
    'Sự kiện, nhánh và các bộ lọc hiện có',
    'Quyền truy cập hiện tại: Trưởng tộc / Trưởng chi / Quản trị viên',
    Icons.volunteer_activism_outlined,
  ),
  ReportDefinition(
    'US-69',
    'Đóng góp theo nhánh gia đình',
    '/reports/branch-contributions',
    'Sự kiện hoặc năm; nhánh gia đình',
    'Quyền truy cập hiện tại: Trưởng tộc / Trưởng chi / Quản trị viên',
    Icons.pie_chart_outline,
  ),
  ReportDefinition(
    'US-70',
    'Phiếu tạm ứng, thu và chi',
    '/reports/financial-vouchers',
    'Sự kiện và loại chứng từ',
    'Quyền truy cập hiện tại: Trưởng tộc / Trưởng chi / Quản trị viên',
    Icons.request_quote_outlined,
  ),
  ReportDefinition(
    'US-14',
    'Thu chi minh bạch sau sự kiện',
    '/reports/transparency',
    'Sự kiện đã khóa sổ; chỉ đọc',
    'Thành viên cùng dòng họ',
    Icons.verified_outlined,
  ),
  ReportDefinition(
    'US-71',
    'Thu chi và số dư quỹ qua các năm',
    '/reports/annual-fund-flow',
    'Khoảng năm',
    'Quyền truy cập hiện tại: Trưởng tộc / Quản trị viên',
    Icons.show_chart,
  ),
];
