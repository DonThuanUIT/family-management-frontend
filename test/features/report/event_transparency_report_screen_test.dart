import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/report/data/models/event_transparency_report_models.dart';
import 'package:familyfund_app/features/report/data/repositories/event_transparency_repository_impl.dart';
import 'package:familyfund_app/features/report/domain/repositories/event_transparency_repository.dart';
import 'package:familyfund_app/features/report/presentation/screens/event_transparency_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/widgets/invoice_preview_dialog.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTransparencyRepository implements EventTransparencyRepository {
  EventTransparencyReportModel? reportToReturn;
  Object? errorToThrow;
  final List<String> requestedExportFormats = [];

  @override
  Future<EventTransparencyReportModel> getTransparencyReport(
    String eventId,
  ) async {
    if (errorToThrow != null) throw errorToThrow!;
    return reportToReturn!;
  }

  @override
  Future<Uint8List> exportTransparencyReport(
    String eventId, {
    String format = 'pdf',
  }) async {
    requestedExportFormats.add(format);
    return Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]);
  }
}

class _MemberRbacSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_MEM',
    memberId: 'MEM_CON_CHAU',
    fullName: 'Nguyễn Văn Con Cháu',
    branchName: 'Chi 2',
    globalRoles: {SystemRole.roleMember},
  );
}

EventTransparencyReportModel _buildSurplusReport() {
  return EventTransparencyReportModel(
    eventId: 'EVT_2026_GIOTO',
    eventName: 'Đại Lễ Giỗ Tổ Đầu Xuân 2026',
    clanId: 'CLAN_01',
    eventStatus: 'Closed',
    eventDatetime: DateTime(2026, 4, 18, 8, 30),
    location: 'Từ Đường Đại Tộc',
    estimatedBudget: 40000000,
    closedAt: DateTime(2026, 4, 20, 17, 0),
    readOnly: true,
    isEventClosed: true,
    totalCashContribution: 45000000,
    cashDirectAmount: 28500000,
    bankTransferAmount: 16500000,
    cashContributionCount: 48,
    totalInKindConvertedValue: 12000000,
    inKindContributionCount: 6,
    totalRevenueValue: 57000000,
    totalActualExpense: 38500000,
    actualExpenseCount: 2,
    pendingExpenseAmount: 0,
    pendingExpenseCount: 0,
    surplusOrDeficit: 6500000,
    balanceStatus: TransparencyBalanceStatus.surplus,
    totalSurplusOrDeficit: 18500000,
    totalBalanceStatus: TransparencyBalanceStatus.surplus,
    isSurplus: true,
    isDeficit: false,
    generatedAt: DateTime(2026, 4, 21, 9, 0),
    actualExpenses: [
      ActualExpenseItemModel(
        settlementVoucherId: 'SET_001',
        advanceVoucherId: 'ADV_001',
        taskId: 'TSK_001',
        taskName: 'Hậu cần & Mâm cỗ tế tổ (24 mâm)',
        recipientMemberId: 'MEM_01',
        recipientMemberName: 'Ông Nguyễn Văn Thịnh',
        advanceAmount: 24000000,
        actualExpenseAmount: 22000000,
        differenceAmount: -2000000,
        status: 'Settled',
        expenseNotes: 'Đặt cỗ trọn gói tại Từ Đường',
        invoiceAttachmentUrl: 'https://example.com/bill-co.png',
        settledAt: DateTime(2026, 4, 19, 10, 15),
      ),
      ActualExpenseItemModel(
        settlementVoucherId: 'SET_002',
        advanceVoucherId: 'ADV_002',
        taskId: 'TSK_002',
        taskName: 'Thuê rạp, bàn ghế & âm thanh',
        recipientMemberId: 'MEM_02',
        recipientMemberName: 'Anh Lê Hữu Tuấn',
        advanceAmount: 15000000,
        actualExpenseAmount: 16500000,
        differenceAmount: 1500000,
        status: 'Valid',
        expenseNotes: 'Phục vụ đại tiệc 2 ngày',
        settledAt: DateTime(2026, 4, 19, 14, 30),
      ),
    ],
  );
}

