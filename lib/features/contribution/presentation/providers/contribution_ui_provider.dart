import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/storage/secure_token_storage.dart';
import '../../../event/data/repositories/event_repository_impl.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../data/models/contribution_models.dart';
import '../../data/repositories/contribution_repository_impl.dart';
import '../../domain/repositories/contribution_repository.dart';
import 'branch_recursive_contribution_providers.dart';

final canManageContributionEventProvider = Provider.autoDispose
    .family<bool, String>((ref, eventId) {
      final session = ref.watch(dualRbacSessionProvider);
      final events = ref.watch(eventListProvider).events;
      final summary = events
          .where((event) => event.eventId == eventId)
          .firstOrNull;
      if (summary?.isClosed == true) return false;
      if (summary != null && (session.isAdmin || session.isClanHead))
        return true;
      if (session.memberId.isEmpty) return false;
      final event = ref.watch(eventDetailsProvider(eventId)).value;
      if (event == null || event.isClosed) return false;
      return session.isAdmin ||
          session.isClanHead ||
          event.personnel.any(
            (person) =>
                person.memberId == session.memberId &&
                !person.isReadOnly &&
                (person.roleEnum == EventContextualRole.eventTreasurer ||
                    person.roleEnum == EventContextualRole.headOfOrganizer),
          );
    });

/// Trạng thái dữ liệu giao diện Tiếp nhận đóng góp và Quản lý tài sản.
class ContributionUiState {
  final List<ElectronicReceiptDto> cashReceipts;
  final List<InKindElectronicReceiptDto> inKindReceipts;
  final List<ClanAssetDto> clanAssets;
  final String searchQuery;
  final bool isLoading;
  final bool isLiveConnected;
  final String? errorMessage;

  const ContributionUiState({
    this.cashReceipts = const [],
    this.inKindReceipts = const [],
    this.clanAssets = const [],
    this.searchQuery = '',
    this.isLoading = false,
    this.isLiveConnected = false,
    this.errorMessage,
  });

