import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/contributions_report_repository.dart';
import '../datasources/contributions_report_remote_datasource.dart';
import '../models/contributions_list_report_models.dart';

class ContributionsReportRepositoryImpl
    implements ContributionsReportRepository {
  final ContributionsReportRemoteDataSource _remoteDataSource;

  const ContributionsReportRepositoryImpl(this._remoteDataSource);

  @override
  Future<ContributionsListReportModel> getContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    int page = 0,
    int size = 20,
  }) {
    return _remoteDataSource.getContributionsList(
      filters: filters,
      page: page,
      size: size,
    );
  }

  @override
  Future<Uint8List> exportContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    String format = 'xlsx',
  }) {
    return _remoteDataSource.exportContributionsList(
      filters: filters,
      format: format,
    );
  }
}

final contributionsReportRemoteDataSourceProvider =
    Provider<ContributionsReportRemoteDataSource>((ref) {
      return ContributionsReportRemoteDataSource(ref.watch(dioClientProvider));
    });

final contributionsReportRepositoryProvider =
    Provider<ContributionsReportRepository>((ref) {
      return ContributionsReportRepositoryImpl(
        ref.watch(contributionsReportRemoteDataSourceProvider),
      );
    });
