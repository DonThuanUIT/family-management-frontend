import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/financial_vouchers_report_models.dart';
import '../../data/repositories/financial_vouchers_report_repository_impl.dart';

/// Provider tải Báo cáo Chứng từ Tài chính Sự kiện theo bộ lọc & trang (US-70).
final financialVouchersReportProvider = FutureProvider.autoDispose
    .family<FinancialVouchersReportModel, FinancialVouchersQuery>((
      ref,
      query,
    ) async {
      final repo = ref.watch(financialVouchersReportRepositoryProvider);
      return repo.getFinancialVouchers(
        eventId: query.eventId,
        voucherType: query.voucherType,
        page: query.page,
        size: query.size,
      );
    });
