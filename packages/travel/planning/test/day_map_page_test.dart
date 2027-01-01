import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_planning/twogo_planning.dart';

PlanningPreview _preview({required bool withMeal}) {
  return PlanningPreview(
    id: 'trip',
    status: GuestJourneyStatus.paid,
    summary: const PlanningPreviewSummary(
      destinations: [
        {'name': 'Roma'},
      ],
      totalDays: 1,
    ),
    policy: const PlanningPreviewPolicy(
      visibleDayCount: 1,
      autoPaywallDelaySeconds: 0,
    ),
    visibleDays: [
      PlanningVisibleDay(
        dayNumber: 1,
        date: '2026-07-25',
        destination: 'Roma',
        title: 'Dia 1',
        activities: [
          const PlanningVisibleActivity(
            title: 'Piazza Venezia',
            category: 'TOURIST_ATTRACTION',
            cost: 0,
            order: 1,
            latitude: 41.8958,
            longitude: 12.4823,
            sourceType: 'BASE_TRIP',
          ),
          if (withMeal)
            const PlanningVisibleActivity(
              title: 'Tornatello',
              category: 'RESTAURANT',
              period: 'Almoço',
              cost: 0,
              order: 2,
              latitude: 41.889,
              longitude: 12.47,
              sourceType: 'BASE_TRIP',
            ),
        ],
      ),
    ],
    lockedDays: const [],
    unlockOffer: const PlanningUnlockOffer(
      code: 'PAID',
      name: 'Roteiro',
      price: 0,
      amount: 0,
      currency: 'BRL',
      days: 0,
      tier: '',
      available: false,
    ),
  );
}

