import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/features/genealogy/data/datasources/genealogy_remote_datasource.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/data/models/member_import_models.dart';
import 'package:familyfund_app/features/genealogy/data/repositories/genealogy_repository_impl.dart';
import 'package:familyfund_app/features/genealogy/domain/repositories/genealogy_repository.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/member_import_provider.dart';
import 'package:familyfund_app/features/genealogy/presentation/screens/member_import_screen.dart';
import 'package:familyfund_app/features/genealogy/presentation/widgets/member_life_status_section.dart';
import 'package:familyfund_app/features/genealogy/presentation/widgets/update_life_status_dialog.dart';
import 'package:familyfund_app/core/error/failures.dart';
import 'package:familyfund_app/core/utils/vietnamese_lunar_calendar.dart';

BranchMemberItem member({bool dead = true}) => BranchMemberItem(
  memberId: 'M1',
  fullName: 'Thành viên tổng hợp',
  generation: 3,
  roleInBranch: 'Đời 3',
  status: dead ? 'Deceased' : 'Living',
  dateOfBirth: DateTime(1960),
  deathDate: dead ? DateTime(2024, 3, 24) : null,
  deathDateLunar: dead ? '15/02 Giáp Thìn' : null,
);
const preview = ImportMembersPreviewResponseDto(
  fileName: 'synthetic.csv',
  totalRows: 1,
  validCount: 1,
  errorCount: 0,
  rows: [
    ImportMemberPreviewRowDto(
      rowNumber: 2,
      valid: true,
      errors: [],
      memberId: 'NEW',
      fullName: 'Người nhập tổng hợp',
      gender: 'Other',
      generation: 3,
      branchId: 'B',
      status: 'Living',
    ),
  ],
);

class Repo implements GenealogyRepository {
  Completer<void>? life;
  Completer<ImportMembersConfirmResponseDto>? confirming;
  bool failLife = false, failPreview = false, failConfirm = false;
  int writes = 0, previews = 0, confirms = 0, branchReads = 0;
  @override
  Future<void> updateLifeStatus({
    required String memberId,
    required UpdateLifeStatusRequestDto request,
  }) async {
    writes++;
    if (failLife) throw Exception('Không lưu được tình trạng');
    await life?.future;
  }

  @override
  Future<List<BranchMemberItem>> getBranchMembers(String id) async {
    branchReads++;
    return [member()];
  }

  @override
  Future<List<BranchMemberItem>> getClanMembers() async => [member()];
  @override
  Future<ImportMembersPreviewResponseDto> previewMemberImport({
    required Uint8List bytes,
    required String fileName,
  }) async {
    previews++;
    if (failPreview) {
      throw const BusinessInvariantFailure(message: 'Không đọc được tệp');
    }
    return preview;
  }

