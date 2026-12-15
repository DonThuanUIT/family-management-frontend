import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/core/widgets/vnd_currency_text_form_field.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/task/presentation/widgets/task_planning.dart';
import 'package:familyfund_app/features/task/data/models/task_models.dart';
import 'package:familyfund_app/features/task/presentation/providers/task_providers.dart';

void main() {
  test(
    'Currency edits preserve selection, remove suffix and allow clearing',
    () {
      const formatter = VietnameseThousandDotFormatter();
      TextEditingValue edit(String text, int offset) =>
          formatter.formatEditUpdate(
            TextEditingValue.empty,
            TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: offset),
            ),
          );
      expect(edit('12345', 2).selection.baseOffset, 2);
      expect(edit('12.345 ₫', 8).text, '12.345');
      expect(edit('', 0).text, '');
      expect(VndCurrencyTextFormField.amount('1.200.000'), 1200000);
      final value = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '123456',
          selection: TextSelection(baseOffset: 1, extentOffset: 5),
        ),
      );
      expect(
        value.selection,
        const TextSelection(baseOffset: 1, extentOffset: 6),
      );
    },
  );
  testWidgets('Currency symbol stays separate from budget', (t) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VndCurrencyTextFormField(controller: controller)),
      ),
    );
    await t.enterText(find.byType(TextField), '1000000 ₫');
    expect(controller.text, '1.000.000');
    await t.enterText(find.byType(TextField), '1.000.00');
    expect(controller.text, '100.000');
    await t.enterText(find.byType(TextField), '');
    expect(controller.text, isEmpty);
    expect(find.text('₫'), findsOneWidget);
  });
  test('Planning stops at the exact start or an invalid lifecycle', () {
    final now = DateTime.utc(2026);
    EventModel event(String status) => EventModel(
      eventId: 'E',
      eventName: 'Test',
      eventDatetime: now,
      location: 'Test',
      status: status,
      createdAt: now,
      updatedAt: now,
    );
    final before = now.subtract(const Duration(microseconds: 1));
    expect(canPlanTasks(event('RegistrationClosed'), before), isTrue);
    expect(canPlanTasks(event('RegistrationOpen'), now), isFalse);
    for (final status in [
      'Closed',
      'Ongoing',
      'Ended',
      'Cancelled',
      'unknown',
    ]) {
      expect(canPlanTasks(event(status), before), isFalse);
    }
  });
  test('Overdue badge, count and filters agree, excluding completed work', () {
    final now = DateTime.now();
    TaskModel task(TaskStatusEnum status, Duration gap) => TaskModel(
      taskId: 'T',
      eventId: 'E',
      taskName: 'Test',
      advanceBudget: 0,
      deadline: now.add(gap),
      status: status,
      createdBy: 'A',
    );
    final late = task(
      TaskStatusEnum.inProgress,
      const Duration(hours: -2, minutes: -15),
    );
    final done = task(TaskStatusEnum.completed, const Duration(hours: -1));
    final state = TaskListState(
      tasks: [late, done],
      selectedStatus: TaskStatusEnum.overdue,
    );
    expect(state.filteredTasks, [late]);
    expect(state.overdueCount, 1);
    expect(state.inProgressCount, 0);
    expect(late.deadlineLabel(now), "Quá hạn 2h15'");
    expect(done.deadlineLabel(now), '');
    expect(
      task(
        TaskStatusEnum.inProgress,
        const Duration(hours: 24, minutes: 1),
      ).isWithin24Hours,
      isFalse,
    );
  });
}
