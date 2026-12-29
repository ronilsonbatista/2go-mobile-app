import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_home/twogo_home.dart';

void main() {
  const parser = HomeExpiredTripsParser();
  final now = DateTime(2026, 12, 16);

  test('keeps trips whose endDate is before today', () {
    final trips = parser.parse({
      'success': true,
      'data': [
        {
          'id': 'past',
          'destination': 'Lisboa',
          'coverImage': 'https://example.com/lisboa.jpg',
          'startDate': '2026-03-10T00:00:00.000Z',
          'endDate': '2026-03-16T00:00:00.000Z',
          'premiumUnlockedAt': '2026-01-01T00:00:00.000Z',
          'days': [
            {'id': 'd1'},
            {'id': 'd2'},
          ],
        },
        {
          'id': 'future',
          'destination': 'Roma',
          'endDate': '2027-03-16T00:00:00.000Z',
          'premiumUnlockedAt': '2026-01-01T00:00:00.000Z',
        },
        {
          'id': 'draft',
          'destination': 'Paris',
          'endDate': '2026-03-16T00:00:00.000Z',
          'premiumUnlockedAt': null,
        },
      ],
    }, now: now);

    expect(trips, hasLength(2));
    expect(trips.map((trip) => trip.id), ['past', 'draft']);
    expect(trips.first.destination, 'Lisboa');
    expect(trips.first.dayCount, 2);
    expect(trips.first.coverImageUrl, 'https://example.com/lisboa.jpg');
  });

  test(
    'uses the UTC calendar day so a past trip is not hidden by the fuso',
    () {
      final trips = parser.parse([
        {
          'id': 'rome',
          'destination': 'Roma',
          'endDate': '2026-12-15T00:00:00.000Z',
        },
      ], now: DateTime.utc(2026, 12, 16, 2));
      expect(trips.single.id, 'rome');
    },
  );

  test('does not invent São Paulo or Paris when the list is empty', () {
    expect(parser.parse({'data': <dynamic>[]}, now: now), isEmpty);
  });
}
