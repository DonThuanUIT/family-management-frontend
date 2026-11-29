import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/presentation/widgets/assign_personnel_dialog.dart';

void main() {
  testWidgets('loads clan members and saves all event roles in one request', (
    tester,
  ) async {
    final requests = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request);
            final data = switch ((request.method, request.path)) {
              ('GET', 'members') => [
                {'memberId': 'HEAD_01', 'fullName': 'Thành viên quản lý'},
                {'memberId': 'TREASURER_01', 'fullName': 'Thành viên thủ quỹ'},
              ],
              ('GET', 'events/EVT_01') => {
                'eventId': 'EVT_01',
                'personnel': [
                  {'memberId': 'ORGANIZER_01', 'eventRole': 'OrganizerMember'},
                ],
              },
              ('POST', 'events/EVT_01/personnel') => [
                {'memberId': 'HEAD_01', 'eventRole': 'HeadOfOrganizer'},
                {'memberId': 'TREASURER_01', 'eventRole': 'EventTreasurer'},
                {'memberId': 'ORGANIZER_01', 'eventRole': 'OrganizerMember'},
              ],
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

    final event = EventModel.fromJson({'eventId': 'EVT_01'});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioClientProvider.overrideWithValue(dio)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => AssignPersonnelDialog(event: event),
                ),
                child: const Text('Mở chỉ định'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở chỉ định'));
    await tester.pumpAndSettle();

    final dropdowns = find.byType(DropdownButtonFormField<String>);
    await tester.tap(dropdowns.at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thành viên quản lý').last);
    await tester.pumpAndSettle();
    await tester.tap(dropdowns.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thành viên thủ quỹ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu Chỉ Định'));
    await tester.pumpAndSettle();

    final write = requests.where((request) => request.method == 'POST').single;
    expect(write.data, {
      'personnel': [
        {'memberId': 'ORGANIZER_01', 'role': 'OrganizerMember'},
        {'memberId': 'HEAD_01', 'role': 'HeadOfOrganizer'},
        {'memberId': 'TREASURER_01', 'role': 'EventTreasurer'},
      ],
    });
    expect(find.text('Đã lưu chỉ định nhân sự sự kiện.'), findsOneWidget);
  });
}
