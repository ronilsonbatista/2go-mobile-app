import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_mobile_app/src/pages/expired_itineraries_route_page.dart';
import 'package:twogo_trips/trips.dart';

void main() {
  test('expired list keeps paid trips whose end date is already past', () {
    final items = expiredItinerariesFromTrips(
      [
        TripEntity(
          id: 'past',
          userId: 'u1',
          title: 'São Paulo',
          destination: 'São Paulo',
          premiumUnlockedAt: DateTime.utc(2026, 1, 1),
          startDate: DateTime.utc(2026, 6, 1),
          endDate: DateTime.utc(2026, 6, 5),
          days: const [
            TripDayEntity(id: 'd1', tripId: 'past', dayNumber: 1),
            TripDayEntity(id: 'd2', tripId: 'past', dayNumber: 2),
            TripDayEntity(id: 'd3', tripId: 'past', dayNumber: 3),
            TripDayEntity(id: 'd4', tripId: 'past', dayNumber: 4),
            TripDayEntity(id: 'd5', tripId: 'past', dayNumber: 5),
          ],
        ),
        TripEntity(
          id: 'draft',
          userId: 'u1',
          title: 'Paris',
          destination: 'Paris',
          endDate: DateTime.utc(2026, 6, 5),
        ),
        TripEntity(
          id: 'future',
          userId: 'u1',
          title: 'Roma',
          destination: 'Roma',
          premiumUnlockedAt: DateTime.utc(2026, 1, 1),
          endDate: DateTime.utc(2026, 12, 30),
        ),
      ],
      now: DateTime(2026, 12, 16),
    );

    expect(items, hasLength(1));
    expect(items.single.destination, 'São Paulo');
    expect(items.single.daysLabel, '5 dias');
    expect(items.single.id, 'past');
  });
}
