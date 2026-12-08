import 'dart:typed_data';

import '../../data/models/operational_report_models.dart';

abstract class OperationalReportRepository {
  Future<GenealogyReportModel> genealogy(ReportQuery query);
  Future<TaskProgressReportModel> tasks(ReportQuery query);
  Future<Uint8List> export(ReportQuery query, String format);
}
