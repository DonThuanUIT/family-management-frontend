import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/member_demographics_models.dart';
import '../../data/repositories/genealogy_repository_impl.dart';
import 'genealogy_providers.dart';

class MemberDemographicsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> save(String memberId, MemberDemographicsRequest request) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(genealogyRepositoryProvider)
          .updateDemographics(memberId, request);
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(error, stack);
      rethrow;
    }
  }

  Future<void> refresh(String branchId) async {
    ref.invalidate(branchMembersProvider(branchId));
    ref.invalidate(branchTreeProvider);
    ref.invalidate(clanMembersProvider);
    ref.invalidate(genealogyMemberListProvider);
    ref.invalidate(memberSearchResultsProvider);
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
