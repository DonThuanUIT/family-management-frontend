import 'package:familyfund_app/features/contribution/data/models/contribution_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/presentation/providers/event_providers.dart';
import 'package:familyfund_app/features/event/presentation/widgets/event_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  EventModel event(int year, {String? lunar}) => EventModel(
    eventId: 'E$year',
    eventName: 'Hội xuân',
    status: 'RegistrationOpen',
    eventDatetime: DateTime(year, 2, 8),
    eventDateLunar: lunar,
    createdAt: DateTime(year),
    updatedAt: DateTime(year),
    location: 'Hà Nội',
  );

  test('Year heading tracks all events represented in the totals', () {
    expect(const EventListState().yearRange, isEmpty);
    expect(EventListState(events: [event(2028)]).yearRange, '2028');
    expect(
      EventListState(events: [event(2028), event(2026)]).yearRange,
      '2026–2028',
    );
  });

  testWidgets('Only supplied lunar dates appear in the event card', (
    tester,
  ) async {
    for (final lunar in [null, '  ', '05/01 Âm Lịch']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EventCard(
              event: event(2027, lunar: lunar),
              onTap: () {},
              onAssignPersonnel: () {},
              onChangeStatus: () {},
            ),
          ),
        ),
      );
      expect(find.text('10/03'), findsNothing);
      expect(
        find.text('05/01'),
        lunar == null || lunar.isEmpty || lunar.trim().isEmpty
            ? findsNothing
            : findsOneWidget,
      );
    }
  });

  test('Benchmark calculation and quantity bounds', () {
    const rice = EventItemBenchmarkDto(
      benchmarkId: 'B',
      eventId: 'E',
      clanId: 'C',
      itemName: 'Gạo',
      unit: 'kg',
      unitPrice: 40000,
    );
    expect(rice.totalFor(parseItemQuantity('1')), 40000);
    expect(rice.totalFor(parseItemQuantity('1,25')), 50000);
    expect(rice.totalFor(parseItemQuantity('0.01')), 400);
    for (final raw in ['', '0', '0.0001', '-1', '1e2', 'NaN', '100000000']) {
      expect(parseItemQuantity(raw), isNull, reason: raw);
    }
  });
}
