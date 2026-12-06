import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../../presentation/utils/financial_vouchers_pdf_fallback.dart';
import '../models/financial_vouchers_report_models.dart';

/// Remote data source gọi API Báo cáo Chứng từ Tài chính Sự kiện (US-70).
class FinancialVouchersRemoteDataSource {
  final Dio _dio;

  const FinancialVouchersRemoteDataSource(this._dio);

  Future<FinancialVouchersReportModel> getFinancialVouchers({
    required FinancialVouchersQuery query,
  }) async {
    try {
      final response = await _dio.get(
        'reports/financial-vouchers',
        queryParameters: query.toQueryParameters(),
      );
      return FinancialVouchersReportModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _buildOfflineDemoReport(query: query);
    }
  }

  Future<Uint8List> exportFinancialVouchers({
    required FinancialVouchersQuery query,
    String format = 'xlsx',
  }) async {
    final normalized = format.trim().toLowerCase();
    try {
      final response = await _dio.get<List<int>>(
        'reports/financial-vouchers/export',
        queryParameters: query.toQueryParameters(
          format: normalized,
          includePaging: false,
        ),
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': '*/*'},
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const FormatException(
          'Không nhận được dữ liệu tệp xuất báo cáo.',
        );
      }
      return Uint8List.fromList(data);
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      final demoReport = _buildOfflineDemoReport(
        query: query.copyWith(page: 0, size: 200),
      );
      if (normalized == 'csv') {
        return FinancialVouchersPdfFallback.buildCsv(demoReport);
      }
      if (normalized == 'pdf') {
        return FinancialVouchersPdfFallback.buildPdf(demoReport);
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
    throw const FormatException(
      'Dữ liệu báo cáo chứng từ tài chính không hợp lệ.',
    );
  }

  FinancialVouchersReportModel _buildOfflineDemoReport({
    required FinancialVouchersQuery query,
  }) {
    final allVouchers = <FinancialVoucherRowModel>[
      FinancialVoucherRowModel(
        voucherType: 'Settlement',
        voucherId: 'SET_DEMO_01',
        voucherCode: 'PC-2026-014',
        issuedAt: DateTime(2026, 4, 18, 16, 20),
        relatedPersonId: 'MEM_04',
        relatedPersonName: 'Ông Lê Văn Thành',
        amount: 12500000,
        status: 'Valid',
        settled: true,
        referenceLabel: 'Đặt mâm cỗ Từ đường (25 mâm)',
        notes: 'Đã khớp hóa đơn nhà hàng và chữ ký Thủ quỹ',
        invoiceUrl: 'https://example.com/invoices/pc-2026-014.pdf',
      ),
      FinancialVoucherRowModel(
        voucherType: 'Contribution',
        voucherId: 'CTB_DEMO_01',
        voucherCode: 'PT-2026-102',
        issuedAt: DateTime(2026, 4, 18, 9, 15),
        relatedPersonId: 'MEM_01',
        relatedPersonName: 'Ông Nguyễn Trọng Hoàng',
        amount: 20000000,
        status: 'Received',
        settled: true,
        referenceLabel: 'Đại Lễ Giỗ Tổ Xuân Bính Ngọ 2026',
        paymentMethod: 'BankTransfer',
        notes: 'Công đức tu bổ mái Từ đường',
      ),
      FinancialVoucherRowModel(
        voucherType: 'Settlement',
        voucherId: 'SET_DEMO_02',
        voucherCode: 'PC-2026-011',
        issuedAt: DateTime(2026, 4, 17, 17, 45),
        relatedPersonId: 'MEM_06',
        relatedPersonName: 'Bà Phạm Thị Lan',
        amount: 3200000,
        status: 'ChoDoiSoat',
        settled: false,
        referenceLabel: 'Hương hoa & lễ vật bàn thờ Tổ',
        notes: 'Đang chờ Thủ quỹ đối soát hóa đơn bổ sung',
        invoiceUrl: 'CHUNG_TU_CHI/EVT_DEMO/SET_DEMO_02/hoa_don_le_vat.pdf',
      ),
      FinancialVoucherRowModel(
        voucherType: 'Contribution',
        voucherId: 'CTB_DEMO_02',
        voucherCode: 'HV-2026-021',
        issuedAt: DateTime(2026, 4, 17, 11, 30),
        relatedPersonId: 'MEM_02',
        relatedPersonName: 'Bà Trần Thị Ngọc',
        amount: 8500000,
        status: 'AddedToCommonAssets',
        settled: true,
        referenceLabel: 'Đại Lễ Giỗ Tổ Xuân Bính Ngọ 2026',
        notes: 'Bộ Lư Đồng Ngũ Sự (1 bộ)',
      ),
      FinancialVoucherRowModel(
        voucherType: 'Advance',
        voucherId: 'ADV_DEMO_01',
        voucherCode: 'TU-2026-005',
        issuedAt: DateTime(2026, 4, 14, 8, 45),
        relatedPersonId: 'MEM_04',
        relatedPersonName: 'Ông Lê Văn Thành',
        amount: 14000000,
        status: 'Valid',
        settled: true,
        referenceLabel: 'Đặt mâm cỗ Từ đường (25 mâm)',
        notes: 'Đã quyết toán theo phiếu PC-2026-014',
        settlementDeadline: DateTime(2026, 4, 21),
      ),
      FinancialVoucherRowModel(
        voucherType: 'Advance',
        voucherId: 'ADV_DEMO_02',
        voucherCode: 'TU-2026-004',
        issuedAt: DateTime(2026, 4, 10, 14, 0),
        relatedPersonId: 'MEM_08',
        relatedPersonName: 'Anh Đặng Minh Quân',
        amount: 4500000,
        status: 'PendingSettlement',
        settled: false,
        referenceLabel: 'Âm thanh, phông bạt sân đình',
        notes: 'Cam kết hoàn ứng sau bế mạc 3 ngày',
        settlementDeadline: DateTime(2026, 4, 22),
      ),
      FinancialVoucherRowModel(
        voucherType: 'Advance',
        voucherId: 'ADV_DEMO_03',
        voucherCode: 'TU-2026-002',
        issuedAt: DateTime(2026, 4, 3, 10, 15),
        relatedPersonId: 'MEM_09',
        relatedPersonName: 'Anh Vũ Đức Hải',
        amount: 2000000,
        status: 'Overdue',
        settled: false,
        referenceLabel: 'In ấn thiệp mời & gia phả lưu niệm',
        notes: 'Quá hạn hoàn ứng cần nhắc nhở quyết toán',
        settlementDeadline: DateTime(2026, 4, 12),
      ),
      FinancialVoucherRowModel(
        voucherType: 'Contribution',
        voucherId: 'CTB_DEMO_03',
        voucherCode: 'HV-2026-018',
        issuedAt: DateTime(2026, 4, 12, 15, 10),
        relatedPersonId: 'MEM_10',
        relatedPersonName: 'Ông Bùi Quang Huy',
        amount: 3000000,
        status: 'Returned',
        settled: true,
        referenceLabel: 'Đại Lễ Giỗ Tổ Xuân Bính Ngọ 2026',
        notes: 'Trái cây ngũ quả (đã hoàn trả lại gia đình, không tính thu)',
      ),
    ];

    final typeFilter = query.typeFilter;
    final filtered = typeFilter == FinancialVoucherTypeFilter.all
        ? allVouchers
        : allVouchers.where((v) => v.typeEnum == typeFilter).toList();

    final start = query.page * query.size;
    final paged = start >= filtered.length
        ? const <FinancialVoucherRowModel>[]
        : filtered.sublist(
            start,
            (start + query.size) > filtered.length
                ? filtered.length
                : start + query.size,
          );
    final totalPages = filtered.isEmpty
        ? 0
        : (filtered.length / query.size).ceil();

    return FinancialVouchersReportModel(
      generatedAt: DateTime.now(),
      event: FinancialVoucherEventRefModel(
        eventId: query.eventId,
        eventName: 'Đại Lễ Giỗ Tổ Xuân Bính Ngọ 2026',
        clanId: 'CLAN_DEMO',
        status: 'Ongoing',
        eventDatetime: DateTime(2026, 4, 18),
        location: 'Từ Đường Đại Tộc',
      ),
      voucherTypeFilter: typeFilter.queryValue,
      summary: const FinancialVouchersSummaryModel(
        totalIncome: 28500000,
        cashIncome: 20000000,
        inKindIncome: 8500000,
        totalExpense: 12500000,
        pendingExpense: 3200000,
        balance: 16000000,
        balanceStatus: 'SURPLUS',
        balanced: false,
        voucherCount: 8,
        advanceCount: 3,
        contributionCount: 3,
        settlementCount: 2,
        byType: [
          FinancialVoucherTypeTotalModel(
            voucherType: 'Advance',
            count: 3,
            totalAmount: 20500000,
            settledCount: 1,
          ),
          FinancialVoucherTypeTotalModel(
            voucherType: 'Contribution',
            count: 3,
            totalAmount: 31500000,
            settledCount: 3,
          ),
          FinancialVoucherTypeTotalModel(
            voucherType: 'Settlement',
            count: 2,
            totalAmount: 15700000,
            settledCount: 1,
          ),
        ],
      ),
      vouchers: paged,
      page: FinancialVouchersPageMetaModel(
        page: query.page,
        size: query.size,
        totalElements: filtered.length,
        totalPages: totalPages,
      ),
    );
  }
}
