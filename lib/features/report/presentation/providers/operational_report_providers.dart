import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/operational_report_models.dart';
import '../../data/repositories/operational_report_repository_impl.dart';
import '../../../../core/security/rbac_models.dart';

final genealogyReportProvider = FutureProvider.autoDispose
    .family<GenealogyReportModel, ReportQuery>((ref, q) {
      ref.watch(dualRbacSessionProvider);
      return ref.watch(operationalReportRepositoryProvider).genealogy(q);
    }, retry: (_, _) => null);
final taskProgressReportProvider = FutureProvider.autoDispose
    .family<TaskProgressReportModel, ReportQuery>((ref, q) {
      ref.watch(dualRbacSessionProvider);
      return ref.watch(operationalReportRepositoryProvider).tasks(q);
    }, retry: (_, _) => null);
