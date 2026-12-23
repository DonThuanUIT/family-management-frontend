import '../../data/models/member_demographics_models.dart';

import 'dart:typed_data';

import '../entities/family_branch.dart';
import '../../data/models/branch_models.dart';
import '../../data/models/member_import_models.dart';
import '../../data/models/privacy_setting_models.dart';

abstract class GenealogyRepository {
  Future<void> updateContact(String memberId, MemberContactRequest request);
  Future<void> createMember(
    String branchId,
    CreateMemberProfileRequest request,
  );

  Future<void> updateDemographics(
    String memberId,
    MemberDemographicsRequest request,
  );
  Future<FamilyBranchDetail> getRootBranch();
  Future<FamilyBranchDetail> updateRootBranch(
    UpdateRootBranchRequestDto request,
  );
  Future<BranchTreeNodeDto> getBranchTree();
  Future<List<BranchMemberItem>> getBranchMembers(String branchId);
  Future<List<BranchMemberItem>> getClanMembers();
  Future<BranchDetailDto> updateBranch(
    String branchId,
    UpdateBranchRequestDto request,
  );
  Future<BranchDetailDto> createChildBranch(
    CreateChildBranchRequestDto request,
  );
  Future<void> deleteBranch(String branchId);
  Future<void> assignMemberToBranch(String memberId, String branchId);
  Future<List<MemberSearchDto>> searchMembers({
    String? keyword,
    String? memberId,
    String? fullName,
    int? generation,
    String? branchId,
    String? status,
  });
  Future<MemberPrivacySettingDto> getMyPrivacySettings();
  Future<MemberPrivacySettingDto> updateMyPrivacySettings(
    UpdateMemberPrivacySettingRequestDto request,
  );
  Future<void> updateLifeStatus({
    required String memberId,
    required UpdateLifeStatusRequestDto request,
  });
  Future<Uint8List> downloadImportTemplate();
  Future<ImportMembersPreviewResponseDto> previewMemberImport({
    required Uint8List bytes,
    required String fileName,
  });
  Future<ImportMembersConfirmResponseDto> confirmMemberImport(
    ConfirmMemberImportRequestDto request,
  );
}
