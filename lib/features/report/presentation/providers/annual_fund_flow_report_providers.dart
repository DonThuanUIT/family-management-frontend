import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/annual_fund_flow_report_models.dart';
import '../../data/repositories/annual_fund_flow_report_repository_impl.dart';

/// Provider tải Báo cáo Sức khỏe Tài chính Dòng họ theo khoảng năm (US-71).
final annualFundFlowReportProvider = FutureProvider.autoDispose
    .family<AnnualFundFlowReportModel, AnnualFundFlowFiltersModel>((
      ref,
      filters,
    ) async {
      final repo = ref.watch(annualFundFlowReportRepositoryProvider);
      return repo.getAnnualFundFlow(filters: filters);
    });
