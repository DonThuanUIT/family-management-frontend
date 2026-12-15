import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/secure_token_storage.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/models/audit_log_models.dart';
import '../../data/repositories/audit_repository_impl.dart';
import '../../domain/repositories/audit_repository.dart';

/// Notifier quản lý bộ lọc tìm kiếm hiện tại của màn hình Nhật Ký
class AuditFilterNotifier extends Notifier<AuditLogFilter> {
  @override
  AuditLogFilter build() {
    ref.watch(privateSessionRevisionProvider);
    return const AuditLogFilter();
  }

  void setFilter(AuditLogFilter filter) {
    state = filter;
  }

  void reset() {
    state = const AuditLogFilter();
  }
}

final auditFilterProvider =
    NotifierProvider<AuditFilterNotifier, AuditLogFilter>(
      AuditFilterNotifier.new,
    );

/// AsyncNotifier nạp danh sách nhật ký tự động phản ứng theo bộ lọc
class AuditLogsNotifier extends AsyncNotifier<AuditLogPageResponse> {
  AuditRepository get _repository => ref.read(auditRepositoryProvider);

  @override
  Future<AuditLogPageResponse> build() async {
    ref.watch(privateSessionRevisionProvider);
    if (ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
      return const AuditLogPageResponse(
        items: [],
        page: 0,
        size: 20,
        totalElements: 0,
        totalPages: 0,
      );
    }
    final filter = ref.watch(auditFilterProvider);
    return _repository.getAuditLogs(filter);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final auditLogsProvider =
    AsyncNotifierProvider<AuditLogsNotifier, AuditLogPageResponse>(
      AuditLogsNotifier.new,
    );

/// Provider nạp chi tiết bản ghi kiểm toán kèm Diff theo auditId
final auditDetailProvider = FutureProvider.family<AuditLogDetailModel, String>((
  ref,
  auditId,
) async {
  ref.watch(privateSessionRevisionProvider);
  final repository = ref.watch(auditRepositoryProvider);
  return repository.getAuditLogDetail(auditId);
});

/// Thống kê nhanh số lượng 4 nhóm hành động chính
class AuditStatsSummary {
  final int totalCount;
  final int assignCount;
  final int joinCount;
  final int genealogyCount;

  const AuditStatsSummary({
    required this.totalCount,
    required this.assignCount,
    required this.joinCount,
    required this.genealogyCount,
  });
}

final auditStatsProvider = Provider<AuditStatsSummary>((ref) {
  final page = ref.watch(auditLogsProvider).value;
  if (page == null) {
    return const AuditStatsSummary(
      totalCount: 0,
      assignCount: 0,
      joinCount: 0,
      genealogyCount: 0,
    );
  }
  final assignCount = page.items.where((item) {
    return item.entityType == 'ROLE' ||
        item.entityType == 'EVENT_PERSONNEL' ||
        item.actionType == 'ASSIGN' ||
        item.actionType == 'REVOKE' ||
        item.actionType == 'ROLE_ASSIGN' ||
        item.actionType == 'ROLE_REVOKE' ||
        item.actionType == 'ASSIGN_PERSONNEL';
  }).length;
  final joinCount = page.items.where((item) {
    return item.entityType == 'JOIN_REQUEST' ||
        item.actionType == 'APPROVE' ||
        item.actionType == 'REJECT' ||
        item.actionType == 'BRANCH_JOIN_APPROVE' ||
        item.actionType == 'BRANCH_JOIN_REJECT';
  }).length;
  final genealogyCount = page.items.where((item) {
    return item.entityType == 'BRANCH' ||
        item.entityType == 'GENEALOGY_BRANCH' ||
        item.entityType == 'MEMBER' ||
        item.entityType == 'CLAN';
  }).length;
  return AuditStatsSummary(
    totalCount: page.totalElements,
    assignCount: assignCount,
    joinCount: joinCount,
    genealogyCount: genealogyCount,
  );
});
