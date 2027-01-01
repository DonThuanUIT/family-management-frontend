import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_translator.dart';

/// 1. Vai trò Tĩnh Toàn cục (Global Static RBAC - lưu tại `SYSTEM_ROLE` & `ACCOUNT_ROLE`).
enum SystemRole {
  roleAdmin('ROLE_ADMIN', 'Quản trị hệ thống'),
  roleClanHead('ROLE_CLAN_HEAD', 'Trưởng tộc'),
  roleBranchHead('ROLE_BRANCH_HEAD', 'Trưởng chi'),
  roleMember('ROLE_MEMBER', 'Thành viên / Con cháu');

  final String code;
  final String _displayName;
  String get displayName => appTr(_displayName);
  const SystemRole(this.code, this._displayName);

  static SystemRole fromCode(String code) {
    return SystemRole.values.firstWhere(
      (e) => e.code == code,
      orElse: () => SystemRole.roleMember,
    );
  }
}

/// 2. Vai trò Động Theo Ngữ cảnh Sự kiện (Contextual Event RBAC - lưu tại `EVENT_PERSONNEL`).
enum EventContextualRole {
  headOfOrganizer('HeadOfOrganizer', 'Trưởng Ban Tổ Chức'),
  eventTreasurer('EventTreasurer', 'Thủ Quỹ Sự Kiện'),
  organizerMember('OrganizerMember', 'Thành Viên Ban Tổ Chức');

  final String code;
  final String _displayName;
  String get displayName => appTr(_displayName);
  const EventContextualRole(this.code, this._displayName);

  static EventContextualRole? fromCode(String? code) {
    if (code == null) return null;
    for (final role in EventContextualRole.values) {
      if (role.code == code) return role;
    }
    return null;
  }
}

/// Trạng thái vòng đời của Sự kiện (`EVENT.status`).
enum EventLifecycleStatus {
  draft('Draft', 'Bản nháp'),
  registrationOpen('RegistrationOpen', 'Đang mở đăng ký'),
  registrationClosed('RegistrationClosed', 'Đã chốt danh sách'),
  ongoing('Ongoing', 'Đang diễn ra'),
  ended('Ended', 'Đã kết thúc'),
  closed('Closed', 'Đã khóa sổ');

  final String code;
  final String _displayName;
  String get displayName => appTr(_displayName);
  const EventLifecycleStatus(this.code, this._displayName);

  static EventLifecycleStatus fromCode(String? code) =>
      tryFromCode(code) ?? EventLifecycleStatus.draft;

  static EventLifecycleStatus? tryFromCode(String? code) {
    final value = code?.trim().toLowerCase();
    for (final status in EventLifecycleStatus.values) {
      if (status.code.toLowerCase() == value) return status;
    }
    return null;
  }
}

/// A summary can omit personnel, whereas an explicit empty list revokes roles.
abstract interface class EventPersonnelSnapshot {
  bool get includesPersonnel;
}

/// Chế độ Không gian làm việc (Portal Workspace) hỗ trợ cả Mobile App lẫn Web App
/// cho phép chuyển đổi linh hoạt giữa 2 phân hệ:
/// - `memberPortal`: Phân hệ Thành viên / Con cháu
/// - `managementPortal`: Phân hệ Quản trị / Trưởng tộc / Ban Tổ Chức
enum PortalWorkspaceMode {
  memberPortal('Thành viên / Con cháu'),
  managementPortal('Quản trị / Trưởng tộc & BTC');

  final String _label;
  String get label => appTr(_label);
  const PortalWorkspaceMode(this._label);
}

/// Quyền hạn ngữ cảnh của người dùng trong một sự kiện cụ thể.
/// Tuân thủ Quy tắc B (.antigravityrules): Khi `eventStatus == closed`,
/// tự động khóa `effectiveReadOnly = true`.
class EventPermissionContext {
  final String eventId;
  final EventContextualRole role;
  final EventLifecycleStatus eventStatus;
  final bool isReadOnlyFlag;

  const EventPermissionContext({
    required this.eventId,
    required this.role,
    required this.eventStatus,
    this.isReadOnlyFlag = false,
  });

  /// Ràng buộc cứng Quy tắc B: Tự động chuyển sang Chế độ Chỉ đọc khi sự kiện Closed.
  bool get isEffectiveReadOnly =>
      isReadOnlyFlag || eventStatus == EventLifecycleStatus.closed;

  bool get canMutateEventFinance =>
      !isEffectiveReadOnly &&
      (role == EventContextualRole.eventTreasurer ||
          role == EventContextualRole.headOfOrganizer);

  bool get canManageEventTasks =>
      !isEffectiveReadOnly &&
      (role == EventContextualRole.headOfOrganizer ||
          role == EventContextualRole.organizerMember);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EventPermissionContext &&
        other.eventId == eventId &&
        other.role == role &&
        other.eventStatus == eventStatus &&
        other.isReadOnlyFlag == isReadOnlyFlag;
  }

  @override
  int get hashCode => Object.hash(eventId, role, eventStatus, isReadOnlyFlag);
}

