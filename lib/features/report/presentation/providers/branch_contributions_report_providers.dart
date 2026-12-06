import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/branch_contributions_report_models.dart';
import '../../data/repositories/branch_contributions_report_repository_impl.dart';

/// Provider tải Báo cáo Đóng góp theo Nhánh Gia đình (US-69).
final branchContributionsReportProvider = FutureProvider.autoDispose
    .family<BranchContributionsReportModel, BranchContributionsFiltersModel>((
      ref,
      filters,
    ) {
      return ref
          .watch(branchContributionsReportRepositoryProvider)
          .getBranchContributions(filters: filters);
    });
