import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../models/admin_portal_models.dart';

import '../../../../core/l10n/app_translator.dart';

class AdminPortalRemoteDataSource {
  final Dio _dio;

  AdminPortalRemoteDataSource(this._dio);

  Map<String, dynamic> _extractData(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) return data;
      return raw;
    }
    throw Exception(appTr('Phản hồi máy chủ không đúng định dạng.'));
  }

  Future<AdminDashboardSummaryModel> getDashboardSummary() async {
    final response = await _dio.get<dynamic>('admin/dashboard');
    return AdminDashboardSummaryModel.fromJson(_extractData(response.data));
  }

  Future<AdminClanPageModel> listClans(AdminClansQuery query) async {
    final params = <String, dynamic>{'page': query.page, 'size': query.size};
    if (query.keyword != null && query.keyword!.trim().isNotEmpty) {
      params['keyword'] = query.keyword!.trim();
    }
    if (query.status != null && query.status!.trim().isNotEmpty) {
      params['status'] = query.status!.trim();
    }
    final response = await _dio.get<dynamic>(
      'admin/clans',
      queryParameters: params,
    );
    return AdminClanPageModel.fromJson(_extractData(response.data));
  }

  Future<AdminClanSummaryModel> updateClanStatus(
    String clanId,
    String status,
  ) async {
    final response = await _dio.patch<dynamic>(
      'admin/clans/$clanId/status',
      data: {'status': status},
    );
    return AdminClanSummaryModel.fromJson(_extractData(response.data));
  }

  Future<AdminAccountPageModel> listAccounts(AdminAccountsQuery query) async {
    final params = <String, dynamic>{'page': query.page, 'size': query.size};
    if (query.keyword != null && query.keyword!.trim().isNotEmpty) {
      params['keyword'] = query.keyword!.trim();
    }
    if (query.clanId != null && query.clanId!.trim().isNotEmpty) {
      params['clanId'] = query.clanId!.trim();
    }
    if (query.role != null && query.role!.trim().isNotEmpty) {
      params['role'] = query.role!.trim();
    }
    if (query.status != null && query.status!.trim().isNotEmpty) {
      params['status'] = query.status!.trim();
    }
    final response = await _dio.get<dynamic>(
      'admin/accounts',
      queryParameters: params,
    );
    return AdminAccountPageModel.fromJson(_extractData(response.data));
  }

  Future<AdminAccountSummaryModel> updateAccountStatus(
    String accountId,
    String status,
  ) async {
    final response = await _dio.patch<dynamic>(
      'admin/accounts/$accountId/status',
      data: {'status': status},
    );
    return AdminAccountSummaryModel.fromJson(_extractData(response.data));
  }

  Future<AdminAccountSummaryModel> grantAdminRole(String accountId) async {
    final response = await _dio.post<dynamic>(
      'admin/accounts/$accountId/admin-role',
    );
    return AdminAccountSummaryModel.fromJson(_extractData(response.data));
  }

  Future<AdminAccountSummaryModel> revokeAdminRole(String accountId) async {
    final response = await _dio.delete<dynamic>(
      'admin/accounts/$accountId/admin-role',
    );
    return AdminAccountSummaryModel.fromJson(_extractData(response.data));
  }
}

final adminPortalRemoteDataSourceProvider =
    Provider<AdminPortalRemoteDataSource>((ref) {
      return AdminPortalRemoteDataSource(ref.watch(dioClientProvider));
    });
