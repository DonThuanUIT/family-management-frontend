import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/security/rbac_models.dart';
import '../../../../core/storage/secure_token_storage.dart';
import '../../../../core/widgets/error_message_box.dart';

import '../../data/models/event_budget_models.dart';
import '../../data/models/event_models.dart';
import '../../data/repositories/event_repository_impl.dart';
import '../../domain/repositories/event_repository.dart';

import '../../../../core/l10n/app_translator.dart';

class EventListState {
  final bool isLoading;
  final String? errorMessage;
  final List<EventModel> events;
  final String selectedFilter; // 'all', 'open', 'ongoing', 'completed'
  final String searchQuery;

  const EventListState({
    this.isLoading = false,
    this.errorMessage,
    this.events = const [],
    this.selectedFilter = 'all',
    this.searchQuery = '',
  });

  List<EventModel> get filteredEvents {
    return events.where((event) {
      // 1. Lọc theo trạng thái
      if (selectedFilter == 'open' && event.status != 'RegistrationOpen') {
        return false;
      }
      if (selectedFilter == 'ongoing' && event.status != 'Ongoing') {
        return false;
      }
      if (selectedFilter == 'completed' &&
          event.status != 'Closed' &&
          event.status != 'Ended') {
        return false;
      }

      // 2. Lọc theo từ khóa tìm kiếm
      if (searchQuery.trim().isNotEmpty) {
        final q = searchQuery.toLowerCase().trim();
        final nameMatch = event.eventName.toLowerCase().contains(q);
        final locMatch = event.location.toLowerCase().contains(q);
        final lunarMatch =
            event.eventDateLunar?.toLowerCase().contains(q) ?? false;
        if (!nameMatch && !locMatch && !lunarMatch) return false;
      }

      return true;
    }).toList();
  }

  String get yearRange {
    final years =
        events.map((event) => event.eventDatetime.year).toSet().toList()
          ..sort();
    if (years.isEmpty) return '';
    if (years.length == 1) return years.first.toString();
    return '${years.first}–${years.last}';
  }

  // KPI Metrics
  int get openEventsCount => events
      .where((e) => e.status == 'RegistrationOpen' || e.status == 'Ongoing')
      .length;

  double get totalBudgetMillions {
    final sum = events.fold<double>(0.0, (acc, e) => acc + e.estimatedBudget);
    return sum / 1000000;
  }

  double? get averageTaskCompletionRate {
    final withTasks = events.where((e) => e.totalTasks > 0).toList();
    if (withTasks.isEmpty) return null;
    final totalCompleted = withTasks.fold<int>(
      0,
      (acc, e) => acc + e.completedTasks,
    );
    final totalAll = withTasks.fold<int>(0, (acc, e) => acc + e.totalTasks);
    if (totalAll == 0) return null;
    return (totalCompleted / totalAll) * 100.0;
  }

  int get totalRegisteredHouseholds =>
      events.fold<int>(0, (acc, e) => acc + e.registeredHouseholds);

