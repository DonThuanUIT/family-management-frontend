import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/features/task/presentation/widgets/assignee_picker_dialog.dart';

void main() {
  testWidgets('selects a non-representative using its real member ID', (
    tester,
  ) async {
    final requests = <String>[];
    AssigneeSelection? picked;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request.path);
            final Object data = switch (request.path) {
              'members' => [
                {'memberId': 'MEM_A', 'fullName': 'Người đại diện'},
                {
                  'memberId': 'MEM_B',
                  'fullName': 'Thành viên thường',
                  'phoneNumber': '0900000000',
                },
              ],
              '/branches/tree' => {'branchId': 'BR_A', 'children': []},
              _ => throw StateError('Unexpected request: ${request.path}'),
            };
            handler.resolve(
              Response(
                requestOptions: request,
                data: {'success': true, 'data': data},
              ),
            );
          },
        ),
      );
    addTearDown(dio.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioClientProvider.overrideWithValue(dio)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async =>
                    picked = await AssigneePickerDialog.show(context),
                child: const Text('Chọn thành viên'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Chọn thành viên'));
    await tester.pumpAndSettle();

    expect(requests, contains('members'));
    expect(find.text('Thành viên thường'), findsOneWidget);
    expect(find.text('0900000000'), findsNothing);

    await tester.enterText(find.byType(TextField), 'thành viên thường');
    await tester.pumpAndSettle();
    expect(find.text('Người đại diện'), findsNothing);
    await tester.tap(find.text('Thành viên thường'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác Nhận Chọn'));
    await tester.pumpAndSettle();

    expect(picked?.memberId, 'MEM_B');
    expect(picked?.branchId, isNull);
  });
}
