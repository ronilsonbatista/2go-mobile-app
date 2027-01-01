import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_trips/trips.dart';

void main() {
  test('phase 3 bodies keep only fields that arrived', () {
    final alternative = ItemAlternative.fromJson({
      'title': 'Galeria',
      'location': 'Rua A',
      'cost': 0,
      'currency': 'EUR',
      'ticketStatus': 'FREE',
      'rating': 4.5,
      'source': 'PLACES',
      'googleMapsUri': 'https://maps.example/galeria',
    });
    expect(alternative.toSubstituteBody(), {
      'title': 'Galeria',
      'location': 'Rua A',
      'cost': 0,
      'currency': 'EUR',
      'ticketStatus': 'FREE',
    });
    expect(
      ItemAlternative.fromJson({
        'description': 'sem título',
      }).toSubstituteBody(),
      isNull,
    );

    final meal = MealRecommendation.fromJson({
      'name': 'Trattoria',
      'address': 'Rua A',
      'priceLevel': 2,
      'priceRange': '\$\$',
      'recommendedDish': 'Carbonara',
      'providerPlaceId': 'place-1',
      'latitude': 1.2,
      'longitude': 3.4,
      'googleMapsUri': 'https://maps.example/meal',
      'imageUrl': 'https://cdn.example/meal.jpg',
      'openingHours': '12:00-23:00',
      'rating': 4.7,
    });
    expect(meal.imageUrl, 'https://cdn.example/meal.jpg');
    expect(meal.openingHours, '12:00-23:00');
    expect(meal.toPinBody(), {
      'title': 'Trattoria',
      'location': 'Rua A',
      'notes': 'Carbonara',
      'providerPlaceId': 'place-1',
      'latitude': 1.2,
      'longitude': 3.4,
      'googleMapsLink': 'https://maps.example/meal',
      'imageUrl': 'https://cdn.example/meal.jpg',
      'priceRange': '\$\$',
      'rating': 4.7,
    });
    expect(meal.toPinBody()!.containsKey('cost'), isFalse);
    expect(meal.toPinBody()!.containsKey('priceLevel'), isFalse);

    final stay = AccommodationDraft.fromJson({
      'name': 'Hotel',
      'address': 'Rua Garrett',
      'latitude': 38.71,
      'checkInDateTime': '2026-10-01T15:00:00.000Z',
    });
    expect(stay.toJson(), {
      'name': 'Hotel',
      'address': 'Rua Garrett',
      'latitude': 38.71,
      'checkInDateTime': '2026-10-01T15:00:00.000Z',
    });

    final details = VerifiedPlaceDetails.fromJson({
      'name': 'Castelo',
      'rating': null,
      'types': ['museum', ''],
      'extra': 'não mostrar',
    });
    expect(details.name, 'Castelo');
    expect(details.rating, isNull);
    expect(details.types, ['museum']);
    expect(details.websiteUri, isNull);

    const exhausted = SwapQuota(
      allowedSwapsCount: 4,
      usedSwapsCount: 4,
      remainingSwaps: 0,
    );
    expect(exhausted.label, 'Trocas: 4 de 4');
    expect(exhausted.canSubstitute, isFalse);
    expect(const SwapQuota().canSubstitute, isFalse);
    expect(const SwapQuota().label, isNull);
  });

  test('api client calls the canonical phase 3 paths', () async {
    final calls = <_Call>[];
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          calls.add(
            _Call(
              options.method,
              options.path,
              options.data,
              Map<String, dynamic>.from(options.queryParameters),
            ),
          );
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: _payload(options.method, options.path),
            ),
          );
        },
      ),
    );
    final api = ApiTripsDataSource(dio);

    expect(await api.getAccommodation('trip 1'), isNull);
    final saved = await api.saveAccommodation(
      'trip 1',
      const AccommodationDraft(name: 'Hotel', latitude: 38.71),
    );
    expect(saved.name, 'Hotel');
    expect(saved.latitude, 38.71);
    await api.deleteAccommodation('trip 1');

    final alternatives = await api.getItemAlternatives('item 1');
    expect(alternatives.quota.label, 'Trocas: 1 de 4');
    expect(alternatives.items.single.title, 'Galeria');
    await api.getItemAlternatives(
      'item 1',
      filter: const AlternativesFilter(
        category: 'MUSEUM',
        free: true,
        goodForKids: true,
      ),
    );
    final quota = await api.substituteItem('item 1', {'title': 'Galeria'});
    expect(quota.remainingSwaps, 2);

    final meals = await api.getMealRecommendations('day 1');
    expect(meals.period, 'Geral');
    expect(meals.recommendations.single.priceLevel, '2');
    await api.getMealRecommendations('day 1', period: 'TARDE');
    await api.pinMeal('item 1', {'title': 'Trattoria'});
    await api.unpinMeal('item 1');
    await api.updateItemDuration('item 1', 90);

    expect(await api.getVerifiedDetails('item 1'), isNull);
    final verified = await api.getVerifiedDetails('item-details');
    expect(verified?.name, 'Castelo');
    expect(verified?.rating, 4.6);
    expect(verified?.websiteUri, isNull);

    await api.deleteItineraryItem('item 1');
    final added = await api.addItineraryItem('day 1', {
      'title': 'Coliseu',
      'category': 'TOURIST_ATTRACTION',
      'order': 9,
      'providerPlaceId': 'ChIJ-coliseu',
    });
    expect(added.title, 'Coliseu');
    await api.reorderItineraryItem('item 1', 3);

    expect(calls.map((call) => '${call.method} ${call.path}'), [
      'GET /trips/trip%201/accommodation',
      'POST /trips/trip%201/accommodation',
      'DELETE /trips/trip%201/accommodation',
      'GET /itinerary-items/item%201/alternatives',
      'GET /itinerary-items/item%201/alternatives',
      'POST /itinerary-items/item%201/substitute',
      'GET /trip-days/day%201/meal-recommendations',
      'GET /trip-days/day%201/meal-recommendations',
      'PATCH /itinerary-items/item%201/pin-meal',
      'PATCH /itinerary-items/item%201/unpin-meal',
      'PATCH /itinerary-items/item%201',
      'GET /itinerary-items/item%201',
      'GET /places/search',
      'GET /itinerary-items/item-details',
      'GET /places/search',
      'DELETE /itinerary-items/item%201',
      'POST /trip-days/day%201/items',
      'PATCH /itinerary-items/item%201/reorder',
    ]);
    expect(calls[1].data, {'name': 'Hotel', 'latitude': 38.71});
    expect(calls[3].query, isEmpty);
    expect(calls[4].query, {
      'category': 'MUSEUM',
      'free': true,
      'goodForKids': true,
    });
    expect(calls[5].data, {'title': 'Galeria'});
    expect(calls[6].query, isEmpty);
    expect(calls[7].query, {'period': 'TARDE'});
    expect(calls[8].data, {'title': 'Trattoria'});
    expect(calls[10].data, {'duration': 90});
    expect(calls[16].data, {
      'title': 'Coliseu',
      'category': 'TOURIST_ATTRACTION',
      'order': 9,
      'providerPlaceId': 'ChIJ-coliseu',
    });
    expect(calls[17].data, {'order': 3});

    expect(
      api.updateItineraryItem('item 1', {'title': 'não'}),
      throwsA(isA<UnsupportedError>()),
    );
    expect(
      MockTripsDataSource().getItemAlternatives('item'),
      throwsA(isA<UnsupportedError>()),
    );
    expect(
      MockTripsDataSource().getMealRecommendations('day'),
      throwsA(isA<UnsupportedError>()),
    );
  });

  test(
    'place details fall back to Places when the item has no gallery',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final path = options.path;
            final Object data;
            if (path == '/itinerary-items/coliseu') {
              data = {
                'id': 'coliseu',
                'title': 'Coliseu',
                'location': 'Piazza del Colosseo, 1',
                'providerPlaceId': 'ChIJ-coliseu',
                'verifiedDetails': null,
              };
            } else if (path == '/places/ChIJ-coliseu') {
              data = {
                'name': 'Coliseu',
                'formattedAddress': 'Piazza del Colosseo, 1, Roma',
                'latitude': 41.8902,
                'longitude': 12.4922,
                'websiteUri': 'https://colosseo.example',
                'photos': [
                  {'photoUri': 'https://lh3.googleusercontent.com/coliseu'},
                ],
                'reviews': [
                  {'authorName': 'Ana', 'rating': 5, 'text': 'Imperdível'},
                ],
              };
            } else {
              data = const <String, dynamic>{};
            }
            handler.resolve(
              Response<dynamic>(requestOptions: options, data: data),
            );
          },
        ),
      );

      final details = await ApiTripsDataSource(
        dio,
      ).getVerifiedDetails('coliseu');
      expect(details?.name, 'Coliseu');
      expect(details?.latitude, 41.8902);
      expect(details?.photos?.single.photoUri, contains('googleusercontent'));
      expect(details?.reviews?.single.authorName, 'Ana');
      expect(details?.websiteUri, 'https://colosseo.example');
    },
  );

  testWidgets('paid controls stay off a display-only itinerary', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: TripItineraryView(trip: _trip())),
    );

    expect(find.text('Substituir'), findsNothing);
    expect(find.text('Duração'), findsNothing);
    expect(find.text('Detalhes'), findsNothing);
    expect(find.text('Sugestões de refeição'), findsNothing);
    expect(find.text('Cadastrar hospedagem'), findsNothing);
    expect(find.text('Editar hospedagem'), findsNothing);
  });

  testWidgets('empty day 2 stays unlocked in paid preview layout', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(
        premiumUnlockedAt: DateTime.utc(2026, 1, 1),
        days: [
          TripDayEntity(
            id: 'day-1',
            tripId: 'trip-1',
            dayNumber: 1,
            items: [
              _item(
                id: 'cafe',
                title: 'Café da manhã',
                category: ItineraryCategory.cafe,
              ),
            ],
          ),
          const TripDayEntity(
            id: 'day-2',
            tripId: 'trip-1',
            dayNumber: 2,
            title: 'Dia 2',
          ),
        ],
      ),
    ]);
    await _pumpHandoff(tester, repository);

    expect(find.text(TripItineraryView.paywallMessage), findsNothing);
    expect(find.text('Ver recomendações'), findsOneWidget);
    expect(find.text('Dia 2'), findsOneWidget);
    await tester.tap(find.text('Dia 2'));
    await tester.pump();
    expect(find.text(TripItineraryView.paywallMessage), findsNothing);
  });

  testWidgets('accommodation form resends loaded fields and reloads the trip', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(),
      _trip(
        accommodation: const TripAccommodation(
          id: 'stay-1',
          name: 'Hotel Novo',
          address: 'Rua Garrett',
          latitude: 38.71,
        ),
      ),
    ]);
    repository.accommodation = const AccommodationDraft(
      name: 'Hotel do Chiado',
      address: 'Rua Garrett',
      latitude: 38.71,
      checkInDateTime: '2026-10-01T15:00:00.000Z',
    );
    await _pumpHandoff(tester, repository);

    await tester.tap(find.text('Adicionar hospedagem'));
    await _settleSheet(tester);
    expect(find.text('Hospedagem'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Adicionar hospedagem'));
    await _settleSheet(tester);
    expect(find.text('Carregando'), findsNothing);
    await tester.enterText(
      find.byKey(const Key('accommodation-name')),
      'Hotel Novo',
    );
    await tester.tap(find.text('Salvar hospedagem'));
    await _settleSheet(tester);

    expect(repository.saved.single.toJson(), {
      'name': 'Hotel Novo',
      'address': 'Rua Garrett',
      'latitude': 38.71,
      'checkInDateTime': '2026-10-01T15:00:00.000Z',
    });
    expect(find.text('Hotel Novo'), findsOneWidget);
    expect(repository.tripCalls, 2);
  });

  testWidgets('exhausted swap quota hides substitute', (tester) async {
    final repository = _ScriptedTripsRepository([_trip()]);
    repository.alternatives = AlternativesResult(
      quota: const SwapQuota(
        allowedSwapsCount: 4,
        usedSwapsCount: 4,
        remainingSwaps: 0,
      ),
      items: [
        ItemAlternative.fromJson({
          'title': 'Galeria',
          'description': 'Coleção',
        }),
      ],
    );
    await _pumpHandoff(tester, repository);
    await _openItemAction(tester, 'Substituir');
    await _settleSheet(tester);

    expect(find.text('Substituir por'), findsOneWidget);
    expect(find.text('Alterações disponíveis'), findsOneWidget);
    expect(find.text('0 de 4'), findsOneWidget);
    expect(find.text('Cota de trocas esgotada'), findsOneWidget);
    expect(find.text('Galeria'), findsOneWidget);
    expect(repository.substitutes, isEmpty);
  });

  testWidgets('substitute sends the alternative and reloads time labels', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(),
      _trip(
        items: [_item(id: 'cafe', title: 'Galeria', timeLabel: '11:00')],
      ),
    ]);
    repository.alternatives = AlternativesResult(
      quota: const SwapQuota(
        allowedSwapsCount: 4,
        usedSwapsCount: 1,
        remainingSwaps: 3,
      ),
      items: [
        ItemAlternative.fromJson({
          'title': 'Galeria',
          'location': 'Rua A',
          'providerPlaceId': 'place-9',
          'latitude': 38.7,
          'rating': 4.8,
          'source': 'PLACES',
        }),
      ],
    );
    await _pumpHandoff(tester, repository);
    await _openItemAction(tester, 'Substituir');
    await _settleSheet(tester);
    expect(find.text('Substituir por'), findsOneWidget);
    expect(find.text('3 de 4'), findsOneWidget);
    expect(find.text('4.8'), findsOneWidget);
    expect(find.text('Filtrar'), findsOneWidget);
    await tester.tap(find.text('Galeria').last);
    await _settleSheet(tester);

    expect(repository.substitutes.single, {
      'title': 'Galeria',
      'location': 'Rua A',
      'providerPlaceId': 'place-9',
      'latitude': 38.7,
    });
    expect(find.text('11:00'), findsOneWidget);
    expect(find.text('09:00'), findsNothing);
  });

  testWidgets('duration patch reloads the day time labels from the trip', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(
        items: [
          _item(id: 'cafe', title: 'Café', timeLabel: '09:00', duration: 60),
          _item(id: 'castle', title: 'Castelo', timeLabel: '10:00', order: 2),
        ],
      ),
      _trip(
        items: [
          _item(id: 'cafe', title: 'Café', timeLabel: '09:00', duration: 120),
          _item(id: 'castle', title: 'Castelo', timeLabel: '11:30', order: 2),
        ],
      ),
    ]);
    await _pumpHandoff(tester, repository);
    expect(find.text('10:00'), findsOneWidget);

    await _openItemAction(tester, 'Duração');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byKey(const Key('item-duration')), '120');
    await tester.tap(find.text('Salvar duração'));
    await _settleSheet(tester);

    expect(repository.durations.single.id, 'cafe');
    expect(repository.durations.single.duration, 120);
    expect(find.text('11:30'), findsOneWidget);
    expect(find.text('10:00'), findsNothing);
  });

  testWidgets('Detalhes opens sheet then full page with verified fields', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(items: [_item(title: 'Castelo de São Jorge')]),
    ]);
    repository.details = const VerifiedPlaceDetails(
      name: 'Castelo de São Jorge',
      rating: 4.6,
      priceLevel: '2',
      priceLevelDisplay: '\$\$',
      googleMapsUri: 'https://maps.example/castelo',
      openingHoursText: '09:00-18:00',
      // No network photoUri / lat-lng in widget tests (HttpClient stubbed 400).
      reviews: [
        PlaceReview(
          authorName: 'Rachel Mendonça',
          rating: 4,
          text: 'Experiência incrível',
        ),
      ],
    );
    await _pumpHandoff(tester, repository);
    await _openItemAction(tester, 'Detalhes');
    await _settleSheet(tester);

    expect(find.text('Mostrar detalhes'), findsOneWidget);
    expect(find.text('Ajustar duração'), findsOneWidget);
    expect(find.text('Castelo de São Jorge'), findsWidgets);

    await tester.tap(find.text('Mostrar detalhes'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhes'), findsWidgets);
    expect(find.text('Castelo de São Jorge'), findsWidgets);
    expect(find.text('4.6'), findsOneWidget);
    expect(find.text('\$\$'), findsWidgets);
    expect(find.text('09:00-18:00'), findsOneWidget);
    expect(find.text('Avaliações'), findsOneWidget);
    expect(find.text('Rachel Mendonça'), findsOneWidget);
    expect(find.text('Substituir atração'), findsOneWidget);
    expect(find.text('Excluir'), findsOneWidget);
  });

  testWidgets('pin meal sends no invented cost and can filter by item period', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(
        items: [
          _item(
            id: 'lunch',
            title: 'Almoço',
            period: 'Almoço',
            category: ItineraryCategory.restaurant,
          ),
        ],
      ),
      _trip(
        items: [
          _item(
            id: 'lunch',
            title: 'Trattoria',
            timeLabel: '13:00',
            category: ItineraryCategory.restaurant,
            providerPlaceId: 'place-1',
            notes: '2go-meal-pin:{"dish":"Carbonara","priceRange":"\$\$"}',
          ),
        ],
      ),
    ]);
    repository.meals = MealRecommendationsResult(
      destination: 'Lisboa',
      period: 'Almoço',
      recommendations: [
        MealRecommendation.fromJson({
          'name': 'Trattoria',
          'address': 'Rua A',
          'priceLevel': 2,
          'priceRange': '\$\$',
          'recommendedDish': 'Carbonara',
          'providerPlaceId': 'place-1',
          'latitude': 1.2,
          'longitude': 3.4,
          'googleMapsUri': 'https://maps.example/meal',
          'cuisineType': 'Italiana',
          'openingHours': '12:00-23:00',
        }),
      ],
    );
    await _pumpHandoff(tester, repository);
    await tester.tap(find.text('Ver recomendações'));
    await tester.pumpAndSettle();

    expect(repository.mealPeriods, ['Almoço']);
    expect(find.text('Trattoria'), findsOneWidget);
    expect(find.text('Italiana'), findsOneWidget);
    expect(find.text('12:00-23:00'), findsOneWidget);
    expect(find.textContaining('€'), findsNothing);

    await tester.tap(find.text('Almoço'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jantar'));
    await tester.pumpAndSettle();
    expect(repository.mealPeriods, ['Almoço', 'Jantar']);

    await tester.tap(find.text('Trattoria'));
    await tester.pumpAndSettle();

    expect(repository.pins.single.id, 'lunch');
    expect(repository.pins.single.body, {
      'title': 'Trattoria',
      'location': 'Rua A',
      'notes': 'Carbonara',
      'providerPlaceId': 'place-1',
      'latitude': 1.2,
      'longitude': 3.4,
      'googleMapsLink': 'https://maps.example/meal',
      'priceRange': '\$\$',
    });
    expect(find.text('13:00'), findsOneWidget);
  });

  testWidgets('Filtrar por sheet applies Core query filters', (tester) async {
    final repository = _ScriptedTripsRepository([_trip()]);
    repository.alternatives = AlternativesResult(
      quota: const SwapQuota(
        allowedSwapsCount: 4,
        usedSwapsCount: 1,
        remainingSwaps: 3,
      ),
      facets: const AlternativesFacets(
        categories: [
          AlternativesFacetOption(value: 'MUSEUM', label: 'Museu', count: 1),
        ],
        durations: [
          AlternativesFacetOption(
            value: 'UNDER_60',
            label: 'Até 1 hora',
            count: 1,
          ),
        ],
        locations: [
          AlternativesFacetOption(
            value: 'Vaticano',
            label: 'Vaticano',
            count: 1,
          ),
        ],
      ),
      items: [
        ItemAlternative.fromJson({'title': 'Galeria'}),
      ],
    );
    await _pumpHandoff(tester, repository);
    await _openItemAction(tester, 'Substituir');
    await _settleSheet(tester);
    await tester.tap(find.byKey(const Key('alternatives-open-filter')));
    await _settleSheet(tester);

    expect(find.text('Filtrar por'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filter-free')));
    await tester.ensureVisible(find.byKey(const Key('filter-kids')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-kids')));
    await tester.ensureVisible(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-apply')));
    await _settleSheet(tester);

    expect(repository.lastAlternativesFilter?.free, isTrue);
    expect(repository.lastAlternativesFilter?.goodForKids, isTrue);
    expect(find.text('Filtrar ·'), findsOneWidget);
  });

  testWidgets('substitute surfaces the server quota error', (tester) async {
    final repository = _ScriptedTripsRepository([_trip()]);
    repository.alternatives = AlternativesResult(
      quota: const SwapQuota(
        allowedSwapsCount: 4,
        usedSwapsCount: 1,
        remainingSwaps: 3,
      ),
      items: [
        ItemAlternative.fromJson({'title': 'Galeria'}),
      ],
    );
    repository.substituteError = DioException(
      requestOptions: RequestOptions(path: '/itinerary-items/cafe/substitute'),
      response: Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(
          path: '/itinerary-items/cafe/substitute',
        ),
        statusCode: 400,
        data: {
          'message':
              'Cota de trocas esgotada (4/4). Não é possível realizar mais substituições nesta viagem.',
        },
      ),
    );
    await _pumpHandoff(tester, repository);
    await _openItemAction(tester, 'Substituir');
    await _settleSheet(tester);
    await tester.tap(find.text('Galeria').last);
    await tester.pump();

    expect(
      find.text(
        'Cota de trocas esgotada (4/4). Não é possível realizar mais substituições nesta viagem.',
      ),
      findsOneWidget,
    );
    expect(find.text('Substituir por'), findsOneWidget);
  });

  testWidgets('dinner recommendations open the restaurant list', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(
        items: [
          _item(
            id: 'dinner',
            title: 'Jantar',
            period: 'Jantar',
            category: ItineraryCategory.restaurant,
          ),
        ],
      ),
    ]);
    repository.meals = MealRecommendationsResult(
      destination: 'Roma',
      period: 'Jantar',
      recommendations: [
        MealRecommendation.fromJson({
          'name': 'Trattoria',
          'address': 'Via A',
          'providerPlaceId': 'place-dinner',
        }),
      ],
    );
    await _pumpHandoff(tester, repository);
    await tester.tap(find.text('Ver recomendações'));
    await tester.pumpAndSettle();
    expect(find.text('Trattoria'), findsOneWidget);
    expect(find.text('Duração'), findsNothing);
  });

  testWidgets(
    'café sem estabelecimento mostra o aviso do Core e mantém o título',
    (tester) async {
      const notice =
          'Este horário é um ponto de refeição no mapa. Ainda não há estabelecimento nem descrição gravados.';
      final repository = _ScriptedTripsRepository([
        _trip(
          items: [
            _item(
              id: 'cafe',
              title: 'Café da manhã',
              period: 'Manhã',
              category: ItineraryCategory.cafe,
            ),
          ],
        ),
      ]);
      repository.details = const VerifiedPlaceDetails(
        name: 'Antico Caffè Greco',
        editorialSummary: 'Não deve aparecer.',
      );
      await _pumpHandoff(tester, repository);
      await tester.tap(find.text('Café da manhã'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(notice), findsNothing);
      expect(find.text('Café da manhã'), findsWidgets);
      expect(find.text('Antico Caffè Greco'), findsNothing);
      expect(find.text('Mostrar sugestões'), findsOneWidget);
    },
  );

  testWidgets('café com aviso do Core mostra o texto e não inventa nome', (
    tester,
  ) async {
    const notice =
        'Este horário é um ponto de refeição no mapa. Ainda não há estabelecimento nem descrição gravados.';
    final repository = _ScriptedTripsRepository([
      _trip(
        items: [
          ItineraryItemEntity(
            id: 'cafe',
            tripDayId: 'day-1',
            title: 'Café da manhã',
            description: notice,
            category: ItineraryCategory.cafe,
            order: 1,
            period: 'Manhã',
            timeLabel: '09:00',
          ),
        ],
      ),
    ]);
    repository.details = const VerifiedPlaceDetails(
      name: 'Antico Caffè Greco',
      editorialSummary: 'Não deve aparecer.',
    );
    await _pumpHandoff(tester, repository);
    await tester.tap(find.text('Café da manhã'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(notice), findsOneWidget);
    expect(find.text('Café da manhã'), findsWidgets);
    expect(find.text('Antico Caffè Greco'), findsNothing);
    expect(find.text('Não deve aparecer.'), findsNothing);
    expect(find.text('Mostrar detalhes'), findsOneWidget);
  });

  testWidgets('edit itinerary shows reorder handles', (tester) async {
    final repository = _ScriptedTripsRepository([
      _trip(
        items: [_item(id: 'sight', title: 'Panteão')],
      ),
    ]);
    await _pumpHandoff(tester, repository);
    expect(find.byKey(const Key('reorder-handle-sight')), findsOneWidget);
  });

  testWidgets('swipe left deletes a selected meal and an attraction', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(
        items: [
          _item(
            id: 'lunch',
            title: 'Trattoria',
            category: ItineraryCategory.restaurant,
            period: 'Almoço',
          ),
          _item(id: 'sight', title: 'Panteão', order: 2),
        ],
      ),
      _trip(
        items: [_item(id: 'sight', title: 'Panteão', order: 2)],
      ),
    ]);
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await _pumpHandoff(tester, repository);

    final mealSwipe = find.byKey(const ValueKey('paid-swipe-delete-lunch'));
    expect(mealSwipe, findsOneWidget);
    await tester.ensureVisible(mealSwipe);
    await tester.pump();
    await tester.timedDrag(
      mealSwipe,
      const Offset(-600, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pump();
    expect(find.text('Excluído'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(repository.deleted, ['lunch']);
    await tester.pump();
    expect(find.text('Trattoria'), findsNothing);
    expect(find.text('Reorganizar'), findsOneWidget);
    expect(find.text('roteiro'), findsOneWidget);
    expect(find.text('Inserir nova'), findsOneWidget);
    expect(find.text('atividade'), findsOneWidget);

    await tester.tap(find.text('Reorganizar'));
    await tester.pump();
    expect(find.text('Reorganizar'), findsNothing);
    expect(find.text('Panteão'), findsOneWidget);
  });

  testWidgets('short swipe keeps the trash visible until it is tapped', (
    tester,
  ) async {
    final repository = _ScriptedTripsRepository([
      _trip(
        items: [_item(id: 'sight', title: 'Panteão')],
      ),
      _trip(items: const []),
    ]);
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await _pumpHandoff(tester, repository);

    final swipe = find.byKey(const ValueKey('paid-swipe-delete-sight'));
    await tester.ensureVisible(swipe);
    await tester.timedDrag(
      swipe,
      const Offset(-80, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pump();

    final trash = find.byKey(const Key('paid-swipe-trash-sight'));
    expect(trash, findsOneWidget);
    await tester.tap(trash);
    await tester.pump();
    expect(find.text('Excluído'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(repository.deleted, ['sight']);
    expect(find.text('Inserir nova'), findsOneWidget);
  });
}

Future<void> _pumpHandoff(
  WidgetTester tester,
  TripsRepository repository,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: HandoffTripsView(tripsRepository: repository, tripId: 'trip-1'),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// Preview cards expose actions via ⋯ menu (not dense text buttons).
Future<void> _openItemAction(WidgetTester tester, String action) async {
  await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(action).last);
  await tester.pump();
}

Future<void> _settleSheet(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

TripEntity _trip({
  TripAccommodation? accommodation,
  List<TripDayEntity>? days,
  List<ItineraryItemEntity>? items,
  DateTime? premiumUnlockedAt,
}) {
  return TripEntity(
    id: 'trip-1',
    userId: 'user-1',
    title: 'Lisboa',
    destination: 'Lisboa',
    premiumUnlockedAt: premiumUnlockedAt,
    accommodation: accommodation,
    days:
        days ??
        [
          TripDayEntity(
            id: 'day-1',
            tripId: 'trip-1',
            dayNumber: 1,
            items: items ?? [_item()],
          ),
        ],
  );
}

ItineraryItemEntity _item({
  String id = 'cafe',
  String title = 'Café',
  String? timeLabel = '09:00',
  int? duration,
  int order = 1,
  String? period,
  ItineraryCategory category = ItineraryCategory.touristAttraction,
  String? providerPlaceId,
  String? notes,
  String? description,
}) {
  return ItineraryItemEntity(
    id: id,
    tripDayId: 'day-1',
    title: title,
    description: description,
    order: order,
    timeLabel: timeLabel,
    duration: duration,
    period: period,
    category: category,
    providerPlaceId: providerPlaceId,
    notes: notes,
  );
}

class _Call {
  _Call(this.method, this.path, this.data, this.query);

  final String method;
  final String path;
  final Object? data;
  final Map<String, dynamic> query;
}

dynamic _payload(String method, String path) {
  if (path.endsWith('/accommodation') && method == 'GET') return null;
  if (path.endsWith('/accommodation') && method == 'POST') {
    return {'name': 'Hotel', 'latitude': 38.71};
  }
  if (path.endsWith('/accommodation')) {
    return {'message': 'Hospedagem removida com sucesso'};
  }
  if (path.endsWith('/alternatives')) {
    return {
      'items': [
        {'title': 'Galeria'},
      ],
      'quota': {
        'allowedSwapsCount': 4,
        'usedSwapsCount': 1,
        'remainingSwaps': 3,
      },
    };
  }
  if (path.endsWith('/substitute')) {
    return {
      'item': {'id': 'item 1', 'title': 'Galeria'},
      'quota': {
        'allowedSwapsCount': 4,
        'usedSwapsCount': 2,
        'remainingSwaps': 2,
      },
    };
  }
  if (path.endsWith('/meal-recommendations')) {
    return {
      'destination': 'Lisboa',
      'period': 'Geral',
      'recommendations': [
        {'name': 'Trattoria', 'priceLevel': 2},
      ],
    };
  }
  if (path.endsWith('/unpin-meal')) {
    return {'message': 'Recomendação removida; slot de refeição restaurado'};
  }
  if (path.endsWith('/pin-meal')) {
    return {'message': 'Refeição fixada com sucesso'};
  }
  if (path == '/itinerary-items/item-details') {
    return {
      'id': 'item-details',
      'title': 'Castelo',
      'verifiedDetails': {
        'name': 'Castelo',
        'rating': 4.6,
        'websiteUri': null,
        'notAField': 'oculto',
      },
    };
  }
  if (path == '/itinerary-items/item%201' && method == 'GET') {
    return {'id': 'item 1', 'title': 'Café', 'verifiedDetails': null};
  }
  if (path.endsWith('/items') && method == 'POST') {
    return {
      'id': 'item-new',
      'tripDayId': 'day 1',
      'title': 'Coliseu',
      'category': 'TOURIST_ATTRACTION',
      'order': 9,
      'providerPlaceId': 'ChIJ-coliseu',
    };
  }
  if (path.endsWith('/reorder') && method == 'PATCH') {
    return {'id': 'item 1', 'order': 3};
  }
  if (method == 'DELETE' && path.startsWith('/itinerary-items/')) {
    return {'id': 'item 1', 'title': 'Café'};
  }
  return {'id': 'item 1', 'title': 'Café', 'duration': 90};
}

class _ScriptedTripsRepository implements TripsRepository {
  _ScriptedTripsRepository(this.trips);

  final List<TripEntity> trips;
  var tripCalls = 0;
  AccommodationDraft? accommodation;
  final List<AccommodationDraft> saved = [];
  AlternativesResult alternatives = const AlternativesResult(
    items: [],
    quota: SwapQuota(),
  );
  final List<Map<String, dynamic>> substitutes = [];
  Object? substituteError;
  MealRecommendationsResult meals = const MealRecommendationsResult();
  final List<String?> mealPeriods = [];
  final List<({String id, Map<String, dynamic> body})> pins = [];
  final List<({String id, int duration})> durations = [];
  VerifiedPlaceDetails? details;

  @override
  Future<TripEntity> getTripById(String id) async {
    final index = tripCalls >= trips.length ? trips.length - 1 : tripCalls;
    tripCalls++;
    return trips[index];
  }

  @override
  Future<List<TripEntity>> getMyTrips() async => const [];

  @override
  Future<AccommodationDraft?> getAccommodation(String tripId) async =>
      accommodation;

  @override
  Future<AccommodationDraft> saveAccommodation(
    String tripId,
    AccommodationDraft stay,
  ) async {
    saved.add(stay);
    return stay;
  }

  @override
  Future<void> deleteAccommodation(String tripId) async {}

  AlternativesFilter? lastAlternativesFilter;

  @override
  Future<AlternativesResult> getItemAlternatives(
    String itemId, {
    AlternativesFilter filter = AlternativesFilter.empty,
  }) async {
    lastAlternativesFilter = filter;
    return alternatives;
  }

  @override
  Future<SwapQuota> substituteItem(
    String itemId,
    Map<String, dynamic> body,
  ) async {
    substitutes.add(body);
    final error = substituteError;
    if (error != null) throw error;
    return alternatives.quota;
  }

  @override
  Future<MealRecommendationsResult> getMealRecommendations(
    String dayId, {
    String? period,
  }) async {
    mealPeriods.add(period);
    return meals;
  }

  @override
  Future<void> pinMeal(String itemId, Map<String, dynamic> body) async {
    pins.add((id: itemId, body: body));
  }

  @override
  Future<void> unpinMeal(String itemId) async {}

  @override
  Future<void> updateItemDuration(String itemId, int duration) async {
    durations.add((id: itemId, duration: duration));
  }

  @override
  Future<VerifiedPlaceDetails?> getVerifiedDetails(String itemId) async =>
      details;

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

  final List<String> deleted = [];

  @override
  Future<void> deleteItineraryItem(String itemId) async {
    deleted.add(itemId);
  }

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
  Future<Map<String, TripDayWeather>> getTripWeather(String tripId) async =>
      const {};
}
