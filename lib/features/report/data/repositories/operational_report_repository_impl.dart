import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../datasources/operational_report_remote_datasource.dart';
import '../models/operational_report_models.dart';
import '../../domain/repositories/operational_report_repository.dart';

class OperationalReportRepositoryImpl implements OperationalReportRepository {
  final OperationalReportRemoteDataSource remote;
  const OperationalReportRepositoryImpl(this.remote);
  @override
  Future<GenealogyReportModel> genealogy(ReportQuery q) => remote.genealogy(q);
  @override
  Future<TaskProgressReportModel> tasks(ReportQuery q) => remote.tasks(q);
  @override
  Future<Uint8List> export(ReportQuery q, String format) =>
      remote.export(q, format);
}

final operationalReportRepositoryProvider =
    Provider<OperationalReportRepository>(
      (ref) => OperationalReportRepositoryImpl(
        OperationalReportRemoteDataSource(ref.watch(dioClientProvider)),
      ),
    );
