import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/financial_vouchers_report_repository.dart';
import '../datasources/financial_vouchers_remote_datasource.dart';
import '../models/financial_vouchers_report_models.dart';

class FinancialVouchersReportRepositoryImpl
    implements FinancialVouchersReportRepository {
  final FinancialVouchersRemoteDataSource _remoteDataSource;

  const FinancialVouchersReportRepositoryImpl(this._remoteDataSource);

  @override
  Future<FinancialVouchersReportModel> getFinancialVouchers({
    required String eventId,
    String? voucherType,
    int page = 0,
    int size = 50,
  }) {
    return _remoteDataSource.getFinancialVouchers(
      query: FinancialVouchersQuery(
        eventId: eventId,
        voucherType: voucherType,
        page: page,
        size: size,
      ),
    );
  }

  @override
  Future<Uint8List> exportFinancialVouchers({
    required String eventId,
    String? voucherType,
    String format = 'xlsx',
  }) {
    return _remoteDataSource.exportFinancialVouchers(
      query: FinancialVouchersQuery(eventId: eventId, voucherType: voucherType),
      format: format,
    );
  }
}

final financialVouchersRemoteDataSourceProvider =
    Provider<FinancialVouchersRemoteDataSource>((ref) {
      return FinancialVouchersRemoteDataSource(ref.watch(dioClientProvider));
    });

final financialVouchersReportRepositoryProvider =
    Provider<FinancialVouchersReportRepository>((ref) {
      return FinancialVouchersReportRepositoryImpl(
        ref.watch(financialVouchersRemoteDataSourceProvider),
      );
    });
