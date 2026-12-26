import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/secure_token_storage.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/datasources/death_anniversary_remote_datasource.dart';
import '../../data/models/death_anniversary_models.dart';

import '../../../../core/l10n/app_translator.dart';

class DeathAnniversaryState {
  final int windowDays;
  final List<DeathAnniversaryDto> anniversaries;
  final Map<String, List<DeathAnniversaryReminderDto>> remindersByMemberId;
  final String? loadingRemindersMemberId;
  final bool isLoading;
  final bool isScanning;
  final String? errorMessage;
  final String? scanMessage;

  const DeathAnniversaryState({
    this.windowDays = 30,
    this.anniversaries = const [],
    this.remindersByMemberId = const {},
    this.loadingRemindersMemberId,
    this.isLoading = false,
    this.isScanning = false,
    this.errorMessage,
    this.scanMessage,
  });

  int get dueMilestoneCount =>
      anniversaries.where((item) => item.daysRemaining <= 14).length;

  int get remindedCount =>
      anniversaries.where((item) => item.isReminded).length;

  DeathAnniversaryState copyWith({
    int? windowDays,
    List<DeathAnniversaryDto>? anniversaries,
    Map<String, List<DeathAnniversaryReminderDto>>? remindersByMemberId,
    String? Function()? loadingRemindersMemberId,
    bool? isLoading,
    bool? isScanning,
    String? Function()? errorMessage,
    String? Function()? scanMessage,
  }) {
    return DeathAnniversaryState(
      windowDays: windowDays ?? this.windowDays,
      anniversaries: anniversaries ?? this.anniversaries,
      remindersByMemberId: remindersByMemberId ?? this.remindersByMemberId,
      loadingRemindersMemberId: loadingRemindersMemberId != null
          ? loadingRemindersMemberId()
          : this.loadingRemindersMemberId,
      isLoading: isLoading ?? this.isLoading,
      isScanning: isScanning ?? this.isScanning,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      scanMessage: scanMessage != null ? scanMessage() : this.scanMessage,
    );
  }
}

class DeathAnniversaryNotifier extends Notifier<DeathAnniversaryState> {
  DeathAnniversaryRemoteDataSource get _dataSource =>
      ref.read(deathAnniversaryRemoteDataSourceProvider);

  @override
  DeathAnniversaryState build() {
    ref.watch(privateSessionRevisionProvider);
    return const DeathAnniversaryState();
  }

  Future<void> loadUpcoming({int? days}) async {
    final targetDays = days ?? state.windowDays;
    state = state.copyWith(
      windowDays: targetDays,
      isLoading: true,
      errorMessage: () => null,
    );
    try {
      final list = await _dataSource.getUpcomingAnniversaries(days: targetDays);
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, anniversaries: list);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: () => formatErrorMessage(e),
      );
    }
  }

  Future<void> loadRemindersForMember(String memberId) async {
    state = state.copyWith(
      loadingRemindersMemberId: () => memberId,
      errorMessage: () => null,
    );
    try {
      final reminders = await _dataSource.getRemindersOfMember(memberId);
      if (!ref.mounted) return;
      final nextMap = Map<String, List<DeathAnniversaryReminderDto>>.from(
        state.remindersByMemberId,
      )..[memberId] = reminders;
      state = state.copyWith(
        remindersByMemberId: nextMap,
        loadingRemindersMemberId: () => null,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        loadingRemindersMemberId: () => null,
        errorMessage: () => formatErrorMessage(e),
      );
    }
  }

  Future<bool> triggerManualScan({String? date}) async {
    state = state.copyWith(
      isScanning: true,
      errorMessage: () => null,
      scanMessage: () => null,
    );
    try {
      final result = await _dataSource.triggerScan(date: date);
      if (!ref.mounted) return false;
      final list = await _dataSource.getUpcomingAnniversaries(
        days: state.windowDays,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        isScanning: false,
        anniversaries: list,
        scanMessage: () => appTr(
          'Đã đối chiếu ngày giỗ (${result.referenceDate}): gửi ${result.remindersSent} nhắc nhở.',
        ),
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isScanning: false,
        errorMessage: () => formatErrorMessage(e),
      );
      return false;
    }
  }
}

final deathAnniversaryProvider =
    NotifierProvider<DeathAnniversaryNotifier, DeathAnniversaryState>(
      DeathAnniversaryNotifier.new,
    );
