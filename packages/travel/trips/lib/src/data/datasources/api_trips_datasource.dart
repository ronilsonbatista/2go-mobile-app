import 'package:dio/dio.dart';

import '../../domain/paid_trip_controls.dart';
import '../models/itinerary_item_dto.dart';
import '../models/trip_day_dto.dart';
import '../models/trip_dto.dart';
import 'trips_remote_datasource.dart';

/// Cliente da viagem paga: `GET /trips/:id` e os controles da Fase 3.
class ApiTripsDataSource implements TripsRemoteDataSource {
  ApiTripsDataSource(this._dio);

  final Dio _dio;

  static final UnsupportedError _missingEndpoint = UnsupportedError(
    'Este endpoint não existe no cliente. A aba usa GET /trips/:id e os controles da Fase 3.',
  );

  @override
  Future<TripDto> getTripById(String id) async {
    final response = await _dio.get<dynamic>(
      '/trips/${Uri.encodeComponent(id)}',
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return TripDto.fromJson(data);
    }
    if (data is Map) {
      return TripDto.fromJson(Map<String, dynamic>.from(data));
    }
    throw const FormatException('GET /trips/:id não devolveu um objeto');
  }

  @override
  Future<List<TripDto>> getMyTrips() async {
    final response = await _dio.get<dynamic>('/trips');
    final data = response.data;
    final list = _asTripList(data);
    return list.map(TripDto.fromJson).toList(growable: false);
  }

