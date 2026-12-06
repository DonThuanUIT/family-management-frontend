import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/annual_fund_flow_report_repository.dart';
import '../datasources/annual_fund_flow_remote_datasource.dart';
import '../models/annual_fund_flow_report_models.dart';

class AnnualFundFlowReportRepositoryImpl
    implements AnnualFundFlowReportRepository {
  final AnnualFundFlowRemoteDataSource _remoteDataSource;

  const AnnualFundFlowReportRepositoryImpl(this._remoteDataSource);

  @override
  Future<AnnualFundFlowReportModel> getAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
  }) {
    return _remoteDataSource.getAnnualFundFlow(filters: filters);
  }

  @override
  Future<Uint8List> exportAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
    String format = 'xlsx',
  }) {
    return _remoteDataSource.exportAnnualFundFlow(
      filters: filters,
      format: format,
    );
  }
}

final annualFundFlowRemoteDataSourceProvider =
    Provider<AnnualFundFlowRemoteDataSource>((ref) {
      return AnnualFundFlowRemoteDataSource(ref.watch(dioClientProvider));
    });

final annualFundFlowReportRepositoryProvider =
    Provider<AnnualFundFlowReportRepository>((ref) {
      return AnnualFundFlowReportRepositoryImpl(
        ref.watch(annualFundFlowRemoteDataSourceProvider),
      );
    });
