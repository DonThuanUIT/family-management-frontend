import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/branch_contributions_report_repository.dart';
import '../datasources/branch_contributions_remote_datasource.dart';
import '../models/branch_contributions_report_models.dart';

class BranchContributionsReportRepositoryImpl
    implements BranchContributionsReportRepository {
  final BranchContributionsRemoteDataSource _remoteDataSource;

  const BranchContributionsReportRepositoryImpl(this._remoteDataSource);

  @override
  Future<BranchContributionsReportModel> getBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
  }) {
    return _remoteDataSource.getBranchContributions(filters: filters);
  }

  @override
  Future<Uint8List> exportBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
    String format = 'xlsx',
  }) {
    return _remoteDataSource.exportBranchContributions(
      filters: filters,
      format: format,
    );
  }
}

final branchContributionsRemoteDataSourceProvider =
    Provider<BranchContributionsRemoteDataSource>((ref) {
      return BranchContributionsRemoteDataSource(ref.watch(dioClientProvider));
    });

final branchContributionsReportRepositoryProvider =
    Provider<BranchContributionsReportRepository>((ref) {
      return BranchContributionsReportRepositoryImpl(
        ref.watch(branchContributionsRemoteDataSourceProvider),
      );
    });
