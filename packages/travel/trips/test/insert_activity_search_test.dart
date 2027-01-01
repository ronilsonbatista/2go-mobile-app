import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_places/places.dart';
import 'package:twogo_trips/trips.dart';

class _FailingSearch extends SearchPlacesUseCase {
  _FailingSearch() : super(repository: _UnusedPlaces());

  @override
  Future<Result<List<PlaceSearchResult>>> call(String query) async {
    return Result.failure(
      const UnknownFailure(
        code: 'PLACES_PROVIDER_NO_CREDIT',
        message:
            'A busca de lugares está indisponível porque o provedor está sem crédito.',
        statusCode: 503,
      ),
    );
  }
}

class _UnusedPlaces implements PlacesRepository {
  @override
  Future<Result<PlaceSearchResult?>> getPlaceDetails(String id) async =>
      Result.success(null);

  @override
  Future<Result<List<PlaceSearchResult>>> searchHotels(
    String query, {
    double? latitude,
    double? longitude,
  }) async => Result.success(const []);

  @override
  Future<Result<List<PlaceSearchResult>>> searchHotelsAutocomplete(
    String query, {
    double? latitude,
    double? longitude,
    int? radiusMeters,
  }) async => Result.success(const []);

  @override
  Future<Result<List<PlaceSearchResult>>> searchPlaceText(String query) async =>
      Result.success(const []);

  @override
  Future<Result<List<PlaceSearchResult>>> searchPlaces(String query) async =>
      Result.success(const []);
}

class _UnusedTrips implements TripsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('insert search shows the provider-without-credit message', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: InsertActivityPage(
          controls: TripControls(
            repository: _UnusedTrips(),
            reloadTrip: () async {},
            searchPlaces: _FailingSearch(),
          ),
          dayId: 'day-1',
          nextOrder: 1,
          destinationHint: 'Roma',
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Colosseo Roma');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();

    expect(
      find.text(
        'A busca de lugares está indisponível porque o provedor está sem crédito.',
      ),
      findsOneWidget,
    );
    expect(find.text('Não foi possível buscar atividades.'), findsNothing);
  });
}
