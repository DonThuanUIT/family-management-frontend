import 'dart:typed_data';

import '../../data/models/event_transparency_report_models.dart';

/// Hợp đồng truy xuất & xuất tệp Báo cáo thu chi minh bạch sự kiện (US-14).
abstract class EventTransparencyRepository {
  /// Lấy toàn bộ số liệu tổng hợp thu - chi minh bạch ở chế độ chỉ đọc (`readOnly`).
  Future<EventTransparencyReportModel> getTransparencyReport(String eventId);

  /// Tải bản báo cáo dưới dạng tệp (`pdf`, `xlsx`, hoặc `csv`) từ backend.
  Future<Uint8List> exportTransparencyReport(
    String eventId, {
    String format = 'pdf',
  });
}
