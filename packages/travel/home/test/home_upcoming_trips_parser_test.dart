import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_home/twogo_home.dart';

void main() {
  const parser = HomeUpcomingTripsParser();
  final now = DateTime(2027, 1, 1);

  test(
    'keeps a later saved trip and drops the next trip and expired trips',
    () {
      final trips = parser.parse(
        {
          'data': [
            {
              'id': 'jan-roma',
              'destination': 'Roma',
              'startDate': '2027-01-05T00:00:00.000Z',
              'endDate': '2027-01-08T00:00:00.000Z',
            },
            {
              'id': 'italy-10',
              'destination': 'Roma, Lácio, Itália',
              'startDate': '2027-05-10T00:00:00.000Z',
              'endDate': '2027-05-19T00:00:00.000Z',
            },
            {
              'id': 'expired-roma',
              'destination': 'Roma',
              'startDate': '2026-12-10T00:00:00.000Z',
              'endDate': '2026-12-12T00:00:00.000Z',
            },
          ],
        },
        now: now,
        excludeTripId: 'jan-roma',
      );

      expect(trips, hasLength(1));
      expect(trips.single.id, 'italy-10');
      expect(trips.single.destinationNames, ['Roma, Lácio, Itália']);
    },
  );
}
