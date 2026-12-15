import 'package:dio/dio.dart';
import 'package:familyfund_app/features/backup/data/datasources/backup_admin_remote_datasource.dart';
import 'package:familyfund_app/features/report/data/datasources/annual_fund_flow_remote_datasource.dart';
import 'package:familyfund_app/features/report/data/datasources/branch_contributions_remote_datasource.dart';
import 'package:familyfund_app/features/report/data/datasources/contributions_report_remote_datasource.dart';
import 'package:familyfund_app/features/report/data/datasources/event_transparency_remote_datasource.dart';
import 'package:familyfund_app/features/report/data/datasources/financial_vouchers_remote_datasource.dart';
import 'package:familyfund_app/features/report/data/models/financial_vouchers_report_models.dart';
import 'package:flutter_test/flutter_test.dart';

Dio _offlineDio() {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) => handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      ),
    ),
  );
  return dio;
}

void main() {
  late Dio dio;

  setUp(() {
    dio = _offlineDio();
  });

  group('Issue #282: BackupAdminRemoteDataSource never returns mock data', () {
    test('all 7 methods propagate DioException on network failure', () async {
      final remote = BackupAdminRemoteDataSource(dio);

      await expectLater(remote.getOverview(), throwsA(isA<DioException>()));
      await expectLater(remote.listBackups(), throwsA(isA<DioException>()));
      await expectLater(
        remote.createManualBackup(),
        throwsA(isA<DioException>()),
      );
      await expectLater(
        remote.downloadBackup('BKP_1'),
        throwsA(isA<DioException>()),
      );
      await expectLater(
        remote.restoreBackup('BKP_1'),
        throwsA(isA<DioException>()),
      );
      await expectLater(
        remote.restoreLatestBackup(),
        throwsA(isA<DioException>()),
      );
      await expectLater(
        remote.listRecentRecoveries(),
        throwsA(isA<DioException>()),
      );
    });
  });

  group('Issue #282: 5 financial report datasources never mock offline', () {
    test('EventTransparencyRemoteDataSource propagates DioException', () async {
      final remote = EventTransparencyRemoteDataSource(dio);

      await expectLater(
        remote.getTransparencyReport('EVT_1'),
        throwsA(isA<DioException>()),
      );
      for (final format in const ['pdf', 'csv', 'xlsx']) {
        await expectLater(
          remote.exportTransparencyReport('EVT_1', format: format),
          throwsA(isA<DioException>()),
        );
      }
    });

    test(
      'ContributionsReportRemoteDataSource propagates DioException',
      () async {
        final remote = ContributionsReportRemoteDataSource(dio);

        await expectLater(
          remote.getContributionsList(),
          throwsA(isA<DioException>()),
        );
        for (final format in const ['pdf', 'csv', 'xlsx']) {
          await expectLater(
            remote.exportContributionsList(format: format),
            throwsA(isA<DioException>()),
          );
        }
      },
    );

    test(
      'BranchContributionsRemoteDataSource propagates DioException',
      () async {
        final remote = BranchContributionsRemoteDataSource(dio);

        await expectLater(
          remote.getBranchContributions(),
          throwsA(isA<DioException>()),
        );
        for (final format in const ['pdf', 'csv', 'xlsx']) {
          await expectLater(
            remote.exportBranchContributions(format: format),
            throwsA(isA<DioException>()),
          );
        }
      },
    );

    test('FinancialVouchersRemoteDataSource propagates DioException', () async {
      final remote = FinancialVouchersRemoteDataSource(dio);
      const query = FinancialVouchersQuery(eventId: 'EVT_1');

      await expectLater(
        remote.getFinancialVouchers(query: query),
        throwsA(isA<DioException>()),
      );
      for (final format in const ['pdf', 'csv', 'xlsx']) {
        await expectLater(
          remote.exportFinancialVouchers(query: query, format: format),
          throwsA(isA<DioException>()),
        );
      }
    });

    test('AnnualFundFlowRemoteDataSource propagates DioException', () async {
      final remote = AnnualFundFlowRemoteDataSource(dio);

      await expectLater(
        remote.getAnnualFundFlow(),
        throwsA(isA<DioException>()),
      );
      for (final format in const ['pdf', 'csv', 'xlsx']) {
        await expectLater(
          remote.exportAnnualFundFlow(format: format),
          throwsA(isA<DioException>()),
        );
      }
    });
  });
}
