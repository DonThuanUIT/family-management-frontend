import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/task/presentation/widgets/create_task_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _openForm(WidgetTester tester, DateTime eventTime) async {
  final event = EventModel(
    eventId: 'EV-01',
    eventName: 'Sự kiện',
    eventDatetime: eventTime.toUtc(),
    location: '',
    status: 'RegistrationOpen',
    createdAt: eventTime,
    updatedAt: eventTime,
  );

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => CreateTaskDialog.show(context, event: event),
              child: const Text('Tạo phân công'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Tạo phân công'));
  await tester.pumpAndSettle();
}

void main() {
  final dateButton = find.ancestor(
    of: find.byIcon(Icons.calendar_today),
    matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
  );

  testWidgets('Past events show why a deadline cannot be selected', (
    tester,
  ) async {
    await _openForm(tester, DateTime.now().subtract(const Duration(days: 2)));

    expect(
      find.text('Sự kiện đã diễn ra, không thể đặt hạn chót.'),
      findsOneWidget,
    );
    expect(tester.widget<OutlinedButton>(dateButton).onPressed, isNull);
    await tester.ensureVisible(dateButton);
    await tester.tap(dateButton);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('An imminent event opens the calendar on a valid deadline', (
    tester,
  ) async {
    final eventTime = DateTime.now().add(const Duration(minutes: 10));
    await _openForm(tester, eventTime);

    await tester.ensureVisible(dateButton);
    await tester.tap(dateButton);
    await tester.pumpAndSettle();

    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    final initialDate = picker.initialDate!;
    expect(initialDate, picker.lastDate);
    expect(initialDate.isBefore(picker.firstDate), isFalse);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
