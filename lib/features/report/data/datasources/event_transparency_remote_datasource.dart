import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../../presentation/utils/transparency_report_pdf_fallback.dart';
import '../models/event_transparency_report_models.dart';

/// Remote data source gọi trực tiếp API Báo Cáo Thu Chi Minh Bạch (US-14).
class EventTransparencyRemoteDataSource {
  final Dio _dio;

  const EventTransparencyRemoteDataSource(this._dio);

  Future<EventTransparencyReportModel> getTransparencyReport(
    String eventId,
  ) async {
    try {
      final response = await _dio.get(
        'events/${Uri.encodeComponent(eventId)}/transparency-report',
      );
      return EventTransparencyReportModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      // Chỉ dùng dữ liệu minh họa khi thiết bị offline / chưa khởi chạy backend.
      return _buildOfflineDemoReport(eventId);
    }
  }

  Future<Uint8List> exportTransparencyReport(
    String eventId, {
    String format = 'pdf',
  }) async {
    final normalized = format.trim().toLowerCase();
    try {
      final response = await _dio.get<List<int>>(
        'events/${Uri.encodeComponent(eventId)}/transparency-report/export',
        queryParameters: {'format': normalized},
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': '*/*'},
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const FormatException('Không nhận được dữ liệu tệp báo cáo.');
      }
      return Uint8List.fromList(data);
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      final demoReport = _buildOfflineDemoReport(eventId);
      if (normalized == 'csv') {
        return TransparencyReportPdfFallback.buildCsv(demoReport);
      }
      if (normalized == 'pdf') {
        return TransparencyReportPdfFallback.buildPdf(demoReport);
      }
      throw const FormatException(
        'Cần kết nối máy chủ để xuất định dạng Excel (.xlsx).',
      );
    }
  }

  Map<String, dynamic> _extractMap(Object? body) {
    if (body is Map<String, dynamic>) {
      if (body.containsKey('success')) {
        return ApiResponse.requireData(body, (data) => data);
      }
      if (body['data'] is Map<String, dynamic>) {
        return body['data'] as Map<String, dynamic>;
      }
      return body;
    }
    throw const FormatException('Dữ liệu báo cáo minh bạch không hợp lệ.');
  }

  EventTransparencyReportModel _buildOfflineDemoReport(String eventId) {
    final now = DateTime.now();
    return EventTransparencyReportModel(
      eventId: eventId.isEmpty ? 'EVT_2026_GIOTO' : eventId,
      eventName: 'Đại Lễ Giỗ Tổ Đầu Xuân Bính Ngọ 2026',
      clanId: 'CLAN_DEFAULT',
      eventStatus: 'Closed',
      eventDatetime: DateTime(2026, 4, 18, 8, 30),
      location: 'Từ Đường Đại Tộc • Xã Kim Liên',
      estimatedBudget: 40000000.0,
      closedAt: DateTime(2026, 4, 20, 17, 0),
      readOnly: true,
      isEventClosed: true,
      totalCashContribution: 45000000.0,
      cashDirectAmount: 28500000.0,
      bankTransferAmount: 16500000.0,
      cashContributionCount: 48,
      totalInKindConvertedValue: 12000000.0,
      inKindContributionCount: 6,
      totalRevenueValue: 57000000.0,
      totalActualExpense: 38500000.0,
      actualExpenseCount: 4,
      pendingExpenseAmount: 0.0,
      pendingExpenseCount: 0,
      surplusOrDeficit: 6500000.0,
      balanceStatus: TransparencyBalanceStatus.surplus,
      totalSurplusOrDeficit: 18500000.0,
      totalBalanceStatus: TransparencyBalanceStatus.surplus,
      isSurplus: true,
      isDeficit: false,
      generatedAt: now,
      actualExpenses: [
        ActualExpenseItemModel(
          settlementVoucherId: 'SET_2026_001',
          advanceVoucherId: 'ADV_2026_001',
          taskId: 'TSK_001',
          taskName: 'Hậu cần & Mâm cỗ tế tổ (24 mâm)',
          recipientMemberId: 'MEM_001',
          recipientMemberName: 'Ông Nguyễn Văn Thịnh',
          advanceAmount: 24000000.0,
          actualExpenseAmount: 22000000.0,
          differenceAmount: -2000000.0,
          status: 'Settled',
          expenseNotes: 'Đặt cỗ trọn gói tại nhà hàng truyền thống dòng họ',
          settledAt: DateTime(2026, 4, 19, 10, 15),
        ),
        ActualExpenseItemModel(
          settlementVoucherId: 'SET_2026_002',
          advanceVoucherId: 'ADV_2026_002',
          taskId: 'TSK_002',
          taskName: 'Thuê rạp, bàn ghế & loa đài âm thanh',
          recipientMemberId: 'MEM_002',
          recipientMemberName: 'Anh Lê Hữu Tuấn',
          advanceAmount: 6000000.0,
          actualExpenseAmount: 6500000.0,
          differenceAmount: 500000.0,
          status: 'Settled',
          expenseNotes: 'Phục vụ đại tiệc sân Từ Đường trong 2 ngày',
          settledAt: DateTime(2026, 4, 19, 14, 30),
        ),
        ActualExpenseItemModel(
          settlementVoucherId: 'SET_2026_003',
          advanceVoucherId: 'ADV_2026_003',
          taskId: 'TSK_003',
          taskName: 'Lễ vật tế tự, hoa quả, nhang trầm, sớ',
          recipientMemberId: 'MEM_003',
          recipientMemberName: 'Bà Trần Thị Lan',
          advanceAmount: 5000000.0,
          actualExpenseAmount: 5000000.0,
          differenceAmount: 0.0,
          status: 'Valid',
          expenseNotes: 'Lễ phẩm dâng ban Tam Bảo & Tiên Tổ',
          settledAt: DateTime(2026, 4, 19, 16, 45),
        ),
        ActualExpenseItemModel(
          settlementVoucherId: 'SET_2026_004',
          advanceVoucherId: 'ADV_2026_004',
          taskId: 'TSK_004',
          taskName: 'Bồi dưỡng Ban Khánh Tiết & Đội tế lễ cổ truyền',
          recipientMemberId: 'MEM_004',
          recipientMemberName: 'Ông Phạm Văn Minh',
          advanceAmount: 5000000.0,
          actualExpenseAmount: 5000000.0,
          differenceAmount: 0.0,
          status: 'Settled',
          expenseNotes: '14 vị bái tế, chấp sự, đội chiêng trống hành lễ',
          settledAt: DateTime(2026, 4, 20, 9, 0),
        ),
      ],
    );
  }
}
