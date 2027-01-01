import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_trips/trips.dart';

void main() {
  test('tripToPlanningPreview unlocks every day', () {
    final preview = tripToPlanningPreview(
      TripEntity(
        id: 't1',
        userId: 'u1',
        title: 'Roma',
        destination: 'Roma',
        coverImage: 'https://example.com/roma.jpg',
        premiumUnlockedAt: DateTime.utc(2026, 1, 1),
        startDate: DateTime.utc(2026, 7, 25),
        days: [
          TripDayEntity(
            id: 'd1',
            tripId: 't1',
            dayNumber: 1,
            date: DateTime.utc(2026, 7, 25),
            items: const [
              ItineraryItemEntity(
                id: 'i1',
                tripDayId: 'd1',
                title: 'Coliseu',
                order: 1,
                cost: 0,
              ),
            ],
          ),
          const TripDayEntity(id: 'd2', tripId: 't1', dayNumber: 2, items: []),
        ],
      ),
    );

    expect(preview.lockedDays, isEmpty);
    expect(preview.visibleDays.length, 2);
    expect(preview.visibleDays.first.activities.single.title, 'Coliseu');
    expect(preview.visibleDays.first.activities.single.imageUrl, isNull);
    expect(
      preview.summary.resolvedCoverImageUrl,
      'https://example.com/roma.jpg',
    );
  });

  test('unpaid claimed trip locks every day after the first', () {
    final preview = tripToPlanningPreview(
      TripEntity(
        id: 't-unpaid',
        userId: 'u1',
        title: 'Roma',
        destination: 'Roma',
        startDate: DateTime.utc(2027, 5, 10),
        days: const [
          TripDayEntity(
            id: 'd1',
            tripId: 't-unpaid',
            dayNumber: 1,
            items: [
              ItineraryItemEntity(
                id: 'i1',
                tripDayId: 'd1',
                title: 'Coliseu',
                order: 1,
                cost: 0,
              ),
            ],
          ),
          TripDayEntity(id: 'd2', tripId: 't-unpaid', dayNumber: 2),
        ],
      ),
    );

    expect(preview.visibleDays, hasLength(1));
    expect(preview.lockedDays, hasLength(1));
    expect(preview.lockedDays.single.dayNumber, 2);
    expect(preview.unlockOffer.available, isTrue);
  });

  test('tripToPlanningPreview names each day from the destination dates', () {
    final preview = tripToPlanningPreview(
      TripEntity(
        id: 't-multi',
        userId: 'u1',
        title: 'Roma e Paris',
        destination: 'Roma',
        premiumUnlockedAt: DateTime.utc(2026, 1, 1),
        preferences: const {
          'destinations': [
            {
              'name': 'Roma',
              'arrivalDate': '2026-12-30',
              'departureDate': '2027-01-02',
            },
            {
              'name': 'Paris',
              'arrivalDate': '2027-01-02',
              'departureDate': '2027-01-05',
            },
          ],
        },
        days: [
          TripDayEntity(
            id: 'd1',
            tripId: 't-multi',
            dayNumber: 1,
            date: DateTime.utc(2026, 12, 30),
          ),
          TripDayEntity(
            id: 'd4',
            tripId: 't-multi',
            dayNumber: 4,
            date: DateTime.utc(2027, 1, 2),
          ),
        ],
      ),
    );

    expect(preview.visibleDays.first.destination, 'Roma');
    expect(preview.visibleDays.last.destination, 'Paris');
  });

  test('saved cards keep Core imageUrl when the item already has a photo', () {
    final preview = tripToPlanningPreview(
      TripEntity(
        id: 't-photo',
        userId: 'u1',
        title: 'Roma',
        destination: 'Roma',
        days: [
          TripDayEntity(
            id: 'd1',
            tripId: 't-photo',
            dayNumber: 1,
            items: const [
              ItineraryItemEntity(
                id: 'a1',
                tripDayId: 'd1',
                title: 'Coliseu',
                category: ItineraryCategory.touristAttraction,
                order: 1,
                imageUrl:
                    'https://core.example/uploads/place-photos/colosseo.jpg',
              ),
              ItineraryItemEntity(
                id: 'm1',
                tripDayId: 'd1',
                title: 'Tonnarello',
                category: ItineraryCategory.restaurant,
                order: 2,
                providerPlaceId: 'tonnarello-1',
                imageUrl: 'https://core.example/uploads/place-photos/food.jpg',
              ),
              ItineraryItemEntity(
                id: 'm2',
                tripDayId: 'd1',
                title: 'Almoço',
                category: ItineraryCategory.restaurant,
                order: 3,
                imageUrl: 'https://core.example/uploads/place-photos/slot.jpg',
              ),
            ],
          ),
        ],
      ),
    );

    final activities = preview.visibleDays.single.activities;
    expect(
      activities.first.imageUrl,
      'https://core.example/uploads/place-photos/colosseo.jpg',
    );
    expect(
      activities[1].imageUrl,
      'https://core.example/uploads/place-photos/food.jpg',
    );
    expect(activities.last.imageUrl, isNull);
  });

  test('saved dinner card uses the photo stored on the meal', () {
    final preview = tripToPlanningPreview(
      TripEntity(
        id: 't-meal-photo',
        userId: 'u1',
        title: 'Roma',
        destination: 'Roma',
        days: [
          TripDayEntity(
            id: 'd1',
            tripId: 't-meal-photo',
            dayNumber: 1,
            items: const [
              ItineraryItemEntity(
                id: 'dinner',
                tripDayId: 'd1',
                title: 'Ristorante Il Margutta RistorArte',
                category: ItineraryCategory.restaurant,
                order: 1,
                providerPlaceId: 'fsq-margutta',
                externalLink:
                    'https://core.example/uploads/place-photos/margutta.jpg',
              ),
            ],
          ),
        ],
      ),
    );

    expect(
      preview.visibleDays.single.activities.single.imageUrl,
      'https://core.example/uploads/place-photos/margutta.jpg',
    );
  });

  testWidgets('paid preview shows hero chips and never paywalls empty day 2', (
    tester,
  ) async {
    final trip = TripEntity(
      id: 'trip-1',
      userId: 'user-1',
      title: 'Roma',
      destination: 'Roma',
      premiumUnlockedAt: DateTime.utc(2026, 1, 1),
      arrivalDateTime: DateTime.utc(2026, 7, 25, 10),
      days: [
        TripDayEntity(
          id: 'day-1',
          tripId: 'trip-1',
          dayNumber: 1,
          date: DateTime.utc(2026, 7, 25),
          items: const [
            ItineraryItemEntity(
              id: 'a1',
              tripDayId: 'day-1',
              title: 'Piazza Venezia',
              order: 1,
              timeLabel: '08:30 - 10:00',
              cost: 0,
            ),
          ],
        ),
        const TripDayEntity(
          id: 'day-2',
          tripId: 'trip-1',
          dayNumber: 2,
          items: [],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PaidTripPreviewView(
          trip: trip,
          initialDayNumber: 1,
          now: () => DateTime.utc(2026, 7, 1, 12),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Editar roteiro'), findsOneWidget);
    expect(find.text('Roma'), findsWidgets);
    expect(find.text('Salvar'), findsOneWidget);
    expect(find.text('Piazza Venezia'), findsOneWidget);
    expect(find.text(TripItineraryView.paywallMessage), findsNothing);

    expect(find.text('Dia 2'), findsOneWidget);
    await tester.tap(find.text('Dia 2'));
    await tester.pump();
    // Empty day stays interactive — no lock card; lodging row remains.
    expect(find.text(TripItineraryView.paywallMessage), findsNothing);
    expect(find.text('Piazza Venezia'), findsNothing);
    expect(find.text('Adicionar hospedagem'), findsOneWidget);
  });

  testWidgets('unpaid preview locks empty day 2 and offers checkout', (
    tester,
  ) async {
    var unlocked = false;
    final trip = TripEntity(
      id: 'trip-unpaid',
      userId: 'user-1',
      title: 'Roma',
      destination: 'Roma',
      days: const [
        TripDayEntity(
          id: 'day-1',
          tripId: 'trip-unpaid',
          dayNumber: 1,
          items: [
            ItineraryItemEntity(
              id: 'a1',
              tripDayId: 'day-1',
              title: 'Piazza Venezia',
              order: 1,
              cost: 0,
            ),
          ],
        ),
        TripDayEntity(
          id: 'day-2',
          tripId: 'trip-unpaid',
          dayNumber: 2,
          title: 'Dia 2',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PaidTripPreviewView(
          trip: trip,
          initialDayNumber: 2,
          onUnlock: () => unlocked = true,
        ),
      ),
    );
    await tester.pump();

    expect(find.text(TripItineraryView.paywallMessage), findsOneWidget);
    expect(find.text('Adicionar hospedagem'), findsNothing);
    await tester.tap(find.text('Aproveitar'));
    expect(unlocked, isTrue);
  });

  testWidgets('transfer day splits into afternoon and night chips', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final trip = TripEntity(
      id: 'trip-1',
      userId: 'user-1',
      title: 'Roma',
      destination: 'Roma',
      premiumUnlockedAt: DateTime.utc(2026, 1, 1),
      preferences: {
        'destinations': [
          {
            'name': 'Roma',
            'arrivalDate': '2026-07-25',
            'departureDate': '2026-07-28',
          },
          {
            'name': 'Florença',
            'arrivalDate': '2026-07-28',
            'departureDate': '2026-07-30',
          },
        ],
      },
      days: [
        TripDayEntity(
          id: 'day-1',
          tripId: 'trip-1',
          dayNumber: 1,
          date: DateTime.utc(2026, 7, 28),
          items: const [
            ItineraryItemEntity(
              id: 'a1',
              tripDayId: 'day-1',
              title: 'Panteão',
              order: 1,
              period: 'TARDE',
              cost: 0,
            ),
            ItineraryItemEntity(
              id: 'a2',
              tripDayId: 'day-1',
              title: 'Jantar no Trastevere',
              order: 2,
              period: 'Jantar',
              cost: 0,
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PaidTripPreviewView(
          trip: trip,
          initialDayNumber: 1,
          now: () => DateTime.utc(2026, 7, 1, 12),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Ter 28/07'), findsOneWidget);
    expect(find.text('Ter 28/07 (Tarde)'), findsNothing);
    expect(find.text('Ter 28/07 (Noite)'), findsNothing);
    expect(find.text('Panteão'), findsOneWidget);
    expect(find.text('Jantar no Trastevere'), findsOneWidget);

    await tester.tap(find.byKey(const Key('transfer-arrow')));
    await tester.pump();
    expect(find.text('Ter 28/07 (Tarde)'), findsOneWidget);
    expect(find.text('Ter 28/07 (Noite)'), findsOneWidget);

    await tester.tap(find.text('Ter 28/07 (Noite)'));
    await tester.pump();
    expect(find.text('Jantar no Trastevere'), findsOneWidget);
    expect(find.text('Panteão'), findsNothing);
  });

  testWidgets('map button leaves the end-of-day address visible', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    const address =
        'Via Nazionale, 22 · Quartiere Monti Esquilino Viminale Castro Pretorio e dintorni del centro storico · 00184';
    final trip = TripEntity(
      id: 'trip-fab',
      userId: 'user-1',
      title: 'Roma',
      destination: 'Roma',
      premiumUnlockedAt: DateTime.utc(2026, 1, 1),
      startDate: DateTime.utc(2027, 1, 5),
      accommodation: const TripAccommodation(
        id: 'stay-1',
        name: 'Via Nazionale',
        address: address,
        latitude: 41.9008,
        longitude: 12.4936,
      ),
      days: [
        TripDayEntity(
          id: 'day-1',
          tripId: 'trip-fab',
          dayNumber: 1,
          date: DateTime.utc(2027, 1, 5),
          items: const [
            ItineraryItemEntity(
              id: 'dinner',
              tripDayId: 'day-1',
              title: 'Ristorante Il Margutta RistorArte',
              category: ItineraryCategory.restaurant,
              order: 1,
              cost: 0,
              providerPlaceId: 'fsq-margutta',
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PaidTripPreviewView(
          trip: trip,
          initialDayNumber: 1,
          now: () => DateTime.utc(2026, 12, 29, 20, 36),
        ),
      ),
    );
    await tester.pump();

    await tester.scrollUntilVisible(
      find.byKey(const Key('lodging-end-of-day')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();

    final addressFinder = find.descendant(
      of: find.byKey(const Key('lodging-end-of-day')),
      matching: find.textContaining('Via Nazionale, 22'),
    );
    expect(addressFinder, findsOneWidget);
    final addressBox = tester.getRect(addressFinder);
    final mapBox = tester.getRect(find.text('Mapa'));
    expect(addressBox.bottom, lessThanOrEqualTo(mapBox.top));
  });
}