/// Trạng thái phiên làm việc Dual-RBAC của người dùng hiện tại.
class DualRbacSession {
  final String accountId;
  final String memberId;
  final String fullName;
  final String branchName;
  final String clanName;
  final String? managedBranchId;
  final Set<SystemRole> globalRoles;
  final Map<String, List<EventPermissionContext>> eventRolesByEventId;
  final PortalWorkspaceMode activePortalMode;

  const DualRbacSession({
    required this.accountId,
    required this.memberId,
    required this.fullName,
    required this.branchName,
    this.clanName = '',
    this.managedBranchId,
    required this.globalRoles,
    this.eventRolesByEventId = const {},
    this.activePortalMode = PortalWorkspaceMode.memberPortal,
  });

  bool canEditMemberDemographics({
    required String branchId,
    String? representativeId,
  }) {
    if (accountId.isEmpty || branchId.isEmpty) return false;
    if (isClanHead) return true;
    return isBranchHead && memberId.isNotEmpty && representativeId == memberId;
  }

  bool get isClanHead => globalRoles.contains(SystemRole.roleClanHead);
  bool get isBranchHead => globalRoles.contains(SystemRole.roleBranchHead);
  bool get isAdmin => globalRoles.contains(SystemRole.roleAdmin);
  String? get branchId => managedBranchId;

  /// [US-23] Kiểm tra xem người dùng hiện tại có quyền thực hiện các thao tác quản trị
  /// (Thêm thành viên, Sửa chi nhánh, Điều chuyển) trên chi nhánh mục tiêu hay không.
  /// Ràng buộc nghiệp vụ:
  /// - Trưởng tộc (`ROLE_CLAN_HEAD`) & Quản trị hệ thống (`ROLE_ADMIN`): Toàn quyền trên mọi chi nhánh.
  /// - Trưởng chi (`ROLE_BRANCH_HEAD`): Chỉ được phép thao tác trong phạm vi chi mình đại diện / quản lý.
  /// - Thành viên thường (`ROLE_MEMBER`): Không có quyền quản trị chi.
  bool canManageBranch({
    required String branchId,
    String? representativeId,
    String? representativeName,
  }) {
    if (isAdmin || isClanHead) return true;
    if (!isBranchHead || branchId.trim().isEmpty) return false;
    // Họ tên chỉ dùng để hiển thị. Ưu tiên mã đại diện hiện tại của chi.
    final representative = representativeId?.trim();
    if (representative != null && representative.isNotEmpty) {
      return representative == memberId.trim();
    }
    return managedBranchId?.trim() == branchId.trim();
  }

  /// [US-23] Trả về lý do bị từ chối quyền để hiển thị Tooltip hoặc thông báo giải thích cho người dùng
  String? getBranchActionDeniedReason({
    required String branchId,
    String? representativeId,
    String? representativeName,
    String actionName = 'thao tác này',
  }) {
    if (canManageBranch(
      branchId: branchId,
      representativeId: representativeId,
      representativeName: representativeName,
    )) {
      return null;
    }
    if (isBranchHead) {
      return 'Thao tác bị giới hạn: Bạn chỉ có quyền $actionName trong phạm vi chi nhánh bạn đại diện quản lý.';
    }
    return 'Bạn cần quyền Trưởng tộc hoặc Trưởng chi nhánh để $actionName.';
  }

  /// Danh sách toàn bộ vai trò ngữ cảnh bất biến của người dùng trong một sự kiện.
  List<EventPermissionContext> rolesForEvent(String eventId) =>
      eventRolesByEventId[eventId] ?? const [];

  bool _closedForEvent(String? id) =>
      id != null &&
      rolesForEvent(id)
          .any((role) => role.eventStatus == EventLifecycleStatus.closed);

  Iterable<EventPermissionContext> get _allEventRoleContexts =>
      eventRolesByEventId.values.expand((ctxs) => ctxs);

  /// Kiểm tra người dùng có quyền truy cập Phân hệ Quản trị / Trưởng tộc / BTC hay không.
  bool get canAccessManagementPortal =>
      isAdmin || isClanHead || isBranchHead || _allEventRoleContexts.isNotEmpty;

  /// Quy tắc D / US-59: Trưởng tộc (`ROLE_CLAN_HEAD`) hoặc Quản trị viên (`ROLE_ADMIN`)
  /// có quyền phê duyệt / từ chối bút toán bù trừ Sổ cái bất biến
  /// (khớp `validateReviewerAuthorization` trên Backend).
  bool get canApproveLedgerAdjustment => isClanHead || isAdmin;

  /// Kiểm tra quyền Trưởng tộc / Quản trị viên thực hiện kiểm kê quỹ hằng năm & chốt số dư đầu kỳ.
  bool get canPerformAnnualLedgerAudit => isClanHead || isAdmin;

