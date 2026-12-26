import '../../../../core/l10n/app_translator.dart';

/// Model chi tiết nhánh dòng họ từ Backend API (`BranchDetailResponse`).
class BranchDetailDto {
  final String branchId;
  final String clanId;
  final String clanName;
  final String branchName;
  final int generationLevel;
  final String? parentBranchId;
  final String? representativeId;
  final String? representativeName;
  final String? description;
  final DateTime? createdAt;

  const BranchDetailDto({
    required this.branchId,
    required this.clanId,
    required this.clanName,
    required this.branchName,
    required this.generationLevel,
    this.parentBranchId,
    this.representativeId,
    this.representativeName,
    this.description,
    this.createdAt,
  });

  factory BranchDetailDto.fromJson(Map<String, dynamic> json) {
    return BranchDetailDto(
      branchId: json['branchId']?.toString() ?? '',
      clanId: json['clanId']?.toString() ?? '',
      clanName: json['clanName']?.toString() ?? '',
      branchName: json['branchName']?.toString() ?? '',
      generationLevel: (json['generationLevel'] as num?)?.toInt() ?? 1,
      parentBranchId: json['parentBranchId']?.toString(),
      representativeId: json['representativeId']?.toString(),
      representativeName: json['representativeName']?.toString(),
      description: json['description']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'branchId': branchId,
      'clanId': clanId,
      'clanName': clanName,
      'branchName': branchName,
      'generationLevel': generationLevel,
      'parentBranchId': parentBranchId,
      'representativeId': representativeId,
      'representativeName': representativeName,
      'description': description,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  BranchDetailDto copyWith({
    String? branchId,
    String? clanId,
    String? clanName,
    String? branchName,
    int? generationLevel,
    String? parentBranchId,
    String? representativeId,
    String? representativeName,
    String? description,
    DateTime? createdAt,
  }) {
    return BranchDetailDto(
      branchId: branchId ?? this.branchId,
      clanId: clanId ?? this.clanId,
      clanName: clanName ?? this.clanName,
      branchName: branchName ?? this.branchName,
      generationLevel: generationLevel ?? this.generationLevel,
      parentBranchId: parentBranchId ?? this.parentBranchId,
      representativeId: representativeId ?? this.representativeId,
      representativeName: representativeName ?? this.representativeName,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class CreateChildBranchRequestDto {
  final String parentBranchId;
  final String branchName;
  final String? description;
  const CreateChildBranchRequestDto({
    required this.parentBranchId,
    required this.branchName,
    this.description,
  });
  Map<String, dynamic> toJson() => {
    'parentBranchId': parentBranchId,
    'branchName': branchName.trim(),
    'description': description,
  };
}

/// Request DTO cập nhật thông tin nhánh gốc (`UpdateRootBranchRequest`).
class UpdateRootBranchRequestDto {
  final String branchName;
  final String? description;
  final String? representativeId;
  final bool? transferRepresentative;
  final String? previousBranchReplacementRepresentativeId;

  const UpdateRootBranchRequestDto({
    required this.branchName,
    this.description,
    this.representativeId,
    this.transferRepresentative,
    this.previousBranchReplacementRepresentativeId,
  });

  Map<String, dynamic> toJson() {
    return {
      'branchName': branchName.trim(),
      if (description != null && description!.trim().isNotEmpty)
        'description': description!.trim()
      else
        'description': null,
      if (representativeId != null && representativeId!.trim().isNotEmpty)
        'representativeId': representativeId!.trim()
      else
        'representativeId': null,
      if (transferRepresentative != null)
        'transferRepresentative': transferRepresentative,
      if (previousBranchReplacementRepresentativeId != null &&
          previousBranchReplacementRepresentativeId!.trim().isNotEmpty)
        'previousBranchReplacementRepresentativeId':
            previousBranchReplacementRepresentativeId!.trim(),
    };
  }
}

/// Model node cây phả hệ (`BranchTreeNodeResponse`).
class BranchTreeNodeDto {
  final String branchId;
  final String clanId;
  final String branchName;
  final String clanName;
  final int generationLevel;
  final String? parentBranchId;
  final String? representativeId;
  final String? representativeName;
  final int memberCount;
  final List<BranchTreeNodeDto> children;

  const BranchTreeNodeDto({
    required this.branchId,
    required this.clanId,
    required this.branchName,
    required this.clanName,
    required this.generationLevel,
    this.parentBranchId,
    this.representativeId,
    this.representativeName,
    required this.memberCount,
    this.children = const [],
  });

  factory BranchTreeNodeDto.fromJson(Map<String, dynamic> json) {
    return BranchTreeNodeDto(
      branchId: json['branchId']?.toString() ?? '',
      clanId: json['clanId']?.toString() ?? '',
      branchName: json['branchName']?.toString() ?? '',
      clanName: json['clanName']?.toString() ?? '',
      generationLevel: (json['generationLevel'] as num?)?.toInt() ?? 1,
      parentBranchId: json['parentBranchId']?.toString(),
      representativeId: json['representativeId']?.toString(),
      representativeName: json['representativeName']?.toString(),
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
      children:
          (json['children'] as List<dynamic>?)
              ?.map(
                (e) => BranchTreeNodeDto.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );
  }
}

/// Model thông tin thành viên hiển thị trong bảng sidebar chi nhánh
class BranchMemberItem {
  final String? avatarUrl;
  final String memberId;
  final String fullName;
  final int generation;
  final String? birthDeathInfo;
  final String roleInBranch;
  final String gender;
  final bool isActivated;
  final String? phone;
  final String? email;
  final bool isDateOfBirthRestricted;
  final bool isPhoneRestricted;
  final bool isEmailRestricted;
  final String status;
  final DateTime? dateOfBirth;
  final DateTime? deathDate;
  final String? deathDateLunar;
  final String? burialPlace;
  final String? branchId;
  final String? branchName;
  final String? parentMemberId;

  bool get isDeceased => status.toLowerCase() == 'deceased';

  const BranchMemberItem({
    this.avatarUrl,
    required this.memberId,
    required this.fullName,
    required this.generation,
    this.birthDeathInfo,
    required this.roleInBranch,
    this.gender = 'male',
    this.isActivated = true,
    this.phone,
    this.email,
    this.isDateOfBirthRestricted = false,
    this.isPhoneRestricted = false,
    this.isEmailRestricted = false,
    this.status = 'Living',
    this.dateOfBirth,
    this.deathDate,
    this.deathDateLunar,
    this.burialPlace,
    this.branchId,
    this.branchName,
    this.parentMemberId,
  });

  factory BranchMemberItem.fromJson(Map<String, dynamic> json) {
    final dob = json['dateOfBirth']?.toString();
    final status = json['status']?.toString();
    final deathLunar = json['deathDateLunar']?.toString();
    final isLiving = status != 'Deceased';

    final fieldVisibility = json['fieldVisibility'] as Map<String, dynamic>?;
    final isDobRestricted =
        fieldVisibility != null &&
        fieldVisibility['dateOfBirth']?.toString() == 'RESTRICTED';
    final isPhoneRestricted =
        fieldVisibility != null &&
        fieldVisibility['phoneNumber']?.toString() == 'RESTRICTED';
    final isEmailRestricted =
        fieldVisibility != null &&
        fieldVisibility['email']?.toString() == 'RESTRICTED';

    String? birthDeath;
    if (isDobRestricted) {
      birthDeath = appTr('Ngày sinh riêng tư');
    } else if (dob != null && dob.isNotEmpty) {
      final year = dob.split('-').first;
      if (isLiving) {
        birthDeath = 'Sinh $year';
      } else {
        birthDeath = appTr(
          'Năm sinh: $year${deathLunar != null ? ' • Mất: $deathLunar' : ''}',
        );
      }
    }

    final gen = (json['generation'] as num?)?.toInt() ?? 1;
    final isPlaceholder = json['isPlaceholder'] == true;
    final phone = json['phoneNumber']?.toString();
    final email = json['email']?.toString();
    final deathDate = json['deathDate'] != null
        ? DateTime.tryParse(json['deathDate'].toString())
        : null;
    final dateOfBirth = dob != null ? DateTime.tryParse(dob) : null;
    final burialPlace = json['burialPlace']?.toString();

    return BranchMemberItem(
      avatarUrl: json['avatarUrl'] as String?,
      memberId: json['memberId']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      generation: gen,
      birthDeathInfo: birthDeath,
      roleInBranch: gen == 1
          ? appTr('Khởi Tổ / Trưởng Tộc')
          : appTr('Đời $gen'),
      gender: json['gender']?.toString().toLowerCase() ?? 'unknown',
      isActivated: !isPlaceholder,
      phone: phone,
      email: email,
      isDateOfBirthRestricted: isDobRestricted,
      isPhoneRestricted: isPhoneRestricted,
      isEmailRestricted: isEmailRestricted,
      status: status ?? 'Living',
      dateOfBirth: dateOfBirth,
      deathDate: deathDate,
      deathDateLunar: deathLunar,
      burialPlace: burialPlace,
      branchId: json['branchId']?.toString(),
      branchName: json['branchName']?.toString(),
      parentMemberId: () {
        final raw = json['parentMemberId']?.toString().trim();
        return (raw == null || raw.isEmpty) ? null : raw;
      }(),
    );
  }
}

/// Quy tắc đời tối thiểu khi thêm hậu duệ / cấp mã mời vào chi nhánh:
/// - Nếu nhánh đã có người đại diện (VD: Chi 2 đời 2), con cháu bắt buộc từ đời `branchLevel + 1` trở xuống.
/// - Nếu nhánh chưa có người đại diện, có thể bổ sung từ `branchLevel`.
int computeMinGenerationForBranch({
  required int branchGenerationLevel,
  required bool hasRepresentative,
}) {
  final safeLevel = branchGenerationLevel < 1 ? 1 : branchGenerationLevel;
  return hasRepresentative ? safeLevel + 1 : safeLevel;
}

/// Model hiển thị thông tin chi tiết một chi/nhánh trên Sidebar / BottomSheet
class BranchUiDetail {
  final String id;
  final String name;
  final String badge;
  final String code;
  final String representative;
  final String representativeSubtext;
  final String? representativeId;
  final int memberCount;
  final int activatedMemberCount;
  final String fundAmount;
  final String kycStatus;
  final String description;
  final List<String> successionChain;
  final List<BranchMemberItem> members;
  final bool isRoot;
  final int generationLevel;

  const BranchUiDetail({
    required this.id,
    required this.name,
    required this.badge,
    required this.code,
    required this.representative,
    required this.representativeSubtext,
    this.representativeId,
    required this.memberCount,
    required this.activatedMemberCount,
    required this.fundAmount,
    this.kycStatus = 'Đã xác minh KYC 100%',
    required this.description,
    this.successionChain = const [],
    this.members = const [],
    this.isRoot = false,
    this.generationLevel = 1,
  });

  BranchUiDetail copyWith({
    String? id,
    String? name,
    String? badge,
    String? code,
    String? representative,
    String? representativeSubtext,
    String? representativeId,
    int? memberCount,
    int? activatedMemberCount,
    String? fundAmount,
    String? kycStatus,
    String? description,
    List<String>? successionChain,
    List<BranchMemberItem>? members,
    bool? isRoot,
    int? generationLevel,
  }) {
    return BranchUiDetail(
      id: id ?? this.id,
      name: name ?? this.name,
      badge: badge ?? this.badge,
      code: code ?? this.code,
      representative: representative ?? this.representative,
      representativeSubtext:
          representativeSubtext ?? this.representativeSubtext,
      representativeId: representativeId ?? this.representativeId,
      memberCount: memberCount ?? this.memberCount,
      activatedMemberCount: activatedMemberCount ?? this.activatedMemberCount,
      fundAmount: fundAmount ?? this.fundAmount,
      kycStatus: kycStatus ?? this.kycStatus,
      description: description ?? this.description,
      successionChain: successionChain ?? this.successionChain,
      members: members ?? this.members,
      isRoot: isRoot ?? this.isRoot,
      generationLevel: generationLevel ?? this.generationLevel,
    );
  }

  factory BranchUiDetail.fromTreeNode(
    BranchTreeNodeDto node, {
    List<BranchMemberItem> members = const [],
    String? description,
  }) {
    final isRoot = node.parentBranchId == null || node.generationLevel == 1;
    final repName = node.representativeName ?? appTr('Chưa cập nhật');
    return BranchUiDetail(
      id: node.branchId,
      name: node.branchName,
      badge: isRoot
          ? appTr('KHỞI TỔ • ĐỜI 1')
          : appTr('CHI ĐỜI ${node.generationLevel}'),
      code: node.branchId,
      representative: repName,
      representativeSubtext: isRoot
          ? appTr('Trưởng Tộc • Đại diện Dòng họ')
          : appTr('Đại diện Chi • Đời ${node.generationLevel}'),
      representativeId: node.representativeId,
      memberCount: node.memberCount,
      activatedMemberCount: members.where((m) => m.isActivated).isNotEmpty
          ? members.where((m) => m.isActivated).length
          : node.memberCount,
      fundAmount: '0 đ',
      description:
          description ??
          (isRoot
              ? appTr('Chi nhánh gốc lập gia phả dòng họ.')
              : appTr('Chi nhánh trực thuộc phả hệ dòng họ.')),
      successionChain: [repName],
      members: members,
      isRoot: isRoot,
      generationLevel: node.generationLevel,
    );
  }
}

/// Request DTO cập nhật chi nhánh (bao gồm reparenting / điều chuyển nhánh)
class UpdateBranchRequestDto {
  final String branchName;
  final String? parentBranchId;
  final String? description;
  final String? representativeId;
  final bool? transferRepresentative;
  final String? previousBranchReplacementRepresentativeId;

  const UpdateBranchRequestDto({
    required this.branchName,
    this.parentBranchId,
    this.description,
    this.representativeId,
    this.transferRepresentative,
    this.previousBranchReplacementRepresentativeId,
  });

  Map<String, dynamic> toJson() {
    return {
      'branchName': branchName.trim(),
      'parentBranchId': parentBranchId?.trim(),
      'description': description?.trim(),
      'representativeId': representativeId?.trim(),
      if (transferRepresentative != null)
        'transferRepresentative': transferRepresentative,
      if (previousBranchReplacementRepresentativeId != null &&
          previousBranchReplacementRepresentativeId!.trim().isNotEmpty)
        'previousBranchReplacementRepresentativeId':
            previousBranchReplacementRepresentativeId!.trim(),
    };
  }
}

/// Request DTO điều chuyển thành viên sang chi nhánh khác
class AssignMemberRequestDto {
  final String branchId;

  const AssignMemberRequestDto({required this.branchId});

  Map<String, dynamic> toJson() {
    return {'branchId': branchId.trim()};
  }
}

/// Response DTO kết quả tìm kiếm thành viên từ `GET /api/v1/members/search`
class MemberSearchDto {
  final String memberId;
  final String fullName;
  final int generation;
  final String? branchId;
  final String? branchName;
  final String? status;
  final String? gender;
  final String? dateOfBirth;
  final String? deathDateLunar;
  final bool isPlaceholder;

  const MemberSearchDto({
    required this.memberId,
    required this.fullName,
    required this.generation,
    this.branchId,
    this.branchName,
    this.status,
    this.gender,
    this.dateOfBirth,
    this.deathDateLunar,
    this.isPlaceholder = false,
  });

  factory MemberSearchDto.fromJson(Map<String, dynamic> json) {
    return MemberSearchDto(
      memberId: json['memberId']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      generation: (json['generation'] as num?)?.toInt() ?? 1,
      branchId: json['branchId']?.toString(),
      branchName: json['branchName']?.toString(),
      status: json['status']?.toString(),
      gender: json['gender']?.toString(),
      dateOfBirth: json['dateOfBirth']?.toString(),
      deathDateLunar: json['deathDateLunar']?.toString(),
      isPlaceholder: json['isPlaceholder'] == true,
    );
  }
}

/// Payload yêu cầu cập nhật tình trạng sinh/tử (US-27)
class UpdateLifeStatusRequestDto {
  final String status;
  final DateTime? deathDate;
  final String? burialPlace;

  const UpdateLifeStatusRequestDto({
    required this.status,
    this.deathDate,
    this.burialPlace,
  });

  bool get isDeceased => status.toLowerCase() == 'deceased';

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'deathDate': deathDate != null
          ? '${deathDate!.year.toString().padLeft(4, '0')}-${deathDate!.month.toString().padLeft(2, '0')}-${deathDate!.day.toString().padLeft(2, '0')}'
          : null,
      'burialPlace': burialPlace,
    };
  }
}