EventTransparencyReportModel _buildDeficitReport() {
  return EventTransparencyReportModel(
    eventId: 'EVT_2026_DEFICIT',
    eventName: 'Lễ Tu Bộ Nhà Bia',
    clanId: 'CLAN_01',
    eventStatus: 'Ongoing',
    estimatedBudget: 30000000,
    readOnly: true,
    isEventClosed: false,
    totalCashContribution: 20000000,
    cashDirectAmount: 12000000,
    bankTransferAmount: 8000000,
    cashContributionCount: 15,
    totalInKindConvertedValue: 0,
    inKindContributionCount: 0,
    totalRevenueValue: 20000000,
    totalActualExpense: 25000000,
    actualExpenseCount: 0,
    pendingExpenseAmount: 3500000,
    pendingExpenseCount: 2,
    surplusOrDeficit: -5000000,
    balanceStatus: TransparencyBalanceStatus.deficit,
    totalSurplusOrDeficit: -5000000,
    totalBalanceStatus: TransparencyBalanceStatus.deficit,
    isSurplus: false,
    isDeficit: true,
    generatedAt: DateTime(2026, 5, 1, 10, 0),
    actualExpenses: const [],
  );
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required _FakeTransparencyRepository repo,
  required Size viewportSize,
  SaveTransparencyFileCallback? onSaveFile,
  PrintTransparencyPdfCallback? onPrintPdf,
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
        eventTransparencyRepositoryProvider.overrideWithValue(repo),
        dualRbacSessionProvider.overrideWith(_MemberRbacSession.new),
      ],
      child: MaterialApp(
        home: EventTransparencyReportScreen(
          eventId: repo.reportToReturn?.eventId ?? 'EVT_2026_GIOTO',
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
    'Mobile (390x844) renders SURPLUS report for ROLE_MEMBER in Read-Only mode without overflow',
    (tester) async {
      final repo = _FakeTransparencyRepository()
        ..reportToReturn = _buildSurplusReport();

      await _pumpScreen(tester, repo: repo, viewportSize: const Size(390, 844));

      expect(tester.takeException(), isNull);
      expect(find.text('Báo Cáo Thu Chi Minh Bạch'), findsOneWidget);
      expect(find.text('Đại Lễ Giỗ Tổ Đầu Xuân 2026'), findsWidgets);
      expect(find.textContaining('Đã khóa sổ minh bạch'), findsWidgets);
      expect(find.text('Chế độ chỉ đọc'), findsWidgets);

      expect(find.text('Tổng thu tiền mặt'), findsOneWidget);
      expect(find.text('Tổng thực chi'), findsOneWidget);
      expect(find.text('Thặng Dư Tiền Mặt'), findsOneWidget);
      expect(find.text('Giá Trị Hiện Vật Quy Đổi'), findsOneWidget);
      expect(find.text('1. Chi Tiết Thu Công Đức'), findsOneWidget);
      expect(find.text('2. Chi Tiết Thực Chi Đã Tất Toán (2)'), findsOneWidget);

      expect(find.text('Hậu cần & Mâm cỗ tế tổ (24 mâm)'), findsOneWidget);
      expect(find.text('Thuê rạp, bàn ghế & âm thanh'), findsOneWidget);

      // Bảo đảm hoàn toàn chỉ đọc cho con cháu
      expect(find.text('Xóa'), findsNothing);
      expect(find.text('Chỉnh sửa'), findsNothing);
      expect(find.text('Duyệt'), findsNothing);
    },
  );

  testWidgets(
    'Desktop (1440x900) renders editorial expense table and total row cleanly',
    (tester) async {
      final repo = _FakeTransparencyRepository()
        ..reportToReturn = _buildSurplusReport();

      await _pumpScreen(
        tester,
        repo: repo,
        viewportSize: const Size(1440, 900),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(Table), findsOneWidget);
      expect(find.text('TỔNG CỘNG (2 KHOẢN CHI)'), findsOneWidget);
      expect(find.text('Hạng mục & Ghi chú'), findsOneWidget);
      expect(find.text('Xem (1)'), findsOneWidget);
    },
  );

  testWidgets(
    'DEFICIT report shows deficit banner, pending expenses notice, and empty expense state',
    (tester) async {
      final repo = _FakeTransparencyRepository()
        ..reportToReturn = _buildDeficitReport();

      await _pumpScreen(tester, repo: repo, viewportSize: const Size(390, 844));

      expect(find.text('Báo cáo tạm tính • Chỉ đọc'), findsOneWidget);
      expect(find.text('Thâm Hụt Tiền Mặt'), findsOneWidget);
      expect(find.textContaining('đang chờ đối soát'), findsOneWidget);
      expect(find.text('Chưa có khoản chi nào đã tất toán'), findsOneWidget);
    },
  );

  testWidgets(
    'Search filters actual expenses and opens invoice preview dialog',
    (tester) async {
      final repo = _FakeTransparencyRepository()
        ..reportToReturn = _buildSurplusReport();

      await _pumpScreen(
        tester,
        repo: repo,
        viewportSize: const Size(1280, 900),
      );

      final searchField = find.byType(TextField);
      await tester.ensureVisible(searchField);
      await tester.enterText(searchField, 'Mâm cỗ');
      await tester.pumpAndSettle();

      expect(find.text('Hậu cần & Mâm cỗ tế tổ (24 mâm)'), findsOneWidget);
      expect(find.text('Thuê rạp, bàn ghế & âm thanh'), findsNothing);
      expect(find.text('TỔNG CỘNG (THEO LỌC)'), findsOneWidget);

      await tester.enterText(searchField, 'khong_ton_tai');
      await tester.pumpAndSettle();
      expect(find.text('Không tìm thấy khoản chi phù hợp'), findsOneWidget);

      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pumpAndSettle();
      expect(find.text('Thuê rạp, bàn ghế & âm thanh'), findsOneWidget);

      // Mở hộp thoại hóa đơn chứng từ
      await tester.tap(find.text('Xem (1)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(InvoicePreviewDialog), findsOneWidget);
      expect(find.text('Chứng Từ & Hóa Đơn Chi Tiêu'), findsOneWidget);
    },
  );

  testWidgets(
    'Export (PDF/Excel/CSV) and Print buttons invoke backend export endpoint',
    (tester) async {
      final repo = _FakeTransparencyRepository()
        ..reportToReturn = _buildSurplusReport();
      final savedExtensions = <String>[];
      final savedMimeTypes = <MimeType>[];
      String? printedJobName;

      await _pumpScreen(
        tester,
        repo: repo,
        viewportSize: const Size(1280, 900),
        onSaveFile: (bytes, fileName, ext, mimeType) async {
          savedExtensions.add(ext);
          savedMimeTypes.add(mimeType);
          expect(bytes, isNotEmpty);
        },
        onPrintPdf: (pdfBytes, jobName) async {
          printedJobName = jobName;
          expect(pdfBytes, isNotEmpty);
        },
      );

      await tester.ensureVisible(find.text('Tải Bản Báo Cáo PDF'));
      await tester.tap(find.text('Tải Bản Báo Cáo PDF'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xuất Excel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xuất CSV'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('In Bản Báo Cáo'));
      await tester.pumpAndSettle();

      expect(repo.requestedExportFormats, ['pdf', 'xlsx', 'csv', 'pdf']);
      expect(savedExtensions, ['pdf', 'xlsx', 'csv']);
      expect(savedMimeTypes, [
        MimeType.pdf,
        MimeType.microsoftExcel,
        MimeType.csv,
      ]);
      expect(printedJobName, contains('Đại Lễ Giỗ Tổ Đầu Xuân 2026'));
    },
  );

  testWidgets('Server 404 error renders retry card gracefully', (tester) async {
    final request = RequestOptions(path: 'events/EVT_404/transparency-report');
    final repo = _FakeTransparencyRepository()
      ..errorToThrow = DioException.badResponse(
        statusCode: 404,
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 404,
          data: {'success': false, 'message': 'Không tìm thấy sự kiện.'},
        ),
      );

    await _pumpScreen(tester, repo: repo, viewportSize: const Size(400, 800));

    expect(find.text('Không thể tải báo cáo minh bạch'), findsOneWidget);
    expect(find.text('Không tìm thấy sự kiện.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });
}
