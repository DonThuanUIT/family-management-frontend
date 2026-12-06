import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/contributions_list_report_models.dart';
import '../../data/repositories/contributions_report_repository_impl.dart';

@immutable
class ContributionsReportQuery {
  final ContributionsReportFiltersModel filters;
  final int page;
  final int size;

  const ContributionsReportQuery({
    this.filters = const ContributionsReportFiltersModel(),
    this.page = 0,
    this.size = 20,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ContributionsReportQuery &&
        other.filters == filters &&
        other.page == page &&
        other.size == size;
  }

  @override
  int get hashCode => Object.hash(filters, page, size);
}

/// Provider tải trang hiện tại + tổng hợp toàn tập lọc của Bảng kê công đức (US-68).
final contributionsListReportProvider = FutureProvider.autoDispose
    .family<ContributionsListReportModel, ContributionsReportQuery>((
      ref,
      query,
    ) {
      return ref
          .watch(contributionsReportRepositoryProvider)
          .getContributionsList(
            filters: query.filters,
            page: query.page,
            size: query.size,
          );
    });
