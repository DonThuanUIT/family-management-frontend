import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/event_transparency_report_models.dart';
import '../../data/repositories/event_transparency_repository_impl.dart';

/// Provider tải dữ liệu Báo Cáo Thu Chi Minh Bạch Sau Sự Kiện (Read-Only - US-14).
final eventTransparencyReportProvider = FutureProvider.autoDispose
    .family<EventTransparencyReportModel, String>((ref, eventId) {
      return ref
          .watch(eventTransparencyRepositoryProvider)
          .getTransparencyReport(eventId);
    }, retry: (_, _) => null);