void main() {
  testWidgets('day map lists stops and includes a meal when present', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: DayMapPage(
          destinationName: 'Roma',
          preview: _preview(withMeal: true),
          initialDayNumber: 1,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Roma'), findsOneWidget);
    expect(find.text('Piazza Venezia'), findsOneWidget);
    expect(find.textContaining('Tornatello'), findsOneWidget);
    expect(find.text('Sáb 25/07'), findsOneWidget);
  });

  testWidgets('day without activities still lists lodging points', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: DayMapPage(
          destinationName: 'Roma',
          preview: PlanningPreview(
            id: 'trip',
            status: GuestJourneyStatus.paid,
            summary: const PlanningPreviewSummary(
              destinations: [
                {'name': 'Roma'},
              ],
              totalDays: 1,
            ),
            policy: const PlanningPreviewPolicy(
              visibleDayCount: 1,
              autoPaywallDelaySeconds: 0,
            ),
            visibleDays: const [
              PlanningVisibleDay(
                dayNumber: 1,
                date: '2026-07-25',
                destination: 'Roma',
                title: 'Dia 1',
                activities: [],
              ),
            ],
            lockedDays: const [],
            unlockOffer: const PlanningUnlockOffer(
              code: 'PAID',
              name: 'Roteiro',
              price: 0,
              amount: 0,
              currency: 'BRL',
              days: 0,
              tier: '',
              available: false,
            ),
          ),
          initialDayNumber: 1,
          lodgingStops: const [
            DayMapStop(
              title: 'Via Nationals',
              latitude: 41.9,
              longitude: 12.5,
              address: 'Via Nationals, 22',
            ),
            DayMapStop(
              title: 'Fim do dia',
              latitude: 41.9,
              longitude: 12.5,
              address: 'Via Nationals, 22',
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Via Nationals'), findsOneWidget);
    expect(find.text('Fim do dia'), findsOneWidget);
    expect(find.text('Nenhuma parada neste dia.'), findsNothing);
    expect(find.text('Sem coordenadas para este dia.'), findsNothing);
  });

  test('day map fit keeps every Rome stop, including the first three', () {
    const stops = [
      DayMapStop(title: '1', latitude: 41.9022, longitude: 12.4539),
      DayMapStop(title: '2', latitude: 41.8955, longitude: 12.4722),
      DayMapStop(title: '3', latitude: 41.9008, longitude: 12.4833),
      DayMapStop(title: '4', latitude: 41.8902, longitude: 12.4922),
      DayMapStop(title: '5', latitude: 41.8986, longitude: 12.4769),
      DayMapStop(title: '6', latitude: 41.8925, longitude: 12.4853),
      DayMapStop(title: '7', latitude: 41.9009, longitude: 12.4833),
      DayMapStop(title: '8', latitude: 41.9065, longitude: 12.4536),
      DayMapStop(title: '9', latitude: 41.8956, longitude: 12.4823),
    ];
    final view = DayMapProjection.fit(stops: stops, width: 402, height: 300);
    for (final stop in stops) {
      final point = view.project(stop.latitude!, stop.longitude!);
      expect(point.dx, greaterThan(40));
      expect(point.dx, lessThan(402 - 40));
      expect(point.dy, greaterThan(40));
      expect(point.dy, lessThan(300 - 40));
    }
  });

  test('day map fit keeps lodging, dinner and end of day inside the frame', () {
    const stops = [
      DayMapStop(title: 'Via Nazionale', latitude: 41.9008, longitude: 12.4936),
      DayMapStop(title: 'Il Margutta', latitude: 41.9093, longitude: 12.4788),
      DayMapStop(title: 'Fim do dia', latitude: 41.9008, longitude: 12.4936),
    ];
    final view = DayMapProjection.fit(stops: stops, width: 393, height: 300);
    for (final stop in stops) {
      final point = view.project(stop.latitude!, stop.longitude!);
      expect(point.dx, greaterThanOrEqualTo(40));
      expect(point.dx, lessThanOrEqualTo(393 - 40));
      expect(point.dy, greaterThanOrEqualTo(40));
      expect(point.dy, lessThanOrEqualTo(300 - 40));
    }
  });

  testWidgets('dragging the day map moves the pins', (tester) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: DayMapPage(
          destinationName: 'Roma',
          preview: _preview(withMeal: true),
          initialDayNumber: 1,
        ),
      ),
    );
    await tester.pump();

    final pin = find.byKey(const Key('day-map-pin-1'));
    expect(pin, findsOneWidget);
    final before = tester.getTopLeft(pin);
    await tester.drag(
      find.byKey(const Key('day-map-canvas')),
      const Offset(-80, 40),
    );
    await tester.pump();
    final after = tester.getTopLeft(pin);
    expect(after.dx, isNot(closeTo(before.dx, 1)));
    expect(after.dy, isNot(closeTo(before.dy, 1)));
  });

  testWidgets('day 2 lodging with coordinates is not an empty map', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: DayMapPage(
          destinationName: 'Roma',
          preview: PlanningPreview(
            id: 'trip',
            status: GuestJourneyStatus.paid,
            summary: const PlanningPreviewSummary(
              destinations: [
                {'name': 'Roma'},
              ],
              totalDays: 2,
            ),
            policy: const PlanningPreviewPolicy(
              visibleDayCount: 2,
              autoPaywallDelaySeconds: 0,
            ),
            visibleDays: const [
              PlanningVisibleDay(
                dayNumber: 2,
                date: '2026-07-26',
                destination: 'Roma',
                title: 'Dia 2',
                activities: [],
              ),
            ],
            lockedDays: const [],
            unlockOffer: const PlanningUnlockOffer(
              code: 'PAID',
              name: 'Roteiro',
              price: 0,
              amount: 0,
              currency: 'BRL',
              days: 0,
              tier: '',
              available: false,
            ),
          ),
          initialDayNumber: 2,
          lodgingStops: const [
            DayMapStop(
              title: 'Via Nazionale',
              latitude: 41.9008,
              longitude: 12.4936,
              address: 'Via Nazionale, 22',
            ),
            DayMapStop(
              title: 'Fim do dia',
              latitude: 41.9008,
              longitude: 12.4936,
              address: 'Via Nazionale, 22',
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sem coordenadas para este dia.'), findsNothing);
    expect(find.byKey(const Key('day-map-pin-1')), findsOneWidget);
    expect(find.byKey(const Key('day-map-pin-2')), findsOneWidget);
  });

  test(
    'projection keeps the center coordinate in the middle of the canvas',
    () {
      const view = DayMapProjection(
        centerLat: 41.9,
        centerLng: 12.5,
        zoom: 14,
        width: 400,
        height: 300,
      );
      final point = view.project(41.9, 12.5);
      expect(point.dx, closeTo(200, 0.01));
      expect(point.dy, closeTo(150, 0.01));
    },
  );
}
