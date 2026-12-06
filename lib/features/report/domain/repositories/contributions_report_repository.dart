import 'dart:typed_data';

import '../../data/models/contributions_list_report_models.dart';

/// Hợp đồng truy vấn và xuất tệp Báo cáo Danh sách Đóng góp (US-68).
abstract class ContributionsReportRepository {
  Future<ContributionsListReportModel> getContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    int page = 0,
    int size = 20,
  });

  Future<Uint8List> exportContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    String format = 'xlsx',
  });
}