  EventListState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<EventModel>? events,
    String? selectedFilter,
    String? searchQuery,
  }) {
    return EventListState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      events: events ?? this.events,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class EventListNotifier extends Notifier<EventListState> {
  EventRepository get _repository => ref.read(eventRepositoryProvider);
  int _request = 0;
  String? _lastMutationError;

  String? get lastMutationError => _lastMutationError;

  @override
  EventListState build() {
    ref.watch(privateSessionRevisionProvider);
    _request++;
    return const EventListState();
  }

  Future<void> loadEvents({bool showLoading = false}) async {
    final request = ++_request;
    if (state.events.isEmpty || showLoading) {
      state = state.copyWith(isLoading: true, errorMessage: null);
    }
    try {
      final list = await _repository.getEvents();
      if (!ref.mounted || request != _request) return;
      ref
          .read(dualRbacSessionProvider.notifier)
          .syncEventRolesFromEvents(list, pruneMissingEvents: true);
      state = state.copyWith(isLoading: false, events: list);
    } catch (e) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: appTr('Không thể tải danh sách sự kiện: ${e.toString()}'),
      );
    }
  }

  void setFilter(String filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<EventCreationResult> createEvent(
    CreateEventRequestDto request, {
    AssignPersonnelRequestDto? personnel,
  }) async {
    _lastMutationError = null;
    final EventModel created;
    try {
      created = await _repository.createEvent(request);
    } catch (e) {
      _lastMutationError = formatErrorMessage(e);
      return EventCreationResult.failed;
    }
    state = state.copyWith(events: [created, ...state.events]);
    if (personnel != null &&
        !await assignPersonnel(created.eventId, personnel)) {
      return EventCreationResult.createdWithoutPersonnel;
    }
    return EventCreationResult.created;
  }

  Future<bool> updateStatus(String eventId, String newStatus) async {
    _lastMutationError = null;
    try {
      final updated = await _repository.updateEventStatus(eventId, newStatus);
      final list = state.events
          .map((e) => e.eventId == eventId ? updated : e)
          .toList();
      ref
          .read(dualRbacSessionProvider.notifier)
          .syncEventRolesFromEvent(updated);
      state = state.copyWith(events: list);
      return true;
    } catch (e) {
      _lastMutationError = formatErrorMessage(e);
      return false;
    }
  }

  Future<bool> assignPersonnel(
    String eventId,
    AssignPersonnelRequestDto request,
  ) async {
    _lastMutationError = null;
    try {
      final personnel = await _repository.assignPersonnel(eventId, request);
      EventModel? updatedEvent;
      final list = state.events.map((e) {
        if (e.eventId == eventId) {
          updatedEvent = e.copyWith(personnel: personnel);
          return updatedEvent!;
        }
        return e;
      }).toList();
      ref
          .read(dualRbacSessionProvider.notifier)
          .syncEventRolesFromEvent(
            updatedEvent ??
                {'eventId': eventId, 'status': 'Draft', 'personnel': personnel},
          );
      ref.invalidate(eventDetailsProvider(eventId));
      state = state.copyWith(events: list);
      return true;
    } catch (e) {
      _lastMutationError = formatErrorMessage(e);
      return false;
    }
  }

  Future<bool> updateEvent(
    String eventId,
    UpdateEventRequestDto request,
  ) async {
    _lastMutationError = null;
    try {
      final updated = await _repository.updateEvent(eventId, request);
      final list = state.events
          .map((e) => e.eventId == eventId ? updated : e)
          .toList();
      ref
          .read(dualRbacSessionProvider.notifier)
          .syncEventRolesFromEvent(updated);
      state = state.copyWith(events: list);
      return true;
    } catch (e) {
      _lastMutationError = formatErrorMessage(e);
      return false;
    }
  }
}

enum EventCreationResult { created, createdWithoutPersonnel, failed }

final eventListProvider = NotifierProvider<EventListNotifier, EventListState>(
  EventListNotifier.new,
);

final eventNotificationsProvider =
    FutureProvider.family<List<EventNotificationModel>, String>((
      ref,
      eventId,
    ) async {
      final repo = ref.watch(eventRepositoryProvider);
      return repo.getEventNotifications(eventId);
    });

final pendingRegistrationsProvider = FutureProvider.autoDispose
    .family<List<RegistrationModel>, String>((ref, id) {
      ref.watch(dualRbacSessionProvider);
      return ref.watch(eventRepositoryProvider).pendingRegistrations(id);
    }, retry: (_, _) => null);

// Another session can approve changes while the event dialog is closed.
final myRegistrationProvider = FutureProvider.autoDispose
    .family<RegistrationModel?, String>((ref, eventId) async {
      final repo = ref.watch(eventRepositoryProvider);
      ref.watch(dualRbacSessionProvider);
      return repo.getMyRegistration(eventId);
    });

class RegistrationActionNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<String?> registerAttendees({
    required String eventId,
    required RegisterAttendeesRequestDto request,
  }) async {
    state = const AsyncValue.loading();
    try {
      await ref
          .read(eventRepositoryProvider)
          .registerAttendees(eventId, request);
      state = const AsyncValue.data(null);
      _refreshRegistrationData(eventId);
      return null;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      _refreshRegistrationData(eventId);
      return _cleanError(e);
    }
  }

  Future<String?> updateRegistration({
    required String eventId,
    required String registrationId,
    required UpdateRegistrationRequestDto request,
  }) async {
    state = const AsyncValue.loading();
    try {
      await ref
          .read(eventRepositoryProvider)
          .updateRegistration(registrationId, request);
      state = const AsyncValue.data(null);
      _refreshRegistrationData(eventId);
      return null;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      _refreshRegistrationData(eventId);
      return _cleanError(e);
    }
  }

  Future<String?> cancelRegistration({
    required String eventId,
    required String registrationId,
  }) async {
    state = const AsyncValue.loading();
    try {
      await ref
          .read(eventRepositoryProvider)
          .cancelRegistration(registrationId);
      state = const AsyncValue.data(null);
      _refreshRegistrationData(eventId);
      return null;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      _refreshRegistrationData(eventId);
      return _cleanError(e);
    }
  }

  Future<String?> submitChange(
    RegistrationModel registration,
    RegistrationChange change,
  ) async {
    if (state.isLoading) return appTr('Vui lòng đợi thao tác trước hoàn tất.');
    state = const AsyncValue.loading();
    try {
      await ref
          .read(eventRepositoryProvider)
          .submitRegistrationChange(
            registration.eventId,
            registration.registrationId,
            change,
          );
      state = const AsyncValue.data(null);
      return null;
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      return _cleanError(error);
    } finally {
      _refreshRegistrationData(registration.eventId);
    }
  }

  void _refreshRegistrationData(String eventId) {
    ref.invalidate(pendingRegistrationsProvider(eventId));
    ref.invalidate(myRegistrationProvider(eventId));
    ref.invalidate(eventDetailsProvider(eventId));
    ref.invalidate(eventLogisticsSummaryProvider);
    ref.read(eventListProvider.notifier).loadEvents();
  }

  static String _cleanError(Object error) {
    if (error is Failure && error is! ServerFailure) return error.message;
    return appTr('Không thể thực hiện thay đổi đăng ký. Vui lòng thử lại.');
  }
}

final registrationActionProvider =
    NotifierProvider<RegistrationActionNotifier, AsyncValue<void>>(
      RegistrationActionNotifier.new,
    );

/// Key lọc Dashboard Hậu Cần Sự Kiện (US-42).
typedef LogisticsSummaryQuery = ({String eventId, String? branchId});

/// Provider tải bảng tổng hợp hậu cần tức thời cho BTC theo sự kiện và chi/nhánh (US-42).
final eventLogisticsSummaryProvider = FutureProvider.autoDispose
    .family<EventLogisticsSummaryModel, LogisticsSummaryQuery>((ref, query) {
      final repo = ref.watch(eventRepositoryProvider);
      return repo.getEventRegistrationSummary(
        query.eventId,
        branchId: query.branchId,
      );
    });

final eventDetailsProvider = FutureProvider.autoDispose
    .family<EventModel, String>((ref, eventId) async {
      final detail = await ref
          .watch(eventRepositoryProvider)
          .getEventDetail(eventId);
      if (ref.mounted) {
        ref
            .read(dualRbacSessionProvider.notifier)
            .syncEventRolesFromEvent(detail);
      }
      return detail;
    }, retry: (_, _) => null);

/// [US-37] Bộ lọc danh mục công việc trên Bảng điều khiển Ngân sách
enum TaskBudgetFilterCategory { all, warning, safe }

class TaskBudgetFilterNotifier extends Notifier<TaskBudgetFilterCategory> {
  @override
  TaskBudgetFilterCategory build() => TaskBudgetFilterCategory.all;

  void setFilter(TaskBudgetFilterCategory category) => state = category;
}

final taskBudgetFilterProvider =
    NotifierProvider<TaskBudgetFilterNotifier, TaskBudgetFilterCategory>(
      TaskBudgetFilterNotifier.new,
    );

/// [US-37] Provider truy vấn tổng hợp ngân sách và cờ cảnh báo vượt trần dự toán sự kiện
final eventBudgetSummaryProvider = FutureProvider.autoDispose
    .family<EventBudgetSummaryModel, String>((ref, eventId) {
      final repo = ref.watch(eventRepositoryProvider);
      return repo.getEventBudgetSummary(eventId);
    });
