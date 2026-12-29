import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_trips/trips.dart';

void main() {
  group('VerifiedPlaceDetails Core PR #3 fields', () {
    test('parses hours, photos, reviews, editorial, priceLevelDisplay', () {
      final details = VerifiedPlaceDetails.fromJson({
        'name': 'Coliseu',
        'formattedAddress': 'Piazza del Colosseo, 1',
        'rating': 4.8,
        'userRatingsTotal': 1000,
        'priceLevel': 'PRICE_LEVEL_MODERATE',
        'priceLevelDisplay': '\$\$',
        'openingHoursText': '09:00-19:00',
        'editorialSummary': 'O maior anfiteatro do mundo.',
        'primaryType': 'tourist_attraction',
        'primaryTypeDisplayName': 'Ponto turístico',
        'latitude': 41.8902,
        'longitude': 12.4922,
        'photos': [
          {
            'name': 'places/x/photos/y',
            'photoUri': 'https://lh3.googleusercontent.com/photo',
          },
        ],
        'reviews': [
          {
            'rating': 4,
            'text': 'Experiência incrível',
            'authorName': 'Rachel Mendonça',
            'authorPhotoUri': 'https://example.com/a.jpg',
          },
        ],
      });

      expect(details.name, 'Coliseu');
      expect(details.priceLevelDisplay, '\$\$');
      expect(details.openingHoursText, '09:00-19:00');
      expect(details.editorialSummary, 'O maior anfiteatro do mundo.');
      expect(details.primaryTypeDisplayName, 'Ponto turístico');
      expect(details.photos, isNotNull);
      expect(details.photos!.single.photoUri,
          'https://lh3.googleusercontent.com/photo');
      expect(details.reviews!.single.authorName, 'Rachel Mendonça');
      expect(details.reviews!.single.authorPhotoUri,
          'https://example.com/a.jpg');
      expect(details.latitude, 41.8902);
      expect(details.hasAny, isTrue);
    });

    test('parses Commons credit on verified photos', () {
      final details = VerifiedPlaceDetails.fromJson({
        'name': 'Coliseu',
        'photos': [
          {
            'name': 'Colosseo 2020.jpg',
            'photoUri': 'https://core.example/uploads/place-photos/colosseo.jpg',
            'licenseName': 'CC BY-SA 4.0',
            'authorAttributions': [
              {
                'displayName': 'FeaturedPics',
                'uri':
                    'https://commons.wikimedia.org/wiki/File:Colosseo_2020.jpg',
                'photoUri': 'https://creativecommons.org/licenses/by-sa/4.0',
              },
            ],
          },
        ],
      });

      final photo = details.photos!.single;
      expect(photo.licenseName, 'CC BY-SA 4.0');
      expect(photo.attributions.single.displayName, 'FeaturedPics');
      expect(
        photo.attributions.single.fileUri,
        'https://commons.wikimedia.org/wiki/File:Colosseo_2020.jpg',
      );
      expect(
        photo.attributions.single.licenseUri,
        'https://creativecommons.org/licenses/by-sa/4.0',
      );

      final view = PlaceDetailsViewData.merge(verified: details);
      expect(view.photoUrls.single, contains('place-photos/colosseo.jpg'));
      expect(view.photoCredits.single.hasCredit, isTrue);
      expect(view.photoCredits.single.label, contains('FeaturedPics'));
      expect(view.photoCredits.single.label, contains('CC BY-SA 4.0'));
      expect(
        view.photoCredits.single.fileUri,
        'https://commons.wikimedia.org/wiki/File:Colosseo_2020.jpg',
      );
    });
  });

  group('formatPriceLevelDisplay', () {
    test('maps enum and int', () {
      expect(formatPriceLevelDisplay('PRICE_LEVEL_MODERATE'), '\$\$');
      expect(formatPriceLevelDisplay('3'), '\$\$\$');
      expect(formatPriceLevelDisplay('\$\$'), '\$\$');
      expect(formatPriceLevelDisplay('PRICE_LEVEL_FREE'), isNull);
      expect(formatPriceLevelDisplay(null), isNull);
    });
  });

  group('formatDurationHm', () {
    test('formats minutes', () {
      expect(formatDurationHm(50), '0:50');
      expect(formatDurationHm(90), '1:30');
      expect(formatDurationHm(0), '0:00');
    });
  });

  group('PlaceDetailsViewData.merge', () {
    test('prefers verified Maps facts and item editorial description', () {
      const item = ItineraryItemEntity(
        id: 'item-1',
        tripDayId: 'day-1',
        title: 'Coliseu',
        description:
            'O Coliseu, também chamado de Anfiteatro Flaviano, é o maior anfiteatro do mundo.',
        category: ItineraryCategory.touristAttraction,
        location: 'Roma',
        duration: 50,
        timeLabel: '11:05 - 11:50',
        ticketStatus: 'TICKET_REQUIRED',
        externalLink: 'https://tickets.example/coliseu',
        order: 0,
        providerPlaceId: 'ChIJ',
      );
      const verified = VerifiedPlaceDetails(
        name: 'Coliseu Romano',
        rating: 4.8,
        priceLevel: 'PRICE_LEVEL_MODERATE',
        priceLevelDisplay: '\$\$',
        openingHoursText: '09:00-19:00',
        formattedAddress: 'Piazza del Colosseo, 1',
        editorialSummary: 'Fallback editorial',
        websiteUri: 'https://colosseo.it',
        photos: [
          PlacePhoto(photoUri: 'https://lh3.googleusercontent.com/photo'),
        ],
        reviews: [
          PlaceReview(
            authorName: 'Rachel Mendonça',
            rating: 4,
            text: 'Incrível',
          ),
        ],
        latitude: 41.89,
        longitude: 12.49,
      );

      final view = PlaceDetailsViewData.merge(
        item: item,
        verified: verified,
        mode: PlaceDetailsMode.edit,
      );

      expect(view.displayName, 'Coliseu Romano');
      expect(view.description, contains('Anfiteatro Flaviano'));
      expect(view.rating, 4.8);
      expect(view.priceLevelDisplay, '\$\$');
      expect(view.openingHoursText, '09:00-19:00');
      expect(view.address, 'Piazza del Colosseo, 1');
      expect(view.photoUrls.single, contains('googleusercontent'));
      expect(view.reviews.single.authorName, 'Rachel Mendonça');
      expect(view.externalLinkLabel, 'Compra ingresso');
      expect(view.externalLinkUri, 'https://tickets.example/coliseu');
      expect(view.kind, PlaceDetailsKind.attraction);
      expect(view.durationMinutes, 50);
      expect(formatDurationHm(view.durationMinutes), '0:50');
    });

    test('restaurant pick CTA and site oficial', () {
      const item = ItineraryItemEntity(
        id: 'r1',
        tripDayId: 'day-1',
        title: 'Tonnarello',
        description: 'Restaurante em Trastevere.',
        category: ItineraryCategory.restaurant,
        order: 0,
        providerPlaceId: 'ChIJ-rest',
      );
      const verified = VerifiedPlaceDetails(
        name: 'Tonnarello',
        rating: 4.9,
        priceLevelDisplay: '\$\$',
        openingHoursText: '12:00-23:00',
        cuisineType: 'Italiana, Mediterrânea',
        websiteUri: 'https://tonnarello.example',
      );

      final view = PlaceDetailsViewData.merge(
        item: item,
        verified: verified,
        mode: PlaceDetailsMode.pick,
      );

      expect(view.kind, PlaceDetailsKind.restaurant);
      expect(view.selectCtaLabel, 'Selecionar restaurante');
      expect(view.externalLinkLabel, 'Site oficial');
      expect(view.cuisineTags, 'Italiana, Mediterrânea');
    });

    test('ficha usa a URL que o card já mostrou quando o detalhe vem sem foto', () {
      const item = ItineraryItemEntity(
        id: 'campo',
        tripDayId: 'day-1',
        title: 'Campo de\' Fiori',
        category: ItineraryCategory.touristAttraction,
        order: 1,
        imageUrl: 'https://core.example/uploads/place-photos/campo.jpg',
      );
      const verified = VerifiedPlaceDetails(
        name: 'Campo de\' Fiori',
        photos: [],
      );

      final view = PlaceDetailsViewData.merge(
        item: item,
        verified: verified,
        fallbackImageUrl: item.imageUrl,
      );

      expect(view.photoUrls, [item.imageUrl]);
      expect(view.photoCredits, isEmpty);
    });

    test('detalhe de outro lugar não troca nome, endereço nem pino', () {
      const item = ItineraryItemEntity(
        id: 'regoli',
        tripDayId: 'day-1',
        title: 'Pasticceria Regoli',
        description: 'Pasticceria em Roma.',
        category: ItineraryCategory.cafe,
        location: 'Via dello Statuto, 60',
        latitude: 41.89,
        longitude: 12.50,
        order: 1,
      );
      const verified = VerifiedPlaceDetails(
        name: 'Colosseo',
        formattedAddress: 'Piazza del Colosseo, 1',
        editorialSummary: 'Anfiteatro',
        latitude: 41.8902,
        longitude: 12.4922,
      );

      final view = PlaceDetailsViewData.merge(item: item, verified: verified);

      expect(view.displayName, 'Pasticceria Regoli');
      expect(view.address, 'Via dello Statuto, 60');
      expect(view.latitude, 41.89);
      expect(view.description, 'Pasticceria em Roma.');
    });

    test('ficha guardada some quando o item é trocado ou apagado', () {
      PlacePhotoCache.instance.clear();
      addTearDown(PlacePhotoCache.instance.clear);
      const item = ItineraryItemEntity(
        id: 'campo',
        tripDayId: 'day-1',
        title: 'Campo de\' Fiori',
        category: ItineraryCategory.touristAttraction,
        order: 1,
        providerPlaceId: 'campo-1',
        imageUrl: 'https://core.example/uploads/place-photos/campo.jpg',
      );
      PlacePhotoCache.instance.rememberItem(item);
      PlacePhotoCache.instance.rememberVerified(
        item,
        const VerifiedPlaceDetails(
          name: 'Campo de\' Fiori',
          photos: [
            PlacePhoto(
              photoUri: 'https://core.example/uploads/place-photos/campo.jpg',
              licenseName: 'CC BY-SA 4.0',
            ),
          ],
        ),
      );
      expect(PlacePhotoCache.instance.verifiedFor(item), isNotNull);
      expect(
        PlacePhotoCache.instance.creditsFor(item).single.licenseName,
        'CC BY-SA 4.0',
      );

      const swapped = ItineraryItemEntity(
        id: 'campo',
        tripDayId: 'day-1',
        title: 'Panteão',
        category: ItineraryCategory.touristAttraction,
        order: 1,
        providerPlaceId: 'panteao-1',
        imageUrl: 'https://core.example/uploads/place-photos/panteao.jpg',
      );
      PlacePhotoCache.instance.retainTrip([swapped]);
      expect(PlacePhotoCache.instance.verifiedFor(item), isNull);
      expect(PlacePhotoCache.instance.fallbackUrl(item), item.imageUrl);

      PlacePhotoCache.instance.rememberItem(item);
      PlacePhotoCache.instance.forget(item.id);
      expect(PlacePhotoCache.instance.read(item.id), isNull);
    });

    test('detects meal slot without providerPlaceId', () {
      const item = ItineraryItemEntity(
        id: 'm1',
        tripDayId: 'day-1',
        title: 'Almoço',
        category: ItineraryCategory.restaurant,
        duration: 90,
        period: 'Almoço',
        order: 0,
      );

      final view = PlaceDetailsViewData.merge(
        item: item,
        verified: null,
        mode: PlaceDetailsMode.edit,
      );

      expect(view.isMealSlot, isTrue);
      expect(view.kind, PlaceDetailsKind.mealSlot);
    });

    test('aviso do Core no café sem estabelecimento aparece sem trocar o título', () {
      const notice =
          'Este horário é um ponto de refeição no mapa. Ainda não há estabelecimento nem descrição gravados.';
      const item = ItineraryItemEntity(
        id: 'cafe-1',
        tripDayId: 'day-1',
        title: 'Café da manhã',
        description: notice,
        category: ItineraryCategory.cafe,
        order: 0,
        period: 'Manhã',
      );

      final view = PlaceDetailsViewData.merge(
        item: item,
        verified: const VerifiedPlaceDetails(
          name: 'Antico Caffè Greco',
          editorialSummary: 'Café histórico.',
        ),
        mode: PlaceDetailsMode.edit,
      );

      expect(view.isMealSlot, isFalse);
      expect(view.displayName, 'Café da manhã');
      expect(view.description, notice);
    });
  });

  group('PlaceDetailsViewData.fromAccommodation', () {
    const stay = TripAccommodation(
      id: 'stay-1',
      name: 'Hotel Doria',
      address: 'Piazza del Viminale, 14, 00184 Roma, Itália.',
      latitude: 41.8992,
      longitude: 12.4942,
    );

    test('hotel kind keeps name and builds directions uri', () {
      final view = PlaceDetailsViewData.fromAccommodation(
        stay: stay,
        kind: PlaceDetailsKind.hotel,
      );

      expect(view.kind, PlaceDetailsKind.hotel);
      expect(view.isLodgingDetails, isTrue);
      expect(view.displayName, 'Hotel Doria');
      expect(view.address, contains('Piazza del Viminale'));
      expect(view.latitude, 41.8992);
      expect(view.longitude, 12.4942);
      expect(view.mapsUri, contains('destination=41.8992,12.4942'));
    });

    test('endOfDay kind keeps address for address-only card', () {
      final view = PlaceDetailsViewData.fromAccommodation(
        stay: stay,
        kind: PlaceDetailsKind.endOfDay,
      );

      expect(view.kind, PlaceDetailsKind.endOfDay);
      expect(view.isLodgingDetails, isTrue);
      expect(view.displayName, 'Hotel Doria');
      expect(view.address, contains('Piazza del Viminale'));
    });
  });
}