  /// [US-60] Kiểm tra quyền lập đề xuất chi Quỹ chung cho việc lớn
  /// (khớp `CommonFundDisbursementServiceImpl.validateProposerAuthorization`:
  /// ADMIN, CLAN_HEAD, BRANCH_HEAD hoặc thành viên giữ vai trò EventTreasurer).
  bool get canProposeCommonFundDisbursement {
    if (isAdmin || isClanHead || isBranchHead) return true;
    return _allEventRoleContexts.any(
      (ctx) => ctx.role == EventContextualRole.eventTreasurer,
    );
  }

  /// [US-60] Kiểm tra quyền Trưởng tộc / Admin ký duyệt chi Quỹ chung kèm xác thực mật khẩu.
  bool get canReviewCommonFundDisbursement => isClanHead;

  /// [US-15] Kiểm tra quyền đề xuất bút toán bù trừ Sổ cái Quỹ chung.
  /// Khớp `validateProposerAuthorization` trên Backend:
  /// - `ROLE_ADMIN` hoặc `ROLE_CLAN_HEAD`: Được phép đề xuất trên mọi bút toán.
  /// - `EventTreasurer` hoặc `HeadOfOrganizer` của sự kiện gắn với bút toán gốc
  ///   (kể cả khi sự kiện đã Closed, vì quyết toán/bù trừ diễn ra sau bế mạc).
  bool canProposeLedgerAdjustment({String? eventId}) {
    if (isAdmin || isClanHead) return true;
    if (eventId != null &&
        rolesForEvent(eventId).any(
          (ctx) =>
              ctx.role == EventContextualRole.eventTreasurer ||
              ctx.role == EventContextualRole.headOfOrganizer,
        )) {
      return true;
    }
    return false;
  }

  /// Kiểm tra người dùng có vai trò tối thiểu để truy cập màn hình Lập Đề Xuất Bù Trừ Sổ Cái hay không.
  bool get canAccessLedgerAdjustmentProposal {
    if (isAdmin || isClanHead) return true;
    return _allEventRoleContexts.any(
      (ctx) =>
          ctx.role == EventContextualRole.eventTreasurer ||
          ctx.role == EventContextualRole.headOfOrganizer,
    );
  }

  /// Quy tắc A & Luồng 1: Trưởng tộc hoặc Trưởng chi duyệt đơn gia nhập & sinh mã mời.
  bool get canReviewBranchJoinRequests => isClanHead || isBranchHead || isAdmin;

