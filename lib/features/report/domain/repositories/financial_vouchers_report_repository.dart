import 'dart:typed_data';

import '../../data/models/financial_vouchers_report_models.dart';

/// Hợp đồng truy vấn và xuất tệp Báo cáo Chứng từ Tài chính Sự kiện (US-70).
abstract class FinancialVouchersReportRepository {
  Future<FinancialVouchersReportModel> getFinancialVouchers({
    required String eventId,
    String? voucherType,
    int page = 0,
    int size = 50,
  });

  Future<Uint8List> exportFinancialVouchers({
    required String eventId,
    String? voucherType,
    String format = 'xlsx',
  });
}
