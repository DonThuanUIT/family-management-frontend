import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../models/report_catalog.dart';
import '../../../event/data/models/event_models.dart';
import '../../../event/data/repositories/event_repository_impl.dart';

final reportEventsProvider = FutureProvider.autoDispose<List<EventModel>>((
  ref,
) {
  ref.watch(dualRbacSessionProvider);
  return ref.watch(eventRepositoryProvider).getEvents();
}, retry: (_, _) => null);

/// Event list responses do not carry personnel. Reuse event detail to resolve live contextual roles.
final reportPermissionsProvider = FutureProvider.autoDispose<List<EventModel>>((
  ref,
) async {
  final session = ref.watch(dualRbacSessionProvider);
  final repository = ref.watch(eventRepositoryProvider);
  final events = await ref.watch(reportEventsProvider.future);
  if (session.isAdmin || session.isClanHead) return events;
  return Future.wait(events.map((e) => repository.getEventDetail(e.eventId)));
}, retry: (_, _) => null);

final attendanceReportEventsProvider = _eventsForReport(attendance: true);
final taskProgressReportEventsProvider = _eventsForReport(attendance: false);

FutureProvider<List<EventModel>> _eventsForReport({required bool attendance}) =>
    FutureProvider.autoDispose<List<EventModel>>((ref) async {
      final session = ref.watch(dualRbacSessionProvider);
      if (session.accountId.isEmpty) return const [];
      if (session.isAdmin ||
          session.isClanHead ||
          (!attendance && session.isBranchHead)) {
        return ref.watch(reportEventsProvider.future);
      }
      if (session.memberId.isEmpty) return const [];
      final events = await ref.watch(reportPermissionsProvider.future);
      return events
          .where(
            (event) =>
                hasEventRole(session, event, includeTreasurer: attendance),
          )
          .toList();
    }, retry: (_, _) => null);
