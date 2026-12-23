import '../models/member_demographics_models.dart';

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/family_branch.dart';
import '../../domain/repositories/genealogy_repository.dart';
import '../datasources/genealogy_remote_datasource.dart';
import '../models/branch_models.dart';
import '../models/member_import_models.dart';
import '../models/privacy_setting_models.dart';

class GenealogyRepositoryImpl implements GenealogyRepository {
  @override
  Future<void> updateContact(String memberId, MemberContactRequest request) =>
      _remoteDataSource.updateContact(memberId, request);
  @override
  Future<void> createMember(
    String branchId,
    CreateMemberProfileRequest request,
  ) => _remoteDataSource.createMember(branchId, request);

  @override
  Future<void> updateDemographics(
    String memberId,
    MemberDemographicsRequest request,
  ) => _remoteDataSource.updateDemographics(memberId, request);
  final GenealogyRemoteDataSource _remoteDataSource;

  GenealogyRepositoryImpl(this._remoteDataSource);

  @override
  Future<FamilyBranchDetail> getRootBranch() async {
    final dto = await _remoteDataSource.getRootBranch();
    return _toEntity(dto);
  }

  @override
  Future<FamilyBranchDetail> updateRootBranch(
    UpdateRootBranchRequestDto request,
  ) async {
    final dto = await _remoteDataSource.updateRootBranch(request);
    return _toEntity(dto);
  }

  @override
  Future<BranchTreeNodeDto> getBranchTree() {
    return _remoteDataSource.getBranchTree();
  }

  @override
  Future<List<BranchMemberItem>> getBranchMembers(String branchId) {
    return _remoteDataSource.getBranchMembers(branchId);
  }

  @override
  Future<List<BranchMemberItem>> getClanMembers() {
    return _remoteDataSource.getClanMembers();
  }

  @override
  Future<BranchDetailDto> updateBranch(
    String branchId,
    UpdateBranchRequestDto request,
  ) {
    return _remoteDataSource.updateBranch(branchId, request);
  }

  @override
  Future<BranchDetailDto> createChildBranch(
    CreateChildBranchRequestDto request,
  ) => _remoteDataSource.createChildBranch(request);

  @override
  Future<void> deleteBranch(String branchId) =>
      _remoteDataSource.deleteBranch(branchId);

  @override
  Future<void> assignMemberToBranch(String memberId, String branchId) {
    return _remoteDataSource.assignMemberToBranch(memberId, branchId);
  }

  @override
  Future<List<MemberSearchDto>> searchMembers({
    String? keyword,
    String? memberId,
    String? fullName,
    int? generation,
    String? branchId,
    String? status,
  }) {
    return _remoteDataSource.searchMembers(
      keyword: keyword,
      memberId: memberId,
      fullName: fullName,
      generation: generation,
      branchId: branchId,
      status: status,
    );
  }

  @override
  Future<MemberPrivacySettingDto> getMyPrivacySettings() {
    return _remoteDataSource.getMyPrivacySettings();
  }

  @override
  Future<MemberPrivacySettingDto> updateMyPrivacySettings(
    UpdateMemberPrivacySettingRequestDto request,
  ) {
    return _remoteDataSource.updateMyPrivacySettings(request);
  }

  @override
  Future<void> updateLifeStatus({
    required String memberId,
    required UpdateLifeStatusRequestDto request,
  }) {
    return _remoteDataSource.updateLifeStatus(
      memberId: memberId,
      request: request,
    );
  }

  @override
  Future<Uint8List> downloadImportTemplate() {
    return _remoteDataSource.downloadImportTemplate();
  }

  @override
  Future<ImportMembersPreviewResponseDto> previewMemberImport({
    required Uint8List bytes,
    required String fileName,
  }) {
    return _remoteDataSource.previewMemberImport(
      bytes: bytes,
      fileName: fileName,
    );
  }

  @override
  Future<ImportMembersConfirmResponseDto> confirmMemberImport(
    ConfirmMemberImportRequestDto request,
  ) {
    return _remoteDataSource.confirmMemberImport(request);
  }

  FamilyBranchDetail _toEntity(BranchDetailDto dto) {
    return FamilyBranchDetail(
      branchId: dto.branchId,
      clanId: dto.clanId,
      clanName: dto.clanName,
      branchName: dto.branchName,
      generationLevel: dto.generationLevel,
      parentBranchId: dto.parentBranchId,
      representativeId: dto.representativeId,
      representativeName: dto.representativeName,
      description: dto.description,
      createdAt: dto.createdAt,
    );
  }
}

final genealogyRepositoryProvider = Provider<GenealogyRepository>((ref) {
  final remoteDataSource = ref.watch(genealogyRemoteDataSourceProvider);
  return GenealogyRepositoryImpl(remoteDataSource);
});