  ContributionUiState copyWith({
    List<ElectronicReceiptDto>? cashReceipts,
    List<InKindElectronicReceiptDto>? inKindReceipts,
    List<ClanAssetDto>? clanAssets,
    String? searchQuery,
    bool? isLoading,
    bool? isLiveConnected,
    String? errorMessage,
  }) {
    return ContributionUiState(
      cashReceipts: cashReceipts ?? this.cashReceipts,
      inKindReceipts: inKindReceipts ?? this.inKindReceipts,
      clanAssets: clanAssets ?? this.clanAssets,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      isLiveConnected: isLiveConnected ?? this.isLiveConnected,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  // Thống kê nhanh
  double get totalCashAmount =>
      cashReceipts.fold(0.0, (sum, item) => sum + item.amount);

  double get totalInKindConvertedAmount => inKindReceipts.fold(
    0.0,
    (sum, item) => sum + item.convertedMonetaryValue,
  );

  int get pendingInKindCount => inKindReceipts
      .where((item) => item.processingStatus == InKindProcessingStatus.Pending)
      .length;

  int get consumedInKindCount => inKindReceipts
      .where((item) => item.processingStatus == InKindProcessingStatus.Consumed)
      .length;

  int get returnedInKindCount => inKindReceipts
      .where((item) => item.processingStatus == InKindProcessingStatus.Returned)
      .length;

  int get processedInKindCount => inKindReceipts
      .where(
        (item) =>
            item.processingStatus == InKindProcessingStatus.Consumed ||
            item.processingStatus == InKindProcessingStatus.Returned,
      )
      .length;

  double get totalAssetValue =>
      clanAssets.fold(0.0, (sum, item) => sum + item.assessedValue);

  int get totalAssetItemCount =>
      clanAssets.fold(0, (sum, item) => sum + item.quantity);
}

class ContributionUiNotifier extends Notifier<ContributionUiState> {
  ContributionRepository get _repository =>
      ref.read(contributionRepositoryProvider);

  @override
  ContributionUiState build() {
    ref.watch(privateSessionRevisionProvider);
    final initial = _createInitialData();
    // Tự động gọi API backend ở nền (nếu backend đang chạy và có mạng)
    Future.microtask(() => fetchFromBackend());
    return initial;
  }

  /// Tải dữ liệu thật từ Backend qua REST API
  Future<void> fetchFromBackend({String? eventId}) async {
    final cashList = <ElectronicReceiptDto>[
      if (eventId != null)
        ...state.cashReceipts.where((receipt) => receipt.eventId != eventId),
    ];
    final inKindList = <InKindElectronicReceiptDto>[
      if (eventId != null)
        ...state.inKindReceipts.where((receipt) => receipt.eventId != eventId),
    ];
    List<ClanAssetDto> assets = state.clanAssets;
    String? errorMessage;
    try {
      final eventIds = eventId == null
          ? (await ref.read(eventRepositoryProvider).getEvents()).map(
              (event) => event.eventId,
            )
          : [eventId];
      await Future.wait(
        eventIds.map((id) async {
          await Future.wait([
            _repository
                .getCashContributionsByEvent(eventId: id)
                .then(cashList.addAll),
            _repository
                .getInKindContributionsByEvent(eventId: id)
                .then(inKindList.addAll),
          ]);
        }),
      );
    } catch (_) {
      errorMessage = 'Không thể tải đầy đủ dữ liệu đóng góp.';
    }

    try {
      assets = await _repository.getClanAssets();
    } catch (_) {
      errorMessage ??= 'Không thể tải danh sách tài sản.';
    }

    state = state.copyWith(
      cashReceipts: cashList,
      inKindReceipts: inKindList,
      clanAssets: assets,
      isLiveConnected: errorMessage == null,
      errorMessage: errorMessage,
    );
  }

  ContributionUiState _createInitialData() {
    return const ContributionUiState(
      cashReceipts: [],
      inKindReceipts: [],
      clanAssets: [],
    );
  }

  // Ghi nhận tiền mặt / chuyển khoản trực tiếp qua Backend API
  Future<ElectronicReceiptDto> recordCashContribution({
    required String eventId,
    required String payerMemberId,
    required String payerMemberName,
    required double amount,
    required PaymentMethod paymentMethod,
    List<MemberAllocationDto> allocations = const [],
  }) async {
    final effectiveAllocations = allocations.isNotEmpty
        ? allocations
        : [
            MemberAllocationDto(
              memberId: payerMemberId,
              memberName: payerMemberName,
              generation: 'Thành viên',
              amount: amount,
              percentage: 100.0,
            ),
          ];

    final remoteReceipt = await _repository.recordCashContribution(
      eventId: eventId,
      payerMemberId: payerMemberId,
      amount: amount,
      paymentMethod: paymentMethod,
      allocations: effectiveAllocations,
    );
    await fetchFromBackend(eventId: eventId);
    ref.invalidate(branchRecursiveContributionProvider);
    return remoteReceipt;
  }

  // Ghi nhận hiện vật cúng tiến trực tiếp qua Backend API
  Future<InKindElectronicReceiptDto> recordInKindContribution({
    required String eventId,
    required String payerMemberId,
    required String payerMemberName,
    required String itemName,
    required double quantity,
    required String unit,
    required ConversionMethod conversionMethod,
    required double convertedMonetaryValue,
    String? benchmarkId,
    String? invoiceReference,
    List<MemberAllocationDto> allocations = const [],
  }) async {
    final effectiveAllocations = allocations.isNotEmpty
        ? allocations
        : [
            MemberAllocationDto(
              memberId: payerMemberId,
              memberName: payerMemberName,
              generation: 'Thành viên',
              amount: convertedMonetaryValue,
              percentage: 100.0,
            ),
          ];

    final remoteReceipt = await _repository.recordInKindContribution(
      eventId: eventId,
      payerMemberId: payerMemberId,
      itemName: itemName,
      quantity: quantity,
      unit: unit,
      conversionMethod: conversionMethod,
      convertedMonetaryValue: convertedMonetaryValue,
      benchmarkId: benchmarkId,
      invoiceReference: invoiceReference,
      allocations: effectiveAllocations,
    );
    await fetchFromBackend(eventId: eventId);
    ref.invalidate(branchRecursiveContributionProvider);
    return remoteReceipt;
  }

  // Phân loại vòng đời hiện vật sau sự kiện trực tiếp qua Backend API
  Future<void> processInKindLifecycle({
    required String contributionId,
    required InKindProcessingStatus targetStatus,
    String? storageLocation,
  }) async {
    await _repository.processInKindLifecycle(
      contributionId: contributionId,
      targetStatus: targetStatus,
      storageLocation: storageLocation,
    );
    await fetchFromBackend();
  }

  /// Trực tiếp đăng ký bảo vật, đồ thờ gia truyền vào kho dòng họ (Task #74)
  void addDirectClanAsset({
    required String assetName,
    required int quantity,
    required String unit,
    required double assessedValue,
    required String storageLocation,
    String? originDonorName,
  }) {
    final randAssetId = 100 + (assetName.hashCode.abs() % 900);
    final asset = ClanAssetDto(
      assetId: 'AST-2026-$randAssetId',
      assetName: assetName,
      quantity: quantity,
      unit: unit,
      assessedValue: assessedValue,
      storageLocation: storageLocation,
      originDonorName: originDonorName,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(clanAssets: [asset, ...state.clanAssets]);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<void> auditClanAsset({
    required String assetId,
    required int actualQuantity,
    required String conditionStatus,
    String? storageLocation,
    String? notes,
  }) async {
    await _repository.auditClanAsset(
      assetId,
      AuditClanAssetRequestDto(
        actualQuantity: actualQuantity,
        conditionStatus: conditionStatus,
        storageLocation: storageLocation,
        notes: notes,
      ),
    );
    ref.invalidate(clanAssetAuditsProvider(assetId));
    await fetchFromBackend();
  }

  Future<void> reconcileContribution({
    required String contributionId,
    required String bankTransactionCode,
    String? transferProofUrl,
    String? note,
  }) async {
    await _repository.reconcileContribution(
      contributionId,
      ReconcileContributionRequestDto(
        bankTransactionCode: bankTransactionCode,
        transferProofUrl: transferProofUrl,
        note: note,
      ),
    );
    await fetchFromBackend();
  }

  Future<ClanBankingInfoDto> updateClanBankingInfo(
    UpdateClanBankingRequestDto request,
  ) async {
    final updated = await _repository.updateClanBankingInfo(request);
    ref.invalidate(clanBankingInfoProvider);
    return updated;
  }

  Future<EventItemBenchmarkDto> createEventItemBenchmark({
    required String eventId,
    required CreateEventItemBenchmarkRequestDto request,
  }) async {
    final result = await _repository.createEventItemBenchmark(
      eventId: eventId,
      request: request,
    );
    ref.invalidate(clanBenchmarksProvider);
    ref.invalidate(eventBenchmarksProvider(eventId));
    return result;
  }

  Future<void> deleteEventItemBenchmark({
    required String eventId,
    required String benchmarkId,
  }) async {
    await _repository.deleteEventItemBenchmark(
      eventId: eventId,
      benchmarkId: benchmarkId,
    );
    ref.invalidate(clanBenchmarksProvider);
    ref.invalidate(eventBenchmarksProvider(eventId));
  }
}

final contributionUiProvider =
    NotifierProvider<ContributionUiNotifier, ContributionUiState>(
      ContributionUiNotifier.new,
    );

/// Provider Lịch sử đóng góp cá nhân và nhánh gia đình (US-49, Task #175)
final myContributionHistoryProvider =
    FutureProvider.family<MemberContributionHistoryResponseDto, bool>((
      ref,
      includeFamily,
    ) async {
      final repo = ref.watch(contributionRepositoryProvider);
      return repo.getMyContributionHistory(includeFamily: includeFamily);
    });

/// Provider Danh sách giao dịch chuyển khoản chưa đối soát cho Thủ quỹ (US-50, Task #178)
final unreconciledContributionsProvider =
    FutureProvider.family<List<UnreconciledContributionDto>, String?>((
      ref,
      eventId,
    ) async {
      final repo = ref.watch(contributionRepositoryProvider);
      return repo.getUnreconciledContributions(eventId: eventId);
    });

/// Provider Lịch sử kiểm kê tài sản dòng họ (US-52, Task #184)
final clanAssetAuditsProvider =
    FutureProvider.family<List<ClanAssetAuditResponseDto>, String>((
      ref,
      assetId,
    ) async {
      final repo = ref.watch(contributionRepositoryProvider);
      return repo.getClanAssetAudits(assetId);
    });

/// Provider Kiểm tra chốt hiện vật sự kiện trước khi đóng (US-51, Task #181)
final eventPendingInKindCheckProvider =
    FutureProvider.family<EventPendingInKindCheckResponseDto, String>((
      ref,
      eventId,
    ) async {
      final repo = ref.watch(contributionRepositoryProvider);
      return repo.checkPendingInKindContributions(eventId);
    });

/// Provider Thông tin tài khoản ngân hàng dòng họ (Multi-tenant Clan Banking Info, US-53)
final clanBankingInfoProvider = FutureProvider<ClanBankingInfoDto>((ref) async {
  final repo = ref.watch(contributionRepositoryProvider);
  return repo.getClanBankingInfo();
});

/// Provider Tổng đóng góp đệ quy của chi nhánh (US-11 & US-49)
final branchRecursiveContributionSummaryProvider =
    FutureProvider.family<BranchRecursiveContributionDto, String>((
      ref,
      branchId,
    ) async {
      final repo = ref.watch(contributionRepositoryProvider);
      return repo.getBranchRecursiveContributionSummary(branchId);
    });

/// Provider Danh sách định mức hiện vật cúng tiến của toàn Dòng Họ (US-10)
final clanBenchmarksProvider = FutureProvider<List<EventItemBenchmarkDto>>((
  ref,
) async {
  final repo = ref.watch(contributionRepositoryProvider);
  return repo.getAllClanBenchmarks();
});

/// Provider Danh sách định mức hiện vật theo Sự kiện (US-10)
final eventBenchmarksProvider =
    FutureProvider.family<List<EventItemBenchmarkDto>, String>((
      ref,
      eventId,
    ) async {
      final repo = ref.watch(contributionRepositoryProvider);
      return repo.getEventItemBenchmarks(eventId);
    });