  List<Map<String, dynamic>> _asTripList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);
    }
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final nested = map['data'] ?? map['items'] ?? map['trips'];
      if (nested is List) {
        return nested
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(growable: false);
      }
      if (nested is Map) {
        final inner = Map<String, dynamic>.from(nested);
        final items = inner['items'] ?? inner['trips'];
        if (items is List) {
          return items
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList(growable: false);
        }
      }
    }
    throw const FormatException('GET /trips não devolveu uma lista');
  }

  @override
  Future<TripDto> createTrip(Map<String, dynamic> body) =>
      Future<TripDto>.error(_missingEndpoint);

  @override
  Future<TripDto> updateTrip(String id, Map<String, dynamic> body) =>
      Future<TripDto>.error(_missingEndpoint);

  @override
  Future<void> deleteTrip(String id) => Future<void>.error(_missingEndpoint);

  @override
  Future<TripDayDto> addTripDay(String tripId, Map<String, dynamic> body) =>
      Future<TripDayDto>.error(_missingEndpoint);

  @override
  Future<ItineraryItemDto> addItineraryItem(
    String dayId,
    Map<String, dynamic> body,
  ) async {
    final response = await _dio.post<dynamic>(
      '/trip-days/${_id(dayId)}/items',
      data: body,
    );
    return ItineraryItemDto.fromJson(
      _asMap(response.data, 'POST /trip-days/:id/items'),
    );
  }

  @override
  Future<ItineraryItemDto> updateItineraryItem(
    String id,
    Map<String, dynamic> body,
  ) => Future<ItineraryItemDto>.error(_missingEndpoint);

  @override
  Future<void> deleteItineraryItem(String id) async {
    await _dio.delete<dynamic>('/itinerary-items/${_id(id)}');
  }

  @override
  Future<void> reorderItineraryItem(String id, int newOrder) async {
    await _dio.patch<dynamic>(
      '/itinerary-items/${_id(id)}/reorder',
      data: <String, dynamic>{'order': newOrder},
    );
  }

  @override
  Future<TripDto> generateAiItinerary(
    String tripId,
    Map<String, dynamic> preferences,
  ) => Future<TripDto>.error(_missingEndpoint);

  @override
  Future<AccommodationDraft?> getAccommodation(String tripId) async {
    final response = await _dio.get<dynamic>(_accommodationPath(tripId));
    final data = response.data;
    if (data == null) return null;
    return AccommodationDraft.fromJson(
      _asMap(data, 'GET /trips/:id/accommodation'),
    );
  }

  @override
  Future<AccommodationDraft> saveAccommodation(
    String tripId,
    AccommodationDraft stay,
  ) async {
    final response = await _dio.post<dynamic>(
      _accommodationPath(tripId),
      data: stay.toJson(),
    );
    return AccommodationDraft.fromJson(
      _asMap(response.data, 'POST /trips/:id/accommodation'),
    );
  }

  @override
  Future<void> deleteAccommodation(String tripId) async {
    await _dio.delete<dynamic>(_accommodationPath(tripId));
  }

  @override
  Future<AlternativesResult> getItemAlternatives(
    String itemId, {
    AlternativesFilter filter = AlternativesFilter.empty,
  }) async {
    final query = filter.toQueryParameters();
    final response = await _dio.get<dynamic>(
      '/itinerary-items/${_id(itemId)}/alternatives',
      queryParameters: query.isEmpty ? null : query,
    );
    return AlternativesResult.fromJson(
      _asMap(response.data, 'GET /itinerary-items/:id/alternatives'),
    );
  }

  @override
  Future<SwapQuota> substituteItem(
    String itemId,
    Map<String, dynamic> body,
  ) async {
    final response = await _dio.post<dynamic>(
      '/itinerary-items/${_id(itemId)}/substitute',
      data: body,
    );
    final data = _asMap(response.data, 'POST /itinerary-items/:id/substitute');
    final quota = data['quota'];
    if (quota is Map) {
      return SwapQuota.fromJson(Map<String, dynamic>.from(quota));
    }
    return const SwapQuota();
  }

  @override
  Future<Map<String, TripDayWeather>> getTripWeather(String tripId) async {
    final response = await _dio.get<dynamic>(
      '/trips/${_id(tripId)}/weather',
    );
    final data = response.data;
    final map = data is Map
        ? Map<String, dynamic>.from(data)
        : <String, dynamic>{};
    final nested = map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : map;
    final days = nested['days'];
    final out = <String, TripDayWeather>{};
    if (days is List) {
      for (final day in days) {
        if (day is! Map) continue;
        final date = _weatherDateKey(day['date']?.toString());
        final icon = day['icon']?.toString();
        if (date == null || icon == null || icon.isEmpty) continue;
        final temp = day['temperatureMax'];
        out[date] = TripDayWeather(
          icon: icon,
          temperatureMax: temp is num
              ? temp.toDouble()
              : double.tryParse(temp?.toString() ?? ''),
        );
      }
    }
    return out;
  }

  String? _weatherDateKey(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.length < 10) return null;
    return text.substring(0, 10);
  }

  @override
  Future<MealRecommendationsResult> getMealRecommendations(
    String dayId, {
    String? period,
  }) async {
    final query = period?.trim();
    final response = await _dio.get<dynamic>(
      '/trip-days/${_id(dayId)}/meal-recommendations',
      queryParameters: query == null || query.isEmpty
          ? null
          : <String, dynamic>{'period': query},
    );
    return MealRecommendationsResult.fromJson(
      _asMap(response.data, 'GET /trip-days/:id/meal-recommendations'),
    );
  }

  @override
  Future<void> pinMeal(String itemId, Map<String, dynamic> body) async {
    await _dio.patch<dynamic>(
      '/itinerary-items/${_id(itemId)}/pin-meal',
      data: body,
    );
  }

  @override
  Future<void> unpinMeal(String itemId) async {
    await _dio.patch<dynamic>(
      '/itinerary-items/${_id(itemId)}/unpin-meal',
    );
  }

  @override
  Future<void> updateItemDuration(String itemId, int duration) async {
    await _dio.patch<dynamic>(
      '/itinerary-items/${_id(itemId)}',
      data: <String, dynamic>{'duration': duration},
    );
  }

  @override
  Future<VerifiedPlaceDetails?> getVerifiedDetails(String itemId) async {
    final response = await _dio.get<dynamic>('/itinerary-items/${_id(itemId)}');
    final data = _asMap(response.data, 'GET /itinerary-items/:id');
    final verified = data.containsKey('verifiedDetails')
        ? _verifiedFrom(data['verifiedDetails'])
        : null;
    final knownImage = _text(data['imageUrl']) ?? _imageLink(data['externalLink']);
    if (_detailsComplete(verified) && _detailsMatchItem(data, verified)) {
      return knownImage == null ? verified : _withKnownPhoto(verified, knownImage);
    }
    // Horário sem estabelecimento: a ficha fica no título salvo e no aviso
    // da viagem. Não busca outro café para inventar um nome.
    if (_genericMealWithoutPlace(data)) {
      final kept = _detailsMatchItem(data, verified) ? verified : null;
      if (knownImage != null) return _withKnownPhoto(kept, knownImage);
      return kept;
    }
    try {
      final resolved = await _resolvePlaceDetails(data);
      if (resolved != null) {
        if (knownImage != null &&
            (resolved.photos == null || resolved.photos!.isEmpty)) {
          return _withKnownPhoto(resolved, knownImage);
        }
        return resolved;
      }
    } catch (_) {
      // Keep the itinerary payload when Places lookup is unavailable.
    }
    if (knownImage != null) return _withKnownPhoto(verified, knownImage);
    return verified;
  }

  VerifiedPlaceDetails _withKnownPhoto(
    VerifiedPlaceDetails? verified,
    String imageUrl,
  ) {
    final photos = verified?.photos ?? const <PlacePhoto>[];
    if (photos.any((photo) => photo.hasUri)) {
      return verified!;
    }
    return VerifiedPlaceDetails(
      name: verified?.name,
      formattedAddress: verified?.formattedAddress,
      rating: verified?.rating,
      userRatingsTotal: verified?.userRatingsTotal,
      googleMapsUri: verified?.googleMapsUri,
      websiteUri: verified?.websiteUri,
      internationalPhoneNumber: verified?.internationalPhoneNumber,
      priceLevel: verified?.priceLevel,
      priceLevelDisplay: verified?.priceLevelDisplay,
      types: verified?.types,
      primaryType: verified?.primaryType,
      primaryTypeDisplayName: verified?.primaryTypeDisplayName,
      latitude: verified?.latitude,
      longitude: verified?.longitude,
      openingHoursText: verified?.openingHoursText,
      weekdayDescriptions: verified?.weekdayDescriptions,
      editorialSummary: verified?.editorialSummary,
      cuisineType: verified?.cuisineType,
      photos: [PlacePhoto(photoUri: imageUrl)],
      reviews: verified?.reviews,
    );
  }

  String? _imageLink(dynamic value) {
    final text = _text(value);
    if (text == null) return null;
    final lower = text.toLowerCase();
    if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
      return null;
    }
    if (lower.contains('place-photos') ||
        lower.contains('/uploads/') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp')) {
      return text;
    }
    return null;
  }

  VerifiedPlaceDetails? _verifiedFrom(dynamic raw) {
    if (raw is! Map) return null;
    return VerifiedPlaceDetails.fromJson(Map<String, dynamic>.from(raw));
  }

  bool _detailsComplete(VerifiedPlaceDetails? details) {
    if (details == null) return false;
    final hasPhoto = (details.photos ?? const <PlacePhoto>[]).any(
      (photo) => photo.hasUri,
    );
    return hasPhoto && details.latitude != null && details.longitude != null;
  }

  Future<VerifiedPlaceDetails?> _resolvePlaceDetails(
    Map<String, dynamic> item,
  ) async {
    var placeId = _text(item['providerPlaceId']);
    if (placeId == null) {
      final query = [
        _text(item['title']),
        _text(item['location']),
      ].whereType<String>().join(', ');
      if (query.isEmpty) return null;
      placeId = await _searchPlaceId(query, expectedName: _text(item['title']));
    }
    if (placeId == null || placeId.isEmpty) return null;
    final response = await _dio.get<dynamic>('/places/${_id(placeId)}');
    final payload = _unwrap(response.data);
    if (payload is! Map) return null;
    final details = VerifiedPlaceDetails.fromJson(
      Map<String, dynamic>.from(payload),
    );
    if (!_detailsMatchItem(item, details)) return null;
    if (!_detailsComplete(details) &&
        details.latitude == null &&
        (details.photos == null || details.photos!.isEmpty)) {
      return null;
    }
    return details;
  }

  Future<String?> _searchPlaceId(String query, {String? expectedName}) async {
    final response = await _dio.get<dynamic>(
      '/places/search',
      queryParameters: {'query': query},
    );
    for (final hit in _searchHits(response.data)) {
      final id = _text(hit['providerPlaceId']);
      if (id == null) continue;
      final name = _text(hit['name']) ?? _text(hit['displayName']);
      if (expectedName != null &&
          (name == null || !_nameFits(expectedName, name))) {
        continue;
      }
      return id;
    }
    return null;
  }

  bool _detailsMatchItem(
    Map<String, dynamic> item,
    VerifiedPlaceDetails? details,
  ) {
    final title = _text(item['title']);
    final name = details?.name?.trim();
    if (title == null || name == null || name.isEmpty) return true;
    if (_isGenericMealTitle(title)) {
      return _normalizeName(title) == _normalizeName(name);
    }
    return _nameFits(title, name);
  }

  bool _genericMealWithoutPlace(Map<String, dynamic> item) {
    return _isMealSlotTitle(_text(item['title'])) &&
        _text(item['providerPlaceId']) == null;
  }

  bool _isGenericMealTitle(String? title) => _isMealSlotTitle(title);

  bool _isMealSlotTitle(String? title) {
    final text = _normalizeName(title);
    return text == 'cafe da manha' ||
        text == 'almoco' ||
        text == 'jantar' ||
        text == 'lanche' ||
        text == 'pausa';
  }

  String _normalizeName(String? raw) {
    return (raw ?? '')
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('â', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c');
  }

  bool _nameFits(String expected, String actual) {
    final left = expected.trim().toLowerCase();
    final right = actual.trim().toLowerCase();
    if (left.isEmpty || right.isEmpty) return false;
    return left == right || left.contains(right) || right.contains(left);
  }

  List<Map<String, dynamic>> _searchHits(dynamic payload) {
    final unwrapped = _unwrap(payload);
    final raw = unwrapped is Map
        ? (unwrapped['items'] ?? unwrapped['results'] ?? unwrapped['data'])
        : unwrapped;
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  dynamic _unwrap(dynamic payload) {
    if (payload is Map && payload['data'] != null) return payload['data'];
    return payload;
  }

  String? _text(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  String _accommodationPath(String tripId) =>
      '/trips/${_id(tripId)}/accommodation';

  String _id(String id) => Uri.encodeComponent(id);
}

Map<String, dynamic> _asMap(dynamic data, String path) {
  if (data is Map<String, dynamic>) return data;
  if (data is Map) return Map<String, dynamic>.from(data);
  throw FormatException('$path não devolveu um objeto');
}
