import 'dart:typed_data';

import '../../data/models/branch_contributions_report_models.dart';

/// Hợp đồng truy vấn và xuất tệp Báo cáo Đóng góp theo Nhánh (US-69).
abstract class BranchContributionsReportRepository {
  Future<BranchContributionsReportModel> getBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
  });

  Future<Uint8List> exportBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
    String format = 'xlsx',
  });
}
