import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_planning/twogo_planning.dart';

void main() {
  const seed = NewDatesSeed(
    tripId: 'trip-1',
    destinations: [
      PlanningDestination(
        name: 'Roma',
        country: 'Itália',
        arrivalDate: '2026-07-25',
        arrivalTime: '09:00',
        departureDate: '2026-07-28',
        departureTime: '23:00',
      ),
    ],
    travelers: PlanningTravelers(adults: 2, children: 2),
    interests: [PlanningInterest.gastronomy],
    activityWindow: PlanningActivityWindow(),
    budgetLevel: 'HIGH',
    originalArrivalDate: '2026-07-25',
    originalDepartureDate: '2026-07-28',
    hasActivityWindow: true,
  );

  testWidgets('new dates starts empty and keeps destination locked', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: NewDatesPage(seed: seed, onExit: () {}, onConfirm: (_) async {}),
      ),
    );
    await tester.pump();

    expect(find.text('Defina as novas datas'), findsOneWidget);
    expect(find.text('1 de 2'), findsOneWidget);
    expect(find.text('Roma'), findsOneWidget);
    expect(find.text('Selecionar'), findsNWidgets(2));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('new dates calendar opens inside the destination card', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: NewDatesPage(seed: seed, onExit: () {}, onConfirm: (_) async {}),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Chegada'));
    await tester.pumpAndSettle();

    expect(find.byType(DestinationDateTimeSheet), findsOneWidget);
    expect(find.text('Horário previsto'), findsOneWidget);
    expect(find.text('Próximo'), findsOneWidget);
    expect(find.text('Roma'), findsOneWidget);
  });

  test('same duration keeps the original inclusive day count', () {
    expect(seed.originalDayCount, 4);
    expect(NewDatesSeed.inclusiveDayCount('2026-08-10', '2026-08-13'), 4);
  });
}
