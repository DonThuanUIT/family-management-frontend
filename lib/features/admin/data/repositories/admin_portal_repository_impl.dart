import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/admin_portal_repository.dart';
import '../datasources/admin_portal_remote_datasource.dart';
import '../models/admin_portal_models.dart';

class AdminPortalRepositoryImpl implements AdminPortalRepository {
  final AdminPortalRemoteDataSource _dataSource;

  AdminPortalRepositoryImpl(this._dataSource);

  @override
  Future<AdminDashboardSummaryModel> getDashboardSummary() =>
      _dataSource.getDashboardSummary();

  @override
  Future<AdminClanPageModel> listClans(AdminClansQuery query) =>
      _dataSource.listClans(query);

  @override
  Future<AdminClanSummaryModel> updateClanStatus(
    String clanId,
    String status,
  ) => _dataSource.updateClanStatus(clanId, status);

  @override
  Future<AdminAccountPageModel> listAccounts(AdminAccountsQuery query) =>
      _dataSource.listAccounts(query);

  @override
  Future<AdminAccountSummaryModel> updateAccountStatus(
    String accountId,
    String status,
  ) => _dataSource.updateAccountStatus(accountId, status);

  @override
  Future<AdminAccountSummaryModel> grantAdminRole(String accountId) =>
      _dataSource.grantAdminRole(accountId);

  @override
  Future<AdminAccountSummaryModel> revokeAdminRole(String accountId) =>
      _dataSource.revokeAdminRole(accountId);
}

final adminPortalRepositoryProvider = Provider<AdminPortalRepository>((ref) {
  return AdminPortalRepositoryImpl(
    ref.watch(adminPortalRemoteDataSourceProvider),
  );
});
