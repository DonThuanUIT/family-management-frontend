import 'dart:typed_data';

import '../../data/models/annual_fund_flow_report_models.dart';

/// Hợp đồng truy vấn và xuất tệp Báo cáo Sức khỏe Tài chính Dòng họ (US-71).
abstract class AnnualFundFlowReportRepository {
  Future<AnnualFundFlowReportModel> getAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
  });

  Future<Uint8List> exportAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
    String format = 'xlsx',
  });
}
