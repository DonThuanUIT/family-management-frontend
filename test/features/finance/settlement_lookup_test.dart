import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/features/finance/data/models/advance_voucher_models.dart';
import 'package:familyfund_app/features/finance/data/models/settlement_models.dart';
import 'package:familyfund_app/features/finance/presentation/providers/settlement_providers.dart';
import 'package:familyfund_app/features/finance/presentation/screens/settlement_audit_screen.dart';
import 'package:familyfund_app/features/finance/presentation/widgets/submit_settlement_dialog.dart';

void main() {
  final advance = AdvanceVoucherModel.fromJson({
    'advanceVoucherId': 'ADV_01',
    'taskName': 'Phiếu B',
    'advanceAmount': 1000000,
    'status': 'ChoDoiSoat',
  });

  SettlementModel settlement(String status, {double difference = 200000}) {
    return SettlementModel.fromJson({
      'settlementVoucherId': 'STL_01',
      'advanceVoucherId': 'ADV_01',
      'actualExpenseAmount': 1000000 + difference,
      'differenceAmount': difference,
      'settlementStatus': status,
      'invoiceAttachmentUrl': 'https://example.com/old.jpg',
    });
  }

  test(
    'uses the settlement status to classify approval and rejected receipts',
    () {
      final pendingBalance = AdvanceSettlementAuditItem(
        advance: advance.copyWith(status: AdvanceVoucherStatusEnum.daTatToan),
        settlement: settlement('Valid'),
      );
      expect(pendingBalance.isAwaitingBalance, isTrue);
      expect(pendingBalance.isSettled, isFalse);
      expect(pendingBalance.isPendingReview, isFalse);

      final needsExplanation = AdvanceSettlementAuditItem(
        advance: advance,
        settlement: settlement('NeedsExplanation'),
      );
      expect(needsExplanation.isNeedsExplanation, isTrue);
      expect(needsExplanation.isPendingReview, isFalse);
    },
  );

  testWidgets('resubmission requires a new receipt', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SubmitSettlementDialog(
              voucher: advance,
              initialSettlement: settlement('NeedsExplanation'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gửi lại chứng từ'));
    await tester.pumpAndSettle();

    expect(find.text('Thiếu chứng từ mới'), findsOneWidget);
  });

  test('requests stored receipt bytes from the settlement API', () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(request.path, 'settlements/STL_01/receipts/receipt.png');
            expect(request.responseType, ResponseType.bytes);
            handler.resolve(Response(requestOptions: request, data: bytes));
          },
        ),
      );
    final container = ProviderContainer(
      overrides: [dioClientProvider.overrideWithValue(dio)],
    );
    addTearDown(dio.close);
    addTearDown(container.dispose);

    final result = await container.read(
      settlementReceiptProvider((
        settlementId: 'STL_01',
        fileName: 'receipt.png',
      )).future,
    );
    expect(result, bytes);
  });

  testWidgets('shows a lookup error and retries without hiding the voucher', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var lookupCount = 0;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            if (request.path == '/advances') {
              handler.resolve(
                Response(
                  requestOptions: request,
                  data: {
                    'data': [
                      {
                        'advanceVoucherId': 'ADV_01',
                        'taskId': 'TASK_01',
                        'taskName': 'Chuẩn bị bàn ghế',
                        'advanceAmount': 100000,
                        'status': 'ChuaTatToan',
                      },
                    ],
                  },
                ),
              );
              return;
            }

            expect(request.path, 'settlements/by-advance/ADV_01');
            lookupCount++;
            handler.reject(
              DioException.badResponse(
                statusCode: lookupCount == 1 ? 403 : 404,
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: lookupCount == 1 ? 403 : 404,
                  data: {
                    'success': false,
                    'message': lookupCount == 1
                        ? 'Access denied'
                        : 'Không tìm thấy phiếu quyết toán',
                    if (lookupCount > 1) 'errorCode': 'SETTLEMENT_NOT_FOUND',
                  },
                ),
              ),
            );
          },
        ),
      );
    addTearDown(dio.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioClientProvider.overrideWithValue(dio)],
        child: const MaterialApp(
          home: SettlementAuditScreen(eventId: 'EVT_01'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Bạn không có quyền xem hồ sơ quyết toán của sự kiện này.'),
      findsOneWidget,
    );
    expect(find.text('Chưa nộp'), findsNothing);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(lookupCount, 2);
    expect(find.text('Chuẩn bị bàn ghế'), findsOneWidget);
    expect(find.text('Chưa nộp'), findsOneWidget);
  });

  test('an unrelated 404 remains a lookup error', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            handler.reject(
              DioException.badResponse(
                statusCode: 404,
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: 404,
                  data: {'success': false, 'message': 'Endpoint not found'},
                ),
              ),
            );
          },
        ),
      );
    final container = ProviderContainer(
      overrides: [dioClientProvider.overrideWithValue(dio)],
    );
    addTearDown(dio.close);
    addTearDown(container.dispose);

    await expectLater(
      container.read(settlementByAdvanceProvider('ADV_01').future),
      throwsA(isA<DioException>()),
    );
  });
}
