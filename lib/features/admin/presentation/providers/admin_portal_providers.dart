import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/secure_token_storage.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/models/admin_portal_models.dart';
import '../../data/repositories/admin_portal_repository_impl.dart';

final adminDashboardProvider =
    FutureProvider.autoDispose<AdminDashboardSummaryModel>((ref) async {
      ref.watch(privateSessionRevisionProvider);
      ref.watch(authStateProvider.select((s) => s.user?.accountId));
      return ref.watch(adminPortalRepositoryProvider).getDashboardSummary();
    });

class AdminClansQueryNotifier extends Notifier<AdminClansQuery> {
  @override
  AdminClansQuery build() => const AdminClansQuery();

  void setQuery(AdminClansQuery query) => state = query;
}

final adminClansQueryProvider =
    NotifierProvider<AdminClansQueryNotifier, AdminClansQuery>(
      AdminClansQueryNotifier.new,
    );

final adminClansPageProvider = FutureProvider.autoDispose<AdminClanPageModel>((
  ref,
) async {
  ref.watch(privateSessionRevisionProvider);
  ref.watch(authStateProvider.select((s) => s.user?.accountId));
  final query = ref.watch(adminClansQueryProvider);
  return ref.watch(adminPortalRepositoryProvider).listClans(query);
});

class AdminAccountsQueryNotifier extends Notifier<AdminAccountsQuery> {
  @override
  AdminAccountsQuery build() => const AdminAccountsQuery();

  void setQuery(AdminAccountsQuery query) => state = query;
}

final adminAccountsQueryProvider =
    NotifierProvider<AdminAccountsQueryNotifier, AdminAccountsQuery>(
      AdminAccountsQueryNotifier.new,
    );

final adminAccountsPageProvider =
    FutureProvider.autoDispose<AdminAccountPageModel>((ref) async {
      ref.watch(privateSessionRevisionProvider);
      ref.watch(authStateProvider.select((s) => s.user?.accountId));
      final query = ref.watch(adminAccountsQueryProvider);
      return ref.watch(adminPortalRepositoryProvider).listAccounts(query);
    });

class AdminSelectedClanIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    Future.microtask(() async {
      final stored = await ref
          .read(secureTokenStorageProvider)
          .getActiveClanId();
      if (stored != null && stored.isNotEmpty) {
        state = stored;
      }
    });
    return null;
  }

  Future<void> selectClan(String? clanId) async {
    final storage = ref.read(secureTokenStorageProvider);
    final trimmed = clanId?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await storage.clearActiveClanId();
      state = null;
    } else {
      await storage.saveActiveClanId(trimmed);
      state = trimmed;
    }
  }
}

final adminSelectedClanIdProvider =
    NotifierProvider<AdminSelectedClanIdNotifier, String?>(
      AdminSelectedClanIdNotifier.new,
    );

class AdminPortalController {
  final Ref _ref;

  AdminPortalController(this._ref);

  Future<AdminClanSummaryModel> updateClanStatus(
    String clanId,
    String status,
  ) async {
    final updated = await _ref
        .read(adminPortalRepositoryProvider)
        .updateClanStatus(clanId, status);
    _ref.invalidate(adminClansPageProvider);
    _ref.invalidate(adminDashboardProvider);
    return updated;
  }

  Future<AdminAccountSummaryModel> updateAccountStatus(
    String accountId,
    String status,
  ) async {
    final updated = await _ref
        .read(adminPortalRepositoryProvider)
        .updateAccountStatus(accountId, status);
    _ref.invalidate(adminAccountsPageProvider);
    _ref.invalidate(adminDashboardProvider);
    return updated;
  }

  Future<AdminAccountSummaryModel> grantAdminRole(String accountId) async {
    final updated = await _ref
        .read(adminPortalRepositoryProvider)
        .grantAdminRole(accountId);
    _ref.invalidate(adminAccountsPageProvider);
    _ref.invalidate(adminDashboardProvider);
    return updated;
  }

  Future<AdminAccountSummaryModel> revokeAdminRole(String accountId) async {
    final updated = await _ref
        .read(adminPortalRepositoryProvider)
        .revokeAdminRole(accountId);
    _ref.invalidate(adminAccountsPageProvider);
    _ref.invalidate(adminDashboardProvider);
    return updated;
  }

  Future<void> selectTargetClan(String? clanId) async {
    await _ref.read(adminSelectedClanIdProvider.notifier).selectClan(clanId);
  }
}

final adminPortalControllerProvider = Provider<AdminPortalController>((ref) {
  return AdminPortalController(ref);
});
