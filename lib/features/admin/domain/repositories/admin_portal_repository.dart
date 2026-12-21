import '../../data/models/admin_portal_models.dart';

abstract class AdminPortalRepository {
  Future<AdminDashboardSummaryModel> getDashboardSummary();

  Future<AdminClanPageModel> listClans(AdminClansQuery query);

  Future<AdminClanSummaryModel> updateClanStatus(String clanId, String status);

  Future<AdminAccountPageModel> listAccounts(AdminAccountsQuery query);

  Future<AdminAccountSummaryModel> updateAccountStatus(
    String accountId,
    String status,
  );

  Future<AdminAccountSummaryModel> grantAdminRole(String accountId);

  Future<AdminAccountSummaryModel> revokeAdminRole(String accountId);
}
