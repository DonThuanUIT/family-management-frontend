import 'dart:typed_data';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/domain/repositories/event_repository.dart';
import 'package:familyfund_app/features/report/data/models/financial_vouchers_report_models.dart';
import 'package:familyfund_app/features/report/data/repositories/financial_vouchers_report_repository_impl.dart';
import 'package:familyfund_app/features/report/domain/repositories/financial_vouchers_report_repository.dart';
import 'package:familyfund_app/features/report/presentation/screens/financial_vouchers_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/widgets/invoice_preview_dialog.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFinancialVouchersReportRepository
    implements FinancialVouchersReportRepository {
  final List<FinancialVouchersQuery> recordedQueries = [];
  final List<String> exportedFormats = [];

  @override
  Future<FinancialVouchersReportModel> getFinancialVouchers({
    required String eventId,
    String? voucherType,
    int page = 0,
    int size = 50,
  }) async {
    recordedQueries.add(
      FinancialVouchersQuery(
        eventId: eventId,
        voucherType: voucherType,
        page: page,
        size: size,
      ),
    );

    final allRows = <FinancialVoucherRowModel>[
      FinancialVoucherRowModel(
        voucherType: 'Settlement',
        voucherId: 'SET_01',
        voucherCode: 'PC-2026-014',
        issuedAt: DateTime(2026, 4, 18, 16, 0),
        relatedPersonName: 'Ông Lê Văn Thành',
        amount: 12500000,
        status: 'Valid',
        settled: true,
        referenceLabel: 'Đặt mâm cỗ Từ đường',
        notes: 'Khớp hóa đơn nhà hàng',
        invoiceUrl: 'CHUNG_TU_CHI/$eventId/SET_01/hoa_don_co.pdf',
      ),
      FinancialVoucherRowModel(
        voucherType: 'Contribution',
        voucherId: 'CTB_01',
        voucherCode: 'PT-2026-102',
        issuedAt: DateTime(2026, 4, 18, 9, 0),
        relatedPersonName: 'Ông Nguyễn Trọng Hoàng',
        amount: 20000000,
        status: 'Received',
        settled: true,
        referenceLabel: 'Đại Lễ Giỗ Tổ 2026',
        paymentMethod: 'BankTransfer',
      ),
      FinancialVoucherRowModel(
        voucherType: 'Advance',
        voucherId: 'ADV_01',
        voucherCode: 'TU-2026-005',
        issuedAt: DateTime(2026, 4, 14, 8, 30),
        relatedPersonName: 'Anh Vũ Đức Hải',
        amount: 2000000,
        status: 'Overdue',
        settled: false,
        referenceLabel: 'In ấn thiệp mời',
        settlementDeadline: DateTime(2026, 4, 17),
      ),
    ];

    final normalizedFilter = voucherType?.trim().toLowerCase();
    final filtered = (normalizedFilter == null || normalizedFilter.isEmpty)
        ? allRows
        : allRows
              .where((r) => r.voucherType.toLowerCase() == normalizedFilter)
              .toList();

    return FinancialVouchersReportModel(
      generatedAt: DateTime(2026, 4, 20, 10, 0),
      event: FinancialVoucherEventRefModel(
        eventId: eventId,
        eventName: 'Đại Lễ Giỗ Tổ 2026',
        status: 'Ongoing',
      ),
      voucherTypeFilter: voucherType,
      // Balance KPIs intentionally stay identical regardless of voucherType (AC-08)
      summary: const FinancialVouchersSummaryModel(
        totalIncome: 28500000,
        cashIncome: 20000000,
        inKindIncome: 8500000,
        totalExpense: 12500000,
        pendingExpense: 3200000,
        balance: 16000000,
        balanceStatus: 'SURPLUS',
        balanced: false,
        voucherCount: 8,
        advanceCount: 3,
        contributionCount: 3,
        settlementCount: 2,
        byType: [
          FinancialVoucherTypeTotalModel(
            voucherType: 'Advance',
            count: 3,
            totalAmount: 20500000,
            settledCount: 1,
          ),
          FinancialVoucherTypeTotalModel(
            voucherType: 'Contribution',
            count: 3,
            totalAmount: 31500000,
            settledCount: 3,
          ),
          FinancialVoucherTypeTotalModel(
            voucherType: 'Settlement',
            count: 2,
            totalAmount: 15700000,
            settledCount: 1,
          ),
        ],
      ),
      vouchers: filtered,
      page: FinancialVouchersPageMetaModel(
        page: page,
        size: size,
        totalElements: 60,
        totalPages: 2,
      ),
    );
  }

  @override
  Future<Uint8List> exportFinancialVouchers({
    required String eventId,
    String? voucherType,
    String format = 'xlsx',
  }) async {
    exportedFormats.add(format);
    return Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]);
  }
}

