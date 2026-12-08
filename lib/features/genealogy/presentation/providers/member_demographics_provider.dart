import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/profile_provider.dart';

import '../../data/models/member_demographics_models.dart';
import '../../data/repositories/genealogy_repository_impl.dart';
import 'genealogy_providers.dart';

class MemberDemographicsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> save(
    String memberId,
    MemberDemographicsRequest request, {
    String? branchId,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(genealogyRepositoryProvider)
          .updateDemographics(memberId, request);
      if (branchId != null) invalidateData(branchId);
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(error, stack);
      rethrow;
    }
  }

  Future<void> saveContact(
    String memberId,
    String branchId,
    MemberContactRequest request,
  ) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(genealogyRepositoryProvider)
          .updateContact(memberId, request);
      invalidateData(branchId);
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(error, stack);
      rethrow;
    }
  }

  Future<void> createMember(
    String branchId,
    CreateMemberProfileRequest request,
  ) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(genealogyRepositoryProvider)
          .createMember(branchId, request);
      invalidateData(branchId);
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(error, stack);
      rethrow;
    }
  }

  void invalidateData(String branchId) {
    ref.invalidate(profileProvider);
    ref.invalidate(branchMembersProvider(branchId));
    ref.invalidate(branchTreeProvider);
    ref.invalidate(clanMembersProvider);
    ref.invalidate(genealogyMemberListProvider);
    ref.invalidate(memberSearchResultsProvider);
  }

  Future<void> refresh(String branchId) async {
    invalidateData(branchId);
    await Future.wait([
      ref.read(branchMembersProvider(branchId).future),
      ref.read(branchTreeProvider.future),
      ref.read(clanMembersProvider.future),
    ], eagerError: true).timeout(const Duration(seconds: 15));
  }
}

final memberDemographicsProvider =
    NotifierProvider<MemberDemographicsNotifier, AsyncValue<void>>(
      MemberDemographicsNotifier.new,
    );
