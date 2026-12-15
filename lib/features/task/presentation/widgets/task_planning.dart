import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../event/data/models/event_models.dart';
import '../../../event/data/repositories/event_repository_impl.dart';
import '../../../../core/error/failures.dart';

const planningClosedMessage =
    'Chỉ có thể tạo và phân công việc trước khi sự kiện diễn ra.';

bool canPlanTasks(EventModel event, DateTime now) =>
    const {
      'Draft',
      'RegistrationOpen',
      'RegistrationClosed',
    }.contains(event.status) &&
    event.eventDatetime.isAfter(now);

/// One clock per open event, shared by the screen and any open dialog.
final taskClockProvider = Provider.autoDispose.family<DateTime, DateTime>((
  ref,
  start,
) {
  final now = DateTime.now();
  final untilStart = start.difference(now);
  const minute = Duration(minutes: 1);
  final timer = Timer(
    untilStart > Duration.zero && untilStart < minute ? untilStart : minute,
    ref.invalidateSelf,
  );
  ref.onCancel(timer.cancel);
  ref.onResume(ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return now;
});

Future<void> verifyPlanningWindow(WidgetRef ref, EventModel event) async {
  final latest = await ref
      .read(eventRepositoryProvider)
      .getEventDetail(event.eventId);
  if (!canPlanTasks(latest, DateTime.now())) {
    throw const BusinessInvariantFailure(message: planningClosedMessage);
  }
}
