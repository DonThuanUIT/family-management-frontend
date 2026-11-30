import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../finance/data/models/ledger_adjustment_models.dart';
import '../../data/datasources/event_remote_datasource.dart';
import '../../data/models/event_lock_precheck_models.dart';
import '../../data/models/event_models.dart';
import 'event_providers.dart';

/// Provider quét thẩm định tiền khóa sổ sự kiện (Lock Precheck - US-57)
final eventLockPrecheckProvider =
    FutureProvider.family<EventLockPrecheckModel, String>((ref, eventId) async {
      final datasource = ref.watch(eventRemoteDataSourceProvider);
      return await datasource.getLockPrecheck(eventId);
    });

final eventSurplusTransferProvider = FutureProvider.autoDispose
    .family<LedgerHistoryItemModel?, String>((ref, eventId) {
      return ref
          .watch(eventRemoteDataSourceProvider)
          .getSurplusTransfer(eventId);
    });

/// Controller xử lý thao tác Khóa sổ sự kiện với xác thực 2 lớp (US-13, US-58)
class EventLockController {
  final Ref _ref;

  EventLockController(this._ref);

  EventRemoteDataSource get _datasource =>
      _ref.read(eventRemoteDataSourceProvider);

  /// Khóa sổ sự kiện và tự động kết chuyển thặng dư vào Quỹ chung trên Sổ cái bất biến
  Future<EventModel> closeEvent(String eventId) async {
    final closedEvent = await _datasource.closeEvent(eventId);
    // Invalidate các cache liên quan
    _ref.invalidate(eventLockPrecheckProvider(eventId));
    _ref.invalidate(eventBudgetSummaryProvider(eventId));
    _ref.invalidate(eventSurplusTransferProvider(eventId));
    await _ref.read(eventListProvider.notifier).loadEvents();
    return closedEvent;
  }
}

final eventLockControllerProvider = Provider<EventLockController>((ref) {
  return EventLockController(ref);
});