  /// Kiểm tra người dùng có quyền quản lý công việc sự kiện (US-07) hay không.
  /// Ràng buộc cứng: Sự kiện chưa Closed VÀ (là Quản trị viên, Trưởng tộc, hoặc giữ vai trò HeadOfOrganizer/OrganizerMember trong ban tổ chức sự kiện).
  bool canManageTasks({
    required bool isClosed,
    List<dynamic>? personnel,
    String? eventId,
  }) {
    if (isClosed) return false;
    if (isAdmin || isClanHead) return true;
    if (eventId != null &&
        rolesForEvent(eventId).any((ctx) => ctx.canManageEventTasks)) {
      return true;
    }
    if (_closedForEvent(eventId)) return false;
    if (personnel != null) {
      for (final p in personnel) {
        final pMemberId = p is Map ? p['memberId'] : (p.memberId as String?);
        final pRole = p is Map ? p['eventRole'] : (p.eventRole as String?);
        final pReadOnly = p is Map
            ? p['isReadOnly'] == true
            : (p.isReadOnly == true);
        if (pMemberId == memberId && !pReadOnly) {
          if (pRole == 'HeadOfOrganizer' || pRole == 'OrganizerMember') {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// Quyền khởi tạo sự kiện mới hoặc chỉ định nhân sự BTC/Thủ quỹ sự kiện:
  /// Chỉ Trưởng tộc (`ROLE_CLAN_HEAD`) hoặc Quản trị hệ thống (`ROLE_ADMIN`).
  bool get canManageEventLifecycleAndPersonnel => isAdmin || isClanHead;

  /// Kiểm tra người dùng có quyền điều hành sự kiện (Cập nhật lịch trình, chuyển trạng thái vòng đời) hay không.
  /// Ràng buộc: Trưởng tộc (`ROLE_CLAN_HEAD`), Quản trị hệ thống (`ROLE_ADMIN`), hoặc Trưởng BTC (`HeadOfOrganizer`).
  bool canOperateEvent({List<dynamic>? personnel, String? eventId}) {
    if (isAdmin || isClanHead) return true;
    if (eventId != null &&
        rolesForEvent(eventId).any(
          (ctx) =>
              !ctx.isEffectiveReadOnly &&
              ctx.role == EventContextualRole.headOfOrganizer,
        )) {
      return true;
    }
    if (_closedForEvent(eventId)) return false;
    if (personnel != null) {
      for (final p in personnel) {
        final pMemberId = p is Map ? p['memberId'] : (p.memberId as String?);
        final pRole = p is Map ? p['eventRole'] : (p.eventRole as String?);
        final pReadOnly = p is Map
            ? p['isReadOnly'] == true
            : (p.isReadOnly == true);
        if (pMemberId == memberId && !pReadOnly && pRole == 'HeadOfOrganizer') {
          return true;
        }
      }
    }
    return false;
  }

  /// [US-46] Kiểm tra quyền lập phiếu tạm ứng sự kiện (CreateAdvanceVoucherSheet).
  /// Ràng buộc: Sự kiện chưa Closed VÀ (là Quản trị viên, Trưởng tộc, hoặc giữ vai trò BTC: HeadOfOrganizer, OrganizerMember, EventTreasurer).
  bool canCreateAdvanceVoucher({
    required bool isClosed,
    List<dynamic>? personnel,
    String? eventId,
  }) {
    if (isClosed) return false;
    if (isAdmin || isClanHead) return true;
    if (eventId != null &&
        rolesForEvent(eventId).any(
          (ctx) =>
              !ctx.isEffectiveReadOnly &&
              (ctx.role == EventContextualRole.headOfOrganizer ||
                  ctx.role == EventContextualRole.organizerMember ||
                  ctx.role == EventContextualRole.eventTreasurer),
        )) {
      return true;
    }
    if (_closedForEvent(eventId)) return false;
    if (personnel != null) {
      for (final p in personnel) {
        final pMemberId = p is Map ? p['memberId'] : (p.memberId as String?);
        final pRole = p is Map ? p['eventRole'] : (p.eventRole as String?);
        final pReadOnly = p is Map
            ? p['isReadOnly'] == true
            : (p.isReadOnly == true);
        if (pMemberId == memberId && !pReadOnly) {
          if (pRole == 'HeadOfOrganizer' ||
              pRole == 'OrganizerMember' ||
              pRole == 'EventTreasurer') {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// [US-46] Kiểm tra quyền xác nhận đã giải ngân dành riêng cho Thủ quỹ sự kiện.
  /// Ràng buộc: Sự kiện chưa Closed VÀ (là Quản trị viên, Trưởng tộc, hoặc giữ vai trò EventTreasurer).
  bool canDisburseAdvanceVoucher({
    required bool isClosed,
    List<dynamic>? personnel,
    String? eventId,
  }) {
    if (isClosed) return false;
    if (isAdmin || isClanHead) return true;
    if (eventId != null &&
        rolesForEvent(eventId).any(
          (ctx) =>
              !ctx.isEffectiveReadOnly &&
              ctx.role == EventContextualRole.eventTreasurer,
        )) {
      return true;
    }
    if (_closedForEvent(eventId)) return false;
    if (personnel != null) {
      for (final p in personnel) {
        final pMemberId = p is Map ? p['memberId'] : (p.memberId as String?);
        final pRole = p is Map ? p['eventRole'] : (p.eventRole as String?);
        final pReadOnly = p is Map
            ? p['isReadOnly'] == true
            : (p.isReadOnly == true);
        if (pMemberId == memberId && !pReadOnly && pRole == 'EventTreasurer') {
          return true;
        }
      }
    }
    return false;
  }

  /// [US-48] Kiểm tra quyền xem danh sách theo dõi các khoản tạm ứng quá hạn nộp chứng từ.
  /// Ràng buộc: Quản trị viên, Trưởng tộc, Trưởng chi, hoặc nhân sự giữ vai trò BTC (HeadOfOrganizer, OrganizerMember, EventTreasurer).
  bool canViewOverdueAdvanceList({
    bool isClosed = false,
    List<dynamic>? personnel,
    String? eventId,
  }) {
    if (isAdmin || isClanHead || isBranchHead) return true;
    if (eventId != null &&
        rolesForEvent(eventId).any(
          (ctx) =>
              ctx.role == EventContextualRole.headOfOrganizer ||
              ctx.role == EventContextualRole.organizerMember ||
              ctx.role == EventContextualRole.eventTreasurer,
        )) {
      return true;
    }
    if (personnel != null) {
      for (final p in personnel) {
        final pMemberId = p is Map ? p['memberId'] : (p.memberId as String?);
        final pRole = p is Map ? p['eventRole'] : (p.eventRole as String?);
        if (pMemberId == memberId) {
          if (pRole == 'HeadOfOrganizer' ||
              pRole == 'OrganizerMember' ||
              pRole == 'EventTreasurer') {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// [US-48 / S4-18] Kiểm tra quyền thấy mục menu "Tạm Ứng Quá Hạn" (`/finance/overdue-advances`).
  /// Cho phép: `ROLE_ADMIN`, `ROLE_CLAN_HEAD`, `ROLE_BRANCH_HEAD`, hoặc nhân sự sự kiện
  /// giữ vai trò `EventTreasurer`, `HeadOfOrganizer`, `OrganizerMember`.
  bool get canAccessOverdueAdvancesMenu {
    if (isAdmin || isClanHead || isBranchHead) return true;
    return _allEventRoleContexts.any(
      (ctx) =>
          ctx.role == EventContextualRole.eventTreasurer ||
          ctx.role == EventContextualRole.headOfOrganizer ||
          ctx.role == EventContextualRole.organizerMember,
    );
  }

  /// [US-48] Kiểm tra quyền gửi thông báo "Đôn đốc thu hồi" khoản tạm ứng quá hạn.
  /// Ràng buộc: Sự kiện chưa Closed VÀ (là Quản trị viên, Trưởng tộc, Trưởng chi, hoặc nhân sự BTC: HeadOfOrganizer, OrganizerMember, EventTreasurer).
  bool canUrgeAdvanceSettlement({
    bool isClosed = false,
    List<dynamic>? personnel,
    String? eventId,
    bool inManagedBranch = true,
  }) {
    if (isClosed) return false;
    if (isAdmin || isClanHead || (isBranchHead && inManagedBranch)) return true;
    if (eventId != null &&
        rolesForEvent(eventId).any(
          (ctx) =>
              !ctx.isEffectiveReadOnly &&
              (ctx.role == EventContextualRole.headOfOrganizer ||
                  ctx.role == EventContextualRole.organizerMember ||
                  ctx.role == EventContextualRole.eventTreasurer),
        )) {
      return true;
    }
    if (_closedForEvent(eventId)) return false;
    if (personnel != null) {
      for (final p in personnel) {
        final pMemberId = p is Map ? p['memberId'] : (p.memberId as String?);
        final pRole = p is Map ? p['eventRole'] : (p.eventRole as String?);
        final pReadOnly = p is Map
            ? p['isReadOnly'] == true
            : (p.isReadOnly == true);
        if (pMemberId == memberId && !pReadOnly) {
          if (pRole == 'HeadOfOrganizer' ||
              pRole == 'OrganizerMember' ||
              pRole == 'EventTreasurer') {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// [US-74] Kiểm tra quyền quản trị Sao lưu & Phục hồi CSDL (`ROLE_ADMIN`).
  /// Khớp `@PreAuthorize("hasRole('ADMIN')")` trên `/api/v1/admin/backups`.
  bool get canManageDatabaseBackups => isAdmin;

  /// [US-48] Kiểm tra quyền kích hoạt quét quá hạn thủ công (`POST /api/v1/advances/scan-overdue`).
  /// Ràng buộc: Chỉ dành riêng cho Quản trị viên hệ thống (`ROLE_ADMIN`) hoặc Trưởng tộc (`ROLE_CLAN_HEAD`).
  bool canTriggerManualOverdueScan({bool isClosed = false}) {
    if (isClosed) return false;
    return isAdmin || isClanHead;
  }

  /// [US-68] Kiểm tra quyền xem & kết xuất Báo cáo Danh sách Đóng góp
  /// (`GET /api/v1/reports/contributions-list`).
  /// Khớp `@PreAuthorize("hasAnyRole('CLAN_HEAD', 'BRANCH_HEAD', 'ADMIN')")`.
  bool get canViewContributionsListReport =>
      isAdmin || isClanHead || isBranchHead;

  /// Trưởng chi (không phải Trưởng tộc / Admin) bị giới hạn trong phạm vi chi mình quản lý.
  bool get isBranchScopedForReports => isBranchHead && !isClanHead && !isAdmin;

  /// [US-69] Kiểm tra quyền xem & xuất Báo cáo Đóng góp theo Nhánh Gia đình
  /// (`GET /api/v1/reports/branch-contributions`).
  bool get canViewBranchContributionsReport =>
      isAdmin || isClanHead || isBranchHead;

  /// [US-70] Kiểm tra quyền xem & xuất Báo cáo Chứng từ Tài chính Sự kiện
  /// (`GET /api/v1/reports/financial-vouchers`).
  /// Khớp `@PreAuthorize("hasAnyRole('CLAN_HEAD', 'BRANCH_HEAD', 'ADMIN')")`.
  bool get canViewFinancialVouchersReport =>
      isAdmin || isClanHead || isBranchHead;

  /// [US-71] Kiểm tra quyền xem & xuất Báo cáo Sức khỏe Tài chính Dòng họ
  /// (`GET /api/v1/reports/annual-fund-flow`).
  /// Khớp `@PreAuthorize("hasAnyRole('CLAN_HEAD', 'ADMIN')")`.
  bool get canViewAnnualFundFlowReport => isAdmin || isClanHead;

  /// Kiểm tra quyền quản lý phân quyền vai trò (`ROLE_CLAN_HEAD` / `ROLE_ADMIN`).
  /// Khớp `@PreAuthorize("hasAnyRole('CLAN_HEAD', 'ADMIN')")` trên `RoleManagementController`.
  bool get canManageRoles => isClanHead || isAdmin;

  /// Kiểm tra quyền xem nhật ký thao tác hệ thống (`ROLE_CLAN_HEAD` / `ROLE_ADMIN`).
  /// Khớp `@PreAuthorize("hasAnyRole('CLAN_HEAD', 'ADMIN')")` trên `AuditLogController`.
  bool get canViewAuditLogs => isClanHead || isAdmin;

  /// Kiểm tra quyền quản lý và cấp mã mời gia phả (`ROLE_CLAN_HEAD` / `ROLE_BRANCH_HEAD` / `ROLE_ADMIN`).
  bool get canManageInvitations => isAdmin || isClanHead || isBranchHead;

  /// [US-16 / S4-16] Trưởng chi (không phải Trưởng tộc / Admin) chỉ được quản lý mã mời
  /// và chọn nhánh đích trong phạm vi subtree mình đại diện quản lý.
  bool get isBranchScopedForInvitations =>
      isBranchHead && !isClanHead && !isAdmin;

  /// [US-16 / S4-16] Kiểm tra quyền tạo mã mời chung toàn dòng họ (không gắn phân nhánh đích).
  /// Chỉ Trưởng tộc (`ROLE_CLAN_HEAD`) hoặc Quản trị viên (`ROLE_ADMIN`).
  bool get canCreateClanWideGeneralInvite => isAdmin || isClanHead;

  /// Kiểm tra quyền điều chuyển chi nhánh / thành viên trên cây phả hệ.
  bool get canTransferGenealogyNodes => isAdmin || isClanHead;

  /// Kiểm tra quyền truy cập bàn tiếp nhận đóng góp & đối soát ngân hàng.
  /// Khớp `CashContributionController` / `InKindContributionController`:
  /// `ROLE_ADMIN`, `ROLE_CLAN_HEAD`, `ROLE_BRANCH_HEAD` hoặc nhân sự sự kiện (`EventTreasurer`, `HeadOfOrganizer`).
  bool get canAccessContributionDesk {
    if (isAdmin || isClanHead) return true;
    return _allEventRoleContexts.any(
      (ctx) =>
          ctx.role == EventContextualRole.eventTreasurer ||
          ctx.role == EventContextualRole.headOfOrganizer,
    );
  }

  /// Kiểm tra quyền đối soát giao dịch chuyển khoản ngân hàng (`CashContributionController`).
  /// Khớp `@PreAuthorize("hasAnyRole('CLAN_HEAD', 'ADMIN') or @eventSecurity.hasContextualReadRole(#eventId, 'EventTreasurer', 'HeadOfOrganizer')")`.
  bool get canReconcileBankContributions {
    if (isAdmin || isClanHead) return true;
    return _allEventRoleContexts.any(
      (ctx) =>
          ctx.role == EventContextualRole.eventTreasurer ||
          ctx.role == EventContextualRole.headOfOrganizer,
    );
  }

  /// Kiểm tra người dùng có quyền xem ít nhất một báo cáo tài chính hay không.
  bool get canViewAnyFinancialReport =>
      canViewContributionsListReport ||
      canViewBranchContributionsReport ||
      canViewFinancialVouchersReport ||
      canViewAnnualFundFlowReport;

  /// Kiểm tra người dùng có mục quản trị hệ thống nào trên thanh điều hướng hay không.
  bool get hasAdminNavigationItems =>
      canManageRoles || canViewAuditLogs || canManageDatabaseBackups;

  bool _hasContextualEventRole(
    Set<EventContextualRole> allowedRoles, {
    List<dynamic>? personnel,
    String? eventId,
  }) {
    if (eventId != null &&
        rolesForEvent(eventId).any((ctx) => allowedRoles.contains(ctx.role))) {
      return true;
    }
    if (personnel != null && memberId.trim().isNotEmpty) {
      final allowedCodes = allowedRoles.map((r) => r.code).toSet();
      for (final p in personnel) {
        final pMemberId = p is Map ? p['memberId'] : (p.memberId as String?);
        final pRole = p is Map ? p['eventRole'] : (p.eventRole as String?);
        if (pMemberId == memberId &&
            pRole != null &&
            allowedCodes.contains(pRole)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Kiểm tra quyền xem Dashboard Hậu Cần & Chia Cỗ (`EventLogisticsController`).
  /// Khớp `@PreAuthorize("hasAnyRole('CLAN_HEAD', 'ADMIN') or @eventSecurity.hasContextualRole(#eventId, 'HeadOfOrganizer', 'OrganizerMember', 'EventTreasurer')")`.
  bool canViewEventLogistics({List<dynamic>? personnel, String? eventId}) {
    if (isAdmin || isClanHead) return true;
    return _hasContextualEventRole(
      const {
        EventContextualRole.headOfOrganizer,
        EventContextualRole.organizerMember,
        EventContextualRole.eventTreasurer,
      },
      personnel: personnel,
      eventId: eventId,
    );
  }

  /// Kiểm tra quyền truy cập Đối Soát & Quyết Toán Sự Kiện (`SettlementServiceImpl`).
  /// Khớp `ROLE_CLAN_HEAD`, `ROLE_ADMIN` hoặc vai trò BTC (`HeadOfOrganizer`, `OrganizerMember`, `EventTreasurer`).
  bool canAccessEventSettlements({List<dynamic>? personnel, String? eventId}) {
    if (isAdmin || isClanHead) return true;
    return _hasContextualEventRole(
      const {
        EventContextualRole.headOfOrganizer,
        EventContextualRole.organizerMember,
        EventContextualRole.eventTreasurer,
      },
      personnel: personnel,
      eventId: eventId,
    );
  }

  /// Kiểm tra quyền truy cập Thẩm Định Điều Kiện & Khóa Sổ Sự Kiện (`EventController`).
  /// Khớp `@PreAuthorize("hasAnyRole('CLAN_HEAD', 'ADMIN') or @eventSecurity.hasContextualRole(#eventId, 'HeadOfOrganizer', 'EventTreasurer')")`.
  bool canAccessEventLock({List<dynamic>? personnel, String? eventId}) {
    if (isAdmin || isClanHead) return true;
    return _hasContextualEventRole(
      const {
        EventContextualRole.headOfOrganizer,
        EventContextualRole.eventTreasurer,
      },
      personnel: personnel,
      eventId: eventId,
    );
  }

  /// S4-03: Kiểm tra quyền thực thi khóa sổ sự kiện (`PUT/POST /events/{id}/close`).
  /// Chỉ cho phép `ROLE_CLAN_HEAD`, `ROLE_ADMIN`, hoặc `EventTreasurer` đang hoạt động (chưa Read-Only).
  /// `HeadOfOrganizer` chỉ có quyền xem checklist US-57, không có quyền bấm khóa sổ.
  bool canCloseEvent({List<dynamic>? personnel, String? eventId}) {
    if (isAdmin || isClanHead) return true;
    if (eventId != null &&
        rolesForEvent(eventId).any(
          (ctx) =>
              !ctx.isEffectiveReadOnly &&
              ctx.role == EventContextualRole.eventTreasurer,
        )) {
      return true;
    }
    if (_closedForEvent(eventId)) return false;
    if (personnel != null && memberId.trim().isNotEmpty) {
      for (final p in personnel) {
        final pMemberId = p is Map ? p['memberId'] : (p.memberId as String?);
        final pRole = p is Map ? p['eventRole'] : (p.eventRole as String?);
        final pReadOnly = p is Map
            ? p['isReadOnly'] == true
            : (p.isReadOnly == true);
        if (pMemberId == memberId && !pReadOnly && pRole == 'EventTreasurer') {
          return true;
        }
      }
    }
    return false;
  }

  // Omitted keeps the assignment. Explicit null clears it.
  static const _keepBranch = Object();

  DualRbacSession copyWith({
    String? accountId,
    String? memberId,
    String? fullName,
    String? branchName,
    String? clanName,
    Object? managedBranchId = _keepBranch,
    Set<SystemRole>? globalRoles,
    Map<String, List<EventPermissionContext>>? eventRolesByEventId,
    PortalWorkspaceMode? activePortalMode,
  }) {
    return DualRbacSession(
      accountId: accountId ?? this.accountId,
      memberId: memberId ?? this.memberId,
      fullName: fullName ?? this.fullName,
      branchName: branchName ?? this.branchName,
      clanName: clanName ?? this.clanName,
      managedBranchId: identical(managedBranchId, _keepBranch)
          ? this.managedBranchId
          : managedBranchId as String?,
      globalRoles: globalRoles ?? this.globalRoles,
      eventRolesByEventId: eventRolesByEventId ?? this.eventRolesByEventId,
      activePortalMode: activePortalMode ?? this.activePortalMode,
    );
  }
}

/// Notifier quản lý phiên Dual-RBAC và chuyển đổi giữa 2 phân hệ
/// (Thành viên/Con cháu <-> Quản trị/Trưởng tộc/BTC) trên cả Mobile và Web.
class DualRbacSessionNotifier extends Notifier<DualRbacSession> {
  @override
  DualRbacSession build() {
    return const DualRbacSession(
      accountId: '',
      memberId: '',
      fullName: '',
      branchName: '',
      globalRoles: {},
    );
  }

  void setManagedBranchId(String? branchId) {
    final id = branchId?.trim();
    state = state.copyWith(
      managedBranchId: id == null || id.isEmpty ? null : id,
    );
  }

  /// Đồng bộ vai trò ngữ cảnh cho một sự kiện đơn lẻ (chỉ dọn vai trò bị thu hồi
  /// trên đúng `eventId` đó, không xóa vai trò của các sự kiện khác).
  void syncEventRolesFromEvent(dynamic event) {
    syncEventRolesFromEvents([event], pruneMissingEvents: false);
  }

  /// Đồng bộ vai trò ngữ cảnh sự kiện (`eventRolesByEventId`) từ danh sách sự kiện trả về.
  /// - Hỗ trợ đa vai trò (`List<EventPermissionContext>`) trên cùng một `eventId`.
  /// - Dọn sạch vai trò bị thu hồi trên từng sự kiện khi `personnel` được cung cấp.
  /// - Khi `pruneMissingEvents == true` (mặc định khi tải full danh sách sự kiện),
  ///   xóa luôn các `eventId` không còn xuất hiện trong danh sách trả về.
  /// - Tự động hạ `activePortalMode` về `memberPortal` nếu người dùng mất hết quyền quản trị.
  void syncEventRolesFromEvents(
    List<dynamic> events, {
    bool pruneMissingEvents = true,
  }) {
    final currentMemberId = state.memberId.trim();
    if (currentMemberId.isEmpty) return;

    final nextMap = pruneMissingEvents
        ? <String, List<EventPermissionContext>>{}
        : Map<String, List<EventPermissionContext>>.from(
            state.eventRolesByEventId,
          );

    final seen = <String>{};
    for (final ev in events) {
      final String rawEventId;
      final String? rawStatus;
      final List<dynamic>? personnel;
      final bool isClosed;

      if (ev is Map) {
        rawEventId = (ev['eventId'] as String?) ?? '';
        rawStatus = ev['status']?.toString().trim();
        personnel = ev['personnel'] as List<dynamic>?;
        isClosed =
            ev['isClosed'] == true || rawStatus?.toLowerCase() == 'closed';
      } else {
        rawEventId = (ev.eventId as String?) ?? '';
        rawStatus = ev.status?.toString().trim();
        personnel = ev is EventPersonnelSnapshot && !ev.includesPersonnel
            ? null
            : ev.personnel as List<dynamic>?;
        isClosed = ev.isClosed == true || rawStatus?.toLowerCase() == 'closed';
      }
      final eventId = rawEventId.trim();
      if (eventId.isEmpty) continue;
      final previous = seen.add(eventId)
          ? state.rolesForEvent(eventId)
          : nextMap[eventId] ?? const <EventPermissionContext>[];

      final lifecycle = isClosed
          ? EventLifecycleStatus.closed
          : EventLifecycleStatus.tryFromCode(rawStatus);

      // Thiếu danh sách là bản cập nhật một phần. Danh sách rỗng thu hồi quyền.
      if (personnel == null) {
        if (previous.isNotEmpty) {
          nextMap[eventId] = List.unmodifiable(
            previous.map(
              (ctx) => EventPermissionContext(
                eventId: eventId,
                role: ctx.role,
                isReadOnlyFlag: ctx.isReadOnlyFlag,
                eventStatus: ctx.eventStatus == EventLifecycleStatus.closed
                    ? ctx.eventStatus
                    : lifecycle ?? ctx.eventStatus,
              ),
            ),
          );
        }
        continue;
      }

      final roleMap = <EventContextualRole, EventPermissionContext>{};
      for (final p in personnel) {
        final String pMemberId;
        final String? pRoleCode;
        final bool pReadOnly;
        if (p is Map) {
          pMemberId = (p['memberId'] as String?) ?? '';
          pRoleCode = p['eventRole']?.toString();
          pReadOnly = p['isReadOnly'] == true;
        } else {
          pMemberId = (p.memberId as String?) ?? '';
          pRoleCode = p.eventRole?.toString();
          pReadOnly = p.isReadOnly == true;
        }
        if (pMemberId.trim() != currentMemberId) continue;
        final parsedRole = EventContextualRole.fromCode(pRoleCode);
        if (parsedRole == null) continue;

        final existing = roleMap[parsedRole];
        roleMap[parsedRole] = EventPermissionContext(
          eventId: eventId,
          role: parsedRole,
          eventStatus:
              lifecycle ??
              previous.firstOrNull?.eventStatus ??
              EventLifecycleStatus.draft,
          isReadOnlyFlag: (existing?.isReadOnlyFlag ?? false) || pReadOnly,
        );
      }

      final roles = roleMap.values.toList()
        ..sort((a, b) => a.role.index.compareTo(b.role.index));

      if (roles.isEmpty) {
        nextMap.remove(eventId);
      } else {
        nextMap[eventId] = List<EventPermissionContext>.unmodifiable(roles);
      }
    }

    final immutableNextMap =
        Map<String, List<EventPermissionContext>>.unmodifiable(nextMap);
    final candidate = state.copyWith(eventRolesByEventId: immutableNextMap);
    final nextMode =
        (!candidate.canAccessManagementPortal &&
            candidate.activePortalMode == PortalWorkspaceMode.managementPortal)
        ? PortalWorkspaceMode.memberPortal
        : candidate.activePortalMode;

    if (!_eventRoleMapsEqual(state.eventRolesByEventId, immutableNextMap) ||
        nextMode != state.activePortalMode) {
      state = candidate.copyWith(activePortalMode: nextMode);
    }
  }

  static bool _eventRoleMapsEqual(
    Map<String, List<EventPermissionContext>> a,
    Map<String, List<EventPermissionContext>> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      final otherList = b[entry.key];
      if (otherList == null || otherList.length != entry.value.length) {
        return false;
      }
      for (var i = 0; i < entry.value.length; i++) {
        if (entry.value[i] != otherList[i]) return false;
      }
    }
    return true;
  }

  void switchPortalMode(PortalWorkspaceMode mode) {
    if (mode == PortalWorkspaceMode.managementPortal &&
        !state.canAccessManagementPortal) {
      return;
    }
    state = state.copyWith(activePortalMode: mode);
  }
}

final dualRbacSessionProvider =
    NotifierProvider<DualRbacSessionNotifier, DualRbacSession>(
      DualRbacSessionNotifier.new,
    );
