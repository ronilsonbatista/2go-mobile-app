import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_checkout/twogo_checkout.dart';
import 'package:twogo_trips/trips.dart';

void main() {
  test('cart card uses the saved trip destination, travelers and dates', () {
    final preview = CheckoutTripPreview.fromTrip(
      TripEntity(
        id: 'italy-10',
        userId: 'u1',
        title: 'Viagem para Roma',
        destination: 'Roma, Lácio, Itália',
        startDate: DateTime.utc(2027, 5, 10),
        endDate: DateTime.utc(2027, 5, 19),
        preferences: const {
          'travelers': {'adults': 1},
        },
      ),
    );

    expect(preview.destination, 'Roma, Lácio, Itália');
    expect(preview.peopleCount, 1);
    expect(preview.datesLabel, '10 a 19 de maio');
  });
}