  @override
  Future<ImportMembersConfirmResponseDto> confirmMemberImport(
    ConfirmMemberImportRequestDto request,
  ) async {
    confirms++;
    if (failConfirm) {
      throw const BusinessInvariantFailure(message: 'Không nhập được');
    }
    return confirming?.future ??
        Future.value(
          const ImportMembersConfirmResponseDto(
            insertedCount: 1,
            skippedCount: 0,
            skippedRows: [],
          ),
        );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> upload(ProviderContainer c) => c
    .read(memberImportProvider.notifier)
    .uploadAndPreview(
      bytes: Uint8List.fromList([1]),
      fileName: 'synthetic.csv',
      sizeBytes: 1,
    );
void main() {
  test('lunar preview matches persisted leap-month reference', () {
    final date = VietnameseLunarCalendar.convertSolarToLunar(
      DateTime(2023, 3, 22),
    );
    expect(date.day, 1);
    expect(date.month, 2);
    expect(date.toShortAnniversaryString(), '01/02 Nhuận Quý Mão');
  });
  test(
    'import blocks duplicate confirmation and refreshes branch after success',
    () async {
      final repo = Repo()..confirming = Completer();
      final c = ProviderContainer(
        overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      final listener = c.listen(branchMembersProvider('B'), (_, _) {});
      addTearDown(listener.close);
      await c.read(branchMembersProvider('B').future);
      await upload(c);
      final pending = c.read(memberImportProvider.notifier).confirmValidRows();
      expect(
        await c.read(memberImportProvider.notifier).confirmValidRows(),
        false,
      );
      await upload(c);
      expect(repo.previews, 1);
      expect(repo.confirms, 1);
      repo.confirming!.complete(
        const ImportMembersConfirmResponseDto(
          insertedCount: 1,
          skippedCount: 0,
          skippedRows: [],
        ),
      );
      expect(await pending, true);
      await c.read(branchMembersProvider('B').future);
      expect(repo.branchReads, greaterThan(1));
      expect(
        await c.read(memberImportProvider.notifier).confirmValidRows(),
        false,
      );
      expect(repo.confirms, 1);
    },
  );
  test('invalid replacement file clears previous preview', () async {
    final c = ProviderContainer(
      overrides: [genealogyRepositoryProvider.overrideWithValue(Repo())],
    );
    addTearDown(c.dispose);
    await upload(c);
    expect(c.read(memberImportProvider).preview, isNotNull);
    await c
        .read(memberImportProvider.notifier)
        .uploadAndPreview(
          bytes: Uint8List(0),
          fileName: 'empty.csv',
          sizeBytes: 0,
        );
    expect(c.read(memberImportProvider).preview, isNull);
    expect(
      await c.read(memberImportProvider.notifier).confirmValidRows(),
      false,
    );
  });
  test(
    'preview and confirmation errors retain truthful state and allow retry',
    () async {
      final repo = Repo()..failPreview = true;
      final c = ProviderContainer(
        overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await upload(c);
      expect(c.read(memberImportProvider).preview, isNull);
      expect(c.read(memberImportProvider).errorMessage, contains('Không đọc'));
      repo.failPreview = false;
      await upload(c);
      repo.failConfirm = true;
      expect(
        await c.read(memberImportProvider.notifier).confirmValidRows(),
        false,
      );
      expect(c.read(memberImportProvider).confirmResult, isNull);
      repo.failConfirm = false;
      expect(
        await c.read(memberImportProvider.notifier).confirmValidRows(),
        true,
      );
    },
  );
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets('life status and lunar information display at $width', (
      t,
    ) async {
      t.view.physicalSize = Size(width, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            clanMembersProvider.overrideWith((ref) async => [member()]),
          ],
          child: const MaterialApp(
            home: Scaffold(body: MemberLifeStatusSection(memberId: 'M1')),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Đã mất'), findsOneWidget);
      expect(find.text('Ngày mất: 24/03/2024'), findsOneWidget);
      expect(find.text('Giỗ âm lịch: 15/02 Giáp Thìn'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'dialog cannot dismiss during PUT; failure retains form and retry succeeds',
    (t) async {
      final repo = Repo()..life = Completer<void>();
      await t.pumpWidget(
        ProviderScope(
          overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) =>
                        UpdateLifeStatusDialog(member: member(), branchId: 'B'),
                  ),
                  child: const Text('Mở'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Lưu Cập Nhật'));
      await t.tap(find.text('Lưu Cập Nhật'));
      await t.pump();
      await t.binding.handlePopRoute();
      await t.pump();
      expect(find.byType(UpdateLifeStatusDialog), findsOneWidget);
      expect(repo.writes, 1);
      repo.life!.completeError(Exception('Không lưu được tình trạng'));
      await t.pumpAndSettle();
      expect(find.byType(UpdateLifeStatusDialog), findsOneWidget);
      expect(find.textContaining('Không lưu được tình trạng'), findsOneWidget);
      repo.life = null;
      await t.tap(find.text('Lưu Cập Nhật'));
      await t.pumpAndSettle();
      expect(repo.writes, 2);
      expect(find.byType(UpdateLifeStatusDialog), findsNothing);
    },
  );
  testWidgets(
    'all skipped result shows line errors and no fake inserted success',
    (t) async {
      final repo = Repo()..confirming = Completer();
      final c = ProviderContainer(
        overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await upload(c);
      final pending = c.read(memberImportProvider.notifier).confirmValidRows();
      repo.confirming!.complete(
        const ImportMembersConfirmResponseDto(
          insertedCount: 0,
          skippedCount: 1,
          skippedRows: [
            ImportSkippedRowDto(
              rowNumber: 2,
              fullName: 'Tổng hợp',
              errors: ['Mã đã tồn tại'],
            ),
          ],
        ),
      );
      await pending;
      t.view.physicalSize = const Size(1280, 1200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(home: MemberImportScreen()),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.textContaining('Không có thành viên nào được nhập'),
        findsOneWidget,
      );
      expect(find.text('Dòng 2: Mã đã tồn tại'), findsOneWidget);
      expect(find.textContaining('Đã nhập'), findsNothing);
    },
  );
  test(
    'datasource rejects false-success envelopes for life and import',
    () async {
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) => handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'success': false, 'data': <String, dynamic>{}},
              ),
            ),
          ),
        );
      final source = GenealogyRemoteDataSourceImpl(dio);
      await expectLater(
        source.updateLifeStatus(
          memberId: 'M1',
          request: const UpdateLifeStatusRequestDto(status: 'Living'),
        ),
        throwsException,
      );
      await expectLater(
        source.previewMemberImport(
          bytes: Uint8List.fromList([1]),
          fileName: 'synthetic.csv',
        ),
        throwsException,
      );
      await expectLater(
        source.confirmMemberImport(
          const ConfirmMemberImportRequestDto(rows: []),
        ),
        throwsException,
      );
    },
  );
  for (final width in [390.0, 840.0]) {
    testWidgets('import preview remains usable at $width', (t) async {
      final c = ProviderContainer(
        overrides: [genealogyRepositoryProvider.overrideWithValue(Repo())],
      );
      addTearDown(c.dispose);
      await upload(c);
      t.view.physicalSize = Size(width, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(home: MemberImportScreen()),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Nhập danh sách thành viên'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
