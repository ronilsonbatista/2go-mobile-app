import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_home/twogo_home.dart';

void main() {
  const parser = HomeExpiredTripsParser();
  final now = DateTime(2026, 12, 16);

  test('keeps paid trips whose endDate is before today', () {
    final trips = parser.parse(
      {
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
      },
      now: now,
    );

    expect(trips, hasLength(1));
    expect(trips.single.id, 'past');
    expect(trips.single.destination, 'Lisboa');
    expect(trips.single.dayCount, 2);
    expect(trips.single.coverImageUrl, 'https://example.com/lisboa.jpg');
  });

  test('does not invent São Paulo or Paris when the list is empty', () {
    expect(parser.parse({'data': <dynamic>[]}, now: now), isEmpty);
  });
}
