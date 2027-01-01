import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_mobile_app/src/planning/new_dates_trip_seed.dart';
import 'package:twogo_trips/trips.dart';

void main() {
  final owned = TripEntity(
    id: 'asia-1',
    userId: 'u1',
    title: '15 Dias pela Ásia',
    destination: 'Ásia: Tóquio, Quioto, Osaka, Seul e Bangkok',
    startDate: DateTime.utc(2026, 11, 1),
    endDate: DateTime.utc(2026, 11, 15),
    preferences: {
      'destinations': [
        {
          'name': 'Tóquio, Japão',
          'city': 'Tóquio',
          'country': 'Japão',
          'numberOfDays': 3,
        },
        {
          'name': 'Bangkok, Tailândia',
          'city': 'Bangkok',
          'country': 'Tailândia',
          'numberOfDays': 3,
        },
      ],
      'travelers': {'adults': 2, 'children': 0, 'elders': 0},
      'interests': ['GASTRONOMY'],
      'activityHours': {'startTime': '09:00', 'endTime': '18:30'},
      'budgetLevel': 'MEDIUM',
      'travelStyle': 'COMFORT',
    },
  );

  test('new dates reads the owned trip from GET /trips', () async {
    final repository = _ScriptedTripsRepository(owned: [owned]);

    final trip = await loadTripForNewDates(repository, 'asia-1');
    final seed = newDatesSeedFromTrip(trip);

    expect(repository.getMyTripsCalls, 1);
    expect(repository.getTripByIdCalls, 0);
    expect(trip.id, 'asia-1');
    expect(seed.destinations.map((d) => d.name), [
      'Tóquio, Japão',
      'Bangkok, Tailândia',
    ]);
    expect(seed.hasTravelers, isTrue);
    expect(seed.hasInterests, isTrue);
    expect(seed.hasBudget, isTrue);
    expect(seed.hasActivityWindow, isTrue);
  });

  test('new dates falls back to GET /trips/:id when the list misses the trip',
      () async {
    final repository = _ScriptedTripsRepository(
      owned: const [],
      detail: owned,
    );

    final trip = await loadTripForNewDates(repository, 'asia-1');

    expect(repository.getMyTripsCalls, 1);
    expect(repository.getTripByIdCalls, 1);
    expect(trip.id, 'asia-1');
  });
}

class _ScriptedTripsRepository implements TripsRepository {
  _ScriptedTripsRepository({required this.owned, this.detail});

  final List<TripEntity> owned;
  final TripEntity? detail;
  int getMyTripsCalls = 0;
  int getTripByIdCalls = 0;

  @override
  Future<List<TripEntity>> getMyTrips() async {
    getMyTripsCalls++;
    return owned;
  }

  @override
  Future<TripEntity> getTripById(String id) async {
    getTripByIdCalls++;
    final trip = detail;
    if (trip == null) {
      throw StateError('detail should not be read');
    }
    return trip;
  }

  @override
  Future<TripDayEntity> addTripDay(
    String tripId,
    int dayNumber, {
    String? title,
  }) => throw UnimplementedError();

  @override
  Future<ItineraryItemEntity> addItineraryItem(
    String dayId,
    ItineraryItemEntity item,
  ) => throw UnimplementedError();

  @override
  Future<TripEntity> createTrip({
    required String title,
    required String destination,
    DateTime? startDate,
    DateTime? endDate,
  }) => throw UnimplementedError();

  @override
  Future<void> deleteItineraryItem(String itemId) => throw UnimplementedError();

  @override
  Future<void> deleteTrip(String id) => throw UnimplementedError();

  @override
  Future<TripEntity> generateAiItinerary(
    String tripId,
    Map<String, dynamic> preferences,
  ) => throw UnimplementedError();

  @override
  Future<void> reorderItineraryItem(String itemId, int newOrder) =>
      throw UnimplementedError();

  @override
  Future<TripEntity> updateTrip(TripEntity trip) => throw UnimplementedError();

  @override
  Future<ItineraryItemEntity> updateItineraryItem(ItineraryItemEntity item) =>
      throw UnimplementedError();

  @override
  Future<AccommodationDraft?> getAccommodation(String tripId) =>
      throw UnimplementedError();

  @override
  Future<AccommodationDraft> saveAccommodation(
    String tripId,
    AccommodationDraft stay,
  ) => throw UnimplementedError();

  @override
  Future<void> deleteAccommodation(String tripId) => throw UnimplementedError();

  @override
  Future<AlternativesResult> getItemAlternatives(
    String itemId, {
    AlternativesFilter filter = AlternativesFilter.empty,
  }) => throw UnimplementedError();

  @override
  Future<SwapQuota> substituteItem(String itemId, Map<String, dynamic> body) =>
      throw UnimplementedError();

  @override
  Future<MealRecommendationsResult> getMealRecommendations(
    String dayId, {
    String? period,
  }) => throw UnimplementedError();

  @override
  Future<void> pinMeal(String itemId, Map<String, dynamic> body) =>
      throw UnimplementedError();

  @override
  Future<void> unpinMeal(String itemId) => throw UnimplementedError();

  @override
  Future<void> updateItemDuration(String itemId, int duration) =>
      throw UnimplementedError();

  @override
  Future<VerifiedPlaceDetails?> getVerifiedDetails(String itemId) =>
      throw UnimplementedError();

  @override
  Future<Map<String, TripDayWeather>> getTripWeather(String tripId) async =>
      const {};
}