class _StubEventRepository implements EventRepository {
  @override
  Future<List<EventModel>> getEvents() async => [
    EventModel(
      eventId: 'EVT_2026_01',
      eventName: 'Đại Lễ Giỗ Tổ 2026',
      eventDatetime: DateTime(2026, 4, 18),
      createdAt: DateTime(2026, 3, 1),
      updatedAt: DateTime(2026, 3, 1),
      location: 'Từ Đường Đại Tộc',
      status: 'Ongoing',
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ClanHeadSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_CH',
    memberId: 'MEM_CH',
    fullName: 'Trưởng Tộc',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleClanHead},
  );
}

class _BranchHeadSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_BH',
    memberId: 'MEM_BH',
    fullName: 'Trưởng Chi 2',
    branchName: 'Chi 2',
    managedBranchId: 'BR_CHI_2',
    globalRoles: {SystemRole.roleBranchHead},
  );
}

class _MemberSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_MEM',
    memberId: 'MEM_PLAIN',
    fullName: 'Thành Viên',
    branchName: 'Chi 2',
    globalRoles: {SystemRole.roleMember},
  );
}

Future<void> _pumpFinancialVouchersScreen(
  WidgetTester tester, {
  required _FakeFinancialVouchersReportRepository repo,
  required DualRbacSessionNotifier Function() sessionBuilder,
  required Size viewportSize,
  SaveFinancialVouchersFileCallback? onSaveFile,
  PrintFinancialVouchersPdfCallback? onPrintPdf,
}) async {
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        financialVouchersReportRepositoryProvider.overrideWithValue(repo),
        eventRepositoryProvider.overrideWithValue(_StubEventRepository()),
        dualRbacSessionProvider.overrideWith(sessionBuilder),
      ],
      child: MaterialApp(
        home: FinancialVouchersReportScreen(
          initialEventId: 'EVT_2026_01',
          onSaveFile: onSaveFile,
          onPrintPdf: onPrintPdf,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Mobile (390x844) renders balance KPIs, by-type cards, and voucher cards without overflow',
    (tester) async {
      final repo = _FakeFinancialVouchersReportRepository();

      await _pumpFinancialVouchersScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Báo Cáo Chứng Từ Tài Chính'), findsOneWidget);
      expect(find.text('Tổng Thu Sự Kiện'), findsOneWidget);
      expect(find.text('Tổng Chi Tất Toán'), findsOneWidget);
      expect(find.text('Cân Đối Thu — Chi'), findsOneWidget);
      expect(find.text('Tổng Số Chứng Từ'), findsOneWidget);
      expect(find.text('Bảng Kê Theo Loại Chứng Từ'), findsOneWidget);
      expect(find.text('PC-2026-014'), findsOneWidget);
      expect(find.text('PT-2026-102'), findsOneWidget);
      expect(find.text('TU-2026-005'), findsOneWidget);
    },
  );

  testWidgets(
    'Desktop (1440x900) filters by type without altering balance, searches keyword, paginates, and opens InvoicePreviewDialog',
    (tester) async {
      final repo = _FakeFinancialVouchersReportRepository();

      await _pumpFinancialVouchersScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(1440, 900),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(Table), findsOneWidget);
      expect(find.textContaining('16.000.000'), findsOneWidget);

      // Lọc theo loại Phiếu chi quyết toán
      await tester.tap(find.text('Phiếu chi quyết toán').first);
      await tester.pumpAndSettle();
      expect(repo.recordedQueries.last.voucherType, 'Settlement');
      // Cân đối thu chi giữ nguyên sau khi lọc loại
      expect(find.textContaining('16.000.000'), findsOneWidget);
      expect(find.text('PC-2026-014'), findsOneWidget);
      expect(find.text('PT-2026-102'), findsNothing);

      // Quay lại Tất cả chứng từ và tìm kiếm từ khóa
      await tester.tap(find.text('Tất cả chứng từ'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'TU-2026-005');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(Table),
          matching: find.text('TU-2026-005'),
        ),
        findsOneWidget,
      );
      expect(find.text('PC-2026-014'), findsNothing);

      // Xóa tìm kiếm và chuyển sang trang 2
      await tester.tap(find.text('Xóa lọc'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sau'));
      await tester.tap(find.text('Sau'));
      await tester.pumpAndSettle();
      expect(repo.recordedQueries.last.page, 1);

      // Mở hộp thoại xem chứng từ hóa đơn
      await tester.ensureVisible(find.byIcon(Icons.attach_file_rounded));
      await tester.tap(find.byIcon(Icons.attach_file_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(InvoicePreviewDialog), findsOneWidget);
    },
  );

  testWidgets(
    'Export Excel, PDF, CSV and Print Report buttons call export endpoint',
    (tester) async {
      final repo = _FakeFinancialVouchersReportRepository();
      final savedExtensions = <String>[];
      final savedMimeTypes = <MimeType>[];
      String? printedJob;

      await _pumpFinancialVouchersScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(1280, 900),
        onSaveFile: (bytes, name, ext, mimeType) async {
          savedExtensions.add(ext);
          savedMimeTypes.add(mimeType);
        },
        onPrintPdf: (bytes, jobName) async {
          printedJob = jobName;
        },
      );

      await tester.tap(find.text('Xuất Excel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xuất PDF'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xuất CSV'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('In Bảng Kê'));
      await tester.pumpAndSettle();

      expect(repo.exportedFormats, ['xlsx', 'pdf', 'csv', 'pdf']);
      expect(savedExtensions, ['xlsx', 'pdf', 'csv']);
      expect(savedMimeTypes, [
        MimeType.microsoftExcel,
        MimeType.pdf,
        MimeType.csv,
      ]);
      expect(printedJob, contains('Đại Lễ Giỗ Tổ 2026'));
    },
  );

  testWidgets('RBAC: ROLE_BRANCH_HEAD can access Financial Vouchers Report', (
    tester,
  ) async {
    final branchHeadRepo = _FakeFinancialVouchersReportRepository();
    await _pumpFinancialVouchersScreen(
      tester,
      repo: branchHeadRepo,
      sessionBuilder: _BranchHeadSession.new,
      viewportSize: const Size(1024, 800),
    );
    expect(tester.takeException(), isNull);
    expect(branchHeadRepo.recordedQueries, isNotEmpty);
    expect(find.text('Tổng Thu Sự Kiện'), findsOneWidget);
  });

  testWidgets(
    'RBAC: ROLE_MEMBER sees restricted view with link to transparency report',
    (tester) async {
      final memberRepo = _FakeFinancialVouchersReportRepository();
      await _pumpFinancialVouchersScreen(
        tester,
        repo: memberRepo,
        sessionBuilder: _MemberSession.new,
        viewportSize: const Size(390, 844),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.text('Phạm Vi Dành Cho Trưởng Tộc, Trưởng Chi & Quản Trị'),
        findsOneWidget,
      );
      expect(find.text('Xem Báo Cáo Minh Bạch'), findsOneWidget);
      expect(find.text('Xuất Excel'), findsNothing);
      expect(memberRepo.recordedQueries, isEmpty);
    },
  );
}
