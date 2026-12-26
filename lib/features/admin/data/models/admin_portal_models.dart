import 'package:flutter/foundation.dart';

import '../../../../core/l10n/app_translator.dart';

@immutable
class AdminClanSummaryModel {
  final String clanId;
  final String clanName;
  final String? ancestorName;
  final String? originLocation;
  final int? establishedYear;
  final String clanStatus;
  final int memberCount;
  final int branchCount;
  final int accountCount;
  final int eventCount;
  final double currentFundBalance;
  final DateTime? createdAt;

  const AdminClanSummaryModel({
    required this.clanId,
    required this.clanName,
    this.ancestorName,
    this.originLocation,
    this.establishedYear,
    required this.clanStatus,
    required this.memberCount,
    required this.branchCount,
    required this.accountCount,
    required this.eventCount,
    required this.currentFundBalance,
    this.createdAt,
  });

  bool get isActive => clanStatus.toLowerCase() == 'active';

  factory AdminClanSummaryModel.fromJson(Map<String, dynamic> json) {
    return AdminClanSummaryModel(
      clanId: (json['clanId'] as String?) ?? '',
      clanName: (json['clanName'] as String?) ?? '',
      ancestorName: json['ancestorName'] as String?,
      originLocation: json['originLocation'] as String?,
      establishedYear: (json['establishedYear'] as num?)?.toInt(),
      clanStatus: (json['clanStatus'] as String?) ?? appTr('Đang hoạt động'),
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
      branchCount: (json['branchCount'] as num?)?.toInt() ?? 0,
      accountCount: (json['accountCount'] as num?)?.toInt() ?? 0,
      eventCount: (json['eventCount'] as num?)?.toInt() ?? 0,
      currentFundBalance:
          (json['currentFundBalance'] as num?)?.toDouble() ??
          double.tryParse(json['currentFundBalance']?.toString() ?? '') ??
          0.0,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

@immutable
class AdminClanPageModel {
  final List<AdminClanSummaryModel> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  const AdminClanPageModel({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory AdminClanPageModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return AdminClanPageModel(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(AdminClanSummaryModel.fromJson)
          .toList(),
      page: (json['page'] as num?)?.toInt() ?? 0,
      size: (json['size'] as num?)?.toInt() ?? 20,
      totalElements: (json['totalElements'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class AdminAccountSummaryModel {
  final String accountId;
  final String? memberId;
  final String fullName;
  final String phoneNumber;
  final String? email;
  final String? clanId;
  final String? clanName;
  final String accountStatus;
  final List<String> roles;
  final bool globalAdmin;
  final DateTime? createdAt;

  const AdminAccountSummaryModel({
    required this.accountId,
    this.memberId,
    required this.fullName,
    required this.phoneNumber,
    this.email,
    this.clanId,
    this.clanName,
    required this.accountStatus,
    required this.roles,
    required this.globalAdmin,
    this.createdAt,
  });

  bool get isActive => accountStatus.toLowerCase() == 'active';
  bool get hasAdminRole => roles.contains('ROLE_ADMIN');

  factory AdminAccountSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'] as List<dynamic>? ?? const [];
    return AdminAccountSummaryModel(
      accountId: (json['accountId'] as String?) ?? '',
      memberId: json['memberId'] as String?,
      fullName: (json['fullName'] as String?) ?? '',
      phoneNumber: (json['phoneNumber'] as String?) ?? '',
      email: json['email'] as String?,
      clanId: json['clanId'] as String?,
      clanName: json['clanName'] as String?,
      accountStatus:
          (json['accountStatus'] as String?) ?? appTr('Đang hoạt động'),
      roles: rawRoles.map((r) => r.toString()).toList(),
      globalAdmin: json['globalAdmin'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

@immutable
class AdminAccountPageModel {
  final List<AdminAccountSummaryModel> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  const AdminAccountPageModel({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory AdminAccountPageModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return AdminAccountPageModel(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(AdminAccountSummaryModel.fromJson)
          .toList(),
      page: (json['page'] as num?)?.toInt() ?? 0,
      size: (json['size'] as num?)?.toInt() ?? 20,
      totalElements: (json['totalElements'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class AdminDashboardSummaryModel {
  final int totalClans;
  final int activeClans;
  final int suspendedClans;
  final int totalAccounts;
  final int activeAccounts;
  final int totalGlobalAdmins;
  final int totalMembers;
  final int totalEvents;
  final int totalAuditLogs;
  final double totalCommonFundBalance;
  final List<AdminClanSummaryModel> recentClans;

  const AdminDashboardSummaryModel({
    required this.totalClans,
    required this.activeClans,
    required this.suspendedClans,
    required this.totalAccounts,
    required this.activeAccounts,
    required this.totalGlobalAdmins,
    required this.totalMembers,
    required this.totalEvents,
    required this.totalAuditLogs,
    required this.totalCommonFundBalance,
    required this.recentClans,
  });

  factory AdminDashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawRecent = json['recentClans'] as List<dynamic>? ?? const [];
    return AdminDashboardSummaryModel(
      totalClans: (json['totalClans'] as num?)?.toInt() ?? 0,
      activeClans: (json['activeClans'] as num?)?.toInt() ?? 0,
      suspendedClans: (json['suspendedClans'] as num?)?.toInt() ?? 0,
      totalAccounts: (json['totalAccounts'] as num?)?.toInt() ?? 0,
      activeAccounts: (json['activeAccounts'] as num?)?.toInt() ?? 0,
      totalGlobalAdmins: (json['totalGlobalAdmins'] as num?)?.toInt() ?? 0,
      totalMembers: (json['totalMembers'] as num?)?.toInt() ?? 0,
      totalEvents: (json['totalEvents'] as num?)?.toInt() ?? 0,
      totalAuditLogs: (json['totalAuditLogs'] as num?)?.toInt() ?? 0,
      totalCommonFundBalance:
          (json['totalCommonFundBalance'] as num?)?.toDouble() ??
          double.tryParse(json['totalCommonFundBalance']?.toString() ?? '') ??
          0.0,
      recentClans: rawRecent
          .whereType<Map<String, dynamic>>()
          .map(AdminClanSummaryModel.fromJson)
          .toList(),
    );
  }
}

@immutable
class AdminClansQuery {
  final String? keyword;
  final String? status;
  final int page;
  final int size;

  const AdminClansQuery({
    this.keyword,
    this.status,
    this.page = 0,
    this.size = 20,
  });

  AdminClansQuery copyWith({
    String? keyword,
    bool clearKeyword = false,
    String? status,
    bool clearStatus = false,
    int? page,
    int? size,
  }) {
    return AdminClansQuery(
      keyword: clearKeyword ? null : (keyword ?? this.keyword),
      status: clearStatus ? null : (status ?? this.status),
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdminClansQuery &&
          other.keyword == keyword &&
          other.status == status &&
          other.page == page &&
          other.size == size;

  @override
  int get hashCode => Object.hash(keyword, status, page, size);
}

@immutable
class AdminAccountsQuery {
  final String? keyword;
  final String? clanId;
  final String? role;
  final String? status;
  final int page;
  final int size;

  const AdminAccountsQuery({
    this.keyword,
    this.clanId,
    this.role,
    this.status,
    this.page = 0,
    this.size = 20,
  });

  AdminAccountsQuery copyWith({
    String? keyword,
    bool clearKeyword = false,
    String? clanId,
    bool clearClanId = false,
    String? role,
    bool clearRole = false,
    String? status,
    bool clearStatus = false,
    int? page,
    int? size,
  }) {
    return AdminAccountsQuery(
      keyword: clearKeyword ? null : (keyword ?? this.keyword),
      clanId: clearClanId ? null : (clanId ?? this.clanId),
      role: clearRole ? null : (role ?? this.role),
      status: clearStatus ? null : (status ?? this.status),
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdminAccountsQuery &&
          other.keyword == keyword &&
          other.clanId == clanId &&
          other.role == role &&
          other.status == status &&
          other.page == page &&
          other.size == size;

  @override
  int get hashCode => Object.hash(keyword, clanId, role, status, page, size);
}
