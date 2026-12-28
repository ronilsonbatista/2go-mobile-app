/// Daily forecast for one itinerary date.
class TripDayWeather {
  final String icon;
  final double? temperatureMax;

  const TripDayWeather({required this.icon, this.temperatureMax});
}

/// Campos que os endpoints da Fase 3 devolvem.
///
/// Cada fábrica só lê chaves presentes. Corpo de escrita omite nulos.
class SwapQuota {
  final int? allowedSwapsCount;
  final int? usedSwapsCount;
  final int? remainingSwaps;

  const SwapQuota({
    this.allowedSwapsCount,
    this.usedSwapsCount,
    this.remainingSwaps,
  });

  factory SwapQuota.fromJson(Map<String, dynamic> json) {
    return SwapQuota(
      allowedSwapsCount: _readInt(json['allowedSwapsCount']),
      usedSwapsCount: _readInt(json['usedSwapsCount']),
      remainingSwaps: _readInt(json['remainingSwaps']),
    );
  }

  /// Legacy: used/allowed ("Trocas: 1 de 4"). Prefer [availableChangesCounter].
  String? get label {
    if (usedSwapsCount == null || allowedSwapsCount == null) return null;
    return 'Trocas: $usedSwapsCount de $allowedSwapsCount';
  }

  /// Remaining of allowed ("3 de 4") for "Alterações disponíveis".
  String? get availableChangesCounter {
    final allowed = allowedSwapsCount;
    if (allowed == null) return null;
    final remaining = remainingSwaps ??
        (usedSwapsCount == null ? null : (allowed - usedSwapsCount!).clamp(0, allowed));
    if (remaining == null) return null;
    return '$remaining de $allowed';
  }

  int get progressFilledSegments {
    final allowed = allowedSwapsCount ?? 0;
    if (allowed <= 0) return 0;
    final remaining = remainingSwaps ??
        (usedSwapsCount == null ? 0 : (allowed - usedSwapsCount!).clamp(0, allowed));
    return remaining.clamp(0, allowed);
  }

  bool get canSubstitute {
    if (remainingSwaps != null) return remainingSwaps! > 0;
    if (usedSwapsCount != null && allowedSwapsCount != null) {
      return usedSwapsCount! < allowedSwapsCount!;
    }
    return false;
  }

  bool get exhausted {
    if (remainingSwaps != null) return remainingSwaps! <= 0;
    if (usedSwapsCount != null && allowedSwapsCount != null) {
      return usedSwapsCount! >= allowedSwapsCount!;
    }
    return false;
  }
}

/// Facet option from Core `GET …/alternatives` → `facets`.
class AlternativesFacetOption {
  final String value;
  final String label;
  final int? count;

  const AlternativesFacetOption({
    required this.value,
    required this.label,
    this.count,
  });

  factory AlternativesFacetOption.fromJson(Map<String, dynamic> json) {
    return AlternativesFacetOption(
      value: _readText(json['value']) ?? '',
      label: _readText(json['label']) ?? _readText(json['value']) ?? '',
      count: _readInt(json['count']),
    );
  }
}

class AlternativesFacets {
  final List<AlternativesFacetOption> categories;
  final List<AlternativesFacetOption> durations;
  final List<AlternativesFacetOption> locations;

  const AlternativesFacets({
    this.categories = const [],
    this.durations = const [],
    this.locations = const [],
  });

  factory AlternativesFacets.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AlternativesFacets();
    return AlternativesFacets(
      categories: _readFacetList(json['categories']),
      durations: _readFacetList(json['durations']),
      locations: _readFacetList(json['locations']),
    );
  }

  static List<AlternativesFacetOption> _readFacetList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (item) =>
              AlternativesFacetOption.fromJson(Map<String, dynamic>.from(item)),
        )
        .where((item) => item.value.isNotEmpty)
        .toList();
  }
}

/// Query for paid-trip "Filtrar por" → `GET …/alternatives`.
class AlternativesFilter {
  final String? category;
  final String? duration;
  final String? location;
  final bool free;
  final bool paid;
  final bool accessible;
  final bool goodForRainyDays;
  final bool goodForKids;
  final String? q;

  const AlternativesFilter({
    this.category,
    this.duration,
    this.location,
    this.free = false,
    this.paid = false,
    this.accessible = false,
    this.goodForRainyDays = false,
    this.goodForKids = false,
    this.q,
  });

  static const empty = AlternativesFilter();

  bool get isEmpty =>
      (category == null || category!.isEmpty) &&
      (duration == null || duration!.isEmpty) &&
      (location == null || location!.isEmpty) &&
      !free &&
      !paid &&
      !accessible &&
      !goodForRainyDays &&
      !goodForKids &&
      (q == null || q!.trim().isEmpty);

  bool get hasSheetFilters =>
      (category != null && category!.isNotEmpty) ||
      (duration != null && duration!.isNotEmpty) ||
      (location != null && location!.isNotEmpty) ||
      free ||
      paid ||
      accessible ||
      goodForRainyDays ||
      goodForKids;

  AlternativesFilter copyWith({
    String? category,
    String? duration,
    String? location,
    bool? free,
    bool? paid,
    bool? accessible,
    bool? goodForRainyDays,
    bool? goodForKids,
    String? q,
    bool clearCategory = false,
    bool clearDuration = false,
    bool clearLocation = false,
    bool clearQ = false,
  }) {
    return AlternativesFilter(
      category: clearCategory ? null : (category ?? this.category),
      duration: clearDuration ? null : (duration ?? this.duration),
      location: clearLocation ? null : (location ?? this.location),
      free: free ?? this.free,
      paid: paid ?? this.paid,
      accessible: accessible ?? this.accessible,
      goodForRainyDays: goodForRainyDays ?? this.goodForRainyDays,
      goodForKids: goodForKids ?? this.goodForKids,
      q: clearQ ? null : (q ?? this.q),
    );
  }

  /// Query map for Dio. Omits empty / false flags.
  Map<String, dynamic> toQueryParameters() {
    final query = <String, dynamic>{};
    final cat = category?.trim();
    if (cat != null && cat.isNotEmpty) query['category'] = cat;
    final dur = duration?.trim();
    if (dur != null && dur.isNotEmpty) query['duration'] = dur;
    final loc = location?.trim();
    if (loc != null && loc.isNotEmpty) query['location'] = loc;
    if (free) query['free'] = true;
    if (paid) query['paid'] = true;
    if (accessible) query['accessible'] = true;
    if (goodForRainyDays) query['goodForRainyDays'] = true;
    if (goodForKids) query['goodForKids'] = true;
    final search = q?.trim();
    if (search != null && search.isNotEmpty) query['q'] = search;
    return query;
  }
}

class ItemAlternative {
  final String? title;
  final String? description;
  final String? category;
  final String? location;
  final String? providerPlaceId;
  final double? latitude;
  final double? longitude;
  final double? cost;
  final String? currency;
  final int? duration;
  final String? ticketStatus;
  final String? source;
  final double? rating;
  final int? userRatingsTotal;
  final String? googleMapsUri;
  final bool accessible;
  final bool goodForKids;
  final bool goodForRainyDays;
  final String? priceLevelDisplay;
  final String? imageUrl;

  const ItemAlternative({
    this.title,
    this.description,
    this.category,
    this.location,
    this.providerPlaceId,
    this.latitude,
    this.longitude,
    this.cost,
    this.currency,
    this.duration,
    this.ticketStatus,
    this.source,
    this.rating,
    this.userRatingsTotal,
    this.googleMapsUri,
    this.accessible = false,
    this.goodForKids = false,
    this.goodForRainyDays = false,
    this.priceLevelDisplay,
    this.imageUrl,
  });

  factory ItemAlternative.fromJson(Map<String, dynamic> json) {
    return ItemAlternative(
      title: _readText(json['title']),
      description: _readText(json['description']),
      category: _readText(json['category']),
      location: _readText(json['location']),
      providerPlaceId: _readText(json['providerPlaceId']),
      latitude: _readDouble(json['latitude']),
      longitude: _readDouble(json['longitude']),
      cost: _readDouble(json['cost']),
      currency: _readText(json['currency']),
      duration: _readInt(json['duration']),
      ticketStatus: _readText(json['ticketStatus']),
      source: _readText(json['source']),
      rating: _readDouble(json['rating']),
      userRatingsTotal: _readInt(json['userRatingsTotal']),
      googleMapsUri: _readText(json['googleMapsUri']),
      accessible: json['accessible'] == true,
      goodForKids: json['goodForKids'] == true,
      goodForRainyDays: json['goodForRainyDays'] == true,
      priceLevelDisplay: _readText(json['priceLevelDisplay']) ??
          _dollarsFromCost(_readDouble(json['cost'])),
      imageUrl: _readText(json['imageUrl']) ??
          _readText(json['image']) ??
          _readText(json['photoUri']),
    );
  }

  static String? _dollarsFromCost(double? cost) {
    if (cost == null) return null;
    if (cost <= 0) return 'Grátis';
    if (cost < 25) return '\$';
    if (cost < 60) return '\$\$';
    return '\$\$\$';
  }

  /// Corpo de `POST /itinerary-items/:id/substitute`. Nulo sem título.
  Map<String, dynamic>? toSubstituteBody() {
    final safeTitle = title?.trim();
    if (safeTitle == null || safeTitle.isEmpty) return null;
    final body = <String, dynamic>{'title': safeTitle};
    _put(body, 'description', description);
    _put(body, 'category', category);
    _put(body, 'location', location);
    _put(body, 'providerPlaceId', providerPlaceId);
    _put(body, 'latitude', latitude);
    _put(body, 'longitude', longitude);
    _put(body, 'cost', cost);
    _put(body, 'currency', currency);
    _put(body, 'duration', duration);
    _put(body, 'ticketStatus', ticketStatus);
    return body;
  }
}

class AlternativesResult {
  final List<ItemAlternative> items;
  final SwapQuota quota;
  final AlternativesFacets facets;

  const AlternativesResult({
    required this.items,
    required this.quota,
    this.facets = const AlternativesFacets(),
  });

  factory AlternativesResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (item) =>
                    ItemAlternative.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : const <ItemAlternative>[];
    final rawQuota = json['quota'];
    final quota = rawQuota is Map
        ? SwapQuota.fromJson(Map<String, dynamic>.from(rawQuota))
        : const SwapQuota();
    final rawFacets = json['facets'];
    final facets = rawFacets is Map
        ? AlternativesFacets.fromJson(Map<String, dynamic>.from(rawFacets))
        : const AlternativesFacets();
    return AlternativesResult(items: items, quota: quota, facets: facets);
  }
}

class MealRecommendation {
  final String? name;
  final String? cuisineType;
  final String? priceRange;
  final String? priceLevel;
  final String? recommendedDish;
  final String? address;
  final String? providerPlaceId;
  final double? latitude;
  final double? longitude;
  final double? rating;
  final int? userRatingsTotal;
  final String? googleMapsUri;
  final String? source;
  final String? description;
  final String? imageUrl;
  final String? openingHours;

  const MealRecommendation({
    this.name,
    this.cuisineType,
    this.priceRange,
    this.priceLevel,
    this.recommendedDish,
    this.address,
    this.providerPlaceId,
    this.latitude,
    this.longitude,
    this.rating,
    this.userRatingsTotal,
    this.googleMapsUri,
    this.source,
    this.description,
    this.imageUrl,
    this.openingHours,
  });

  factory MealRecommendation.fromJson(Map<String, dynamic> json) {
    return MealRecommendation(
      name: _readText(json['name']),
      cuisineType: _readText(json['cuisineType']),
      priceRange: _readText(json['priceRange']),
      priceLevel: _readRaw(json['priceLevel']),
      recommendedDish: _readText(json['recommendedDish']),
      address: _readText(json['address']),
      providerPlaceId: _readText(json['providerPlaceId']),
      latitude: _readDouble(json['latitude']),
      longitude: _readDouble(json['longitude']),
      rating: _readDouble(json['rating']),
      userRatingsTotal: _readInt(json['userRatingsTotal']),
      googleMapsUri: _readText(json['googleMapsUri']),
      source: _readText(json['source']),
      description: _readText(json['description']),
      imageUrl: _readText(json['imageUrl']) ?? _readText(json['image']),
      openingHours:
          _readText(json['openingHours']) ??
          _readText(json['openingHoursText']),
    );
  }

  /// Corpo de `PATCH /itinerary-items/:id/pin-meal`.
  ///
  /// Não deriva custo de `priceLevel` nem de `priceRange`.
  Map<String, dynamic>? toPinBody() {
    final safeTitle = name?.trim();
    if (safeTitle == null || safeTitle.isEmpty) return null;
    final body = <String, dynamic>{'title': safeTitle};
    _put(body, 'description', description);
    _put(body, 'location', address);
    _put(body, 'providerPlaceId', providerPlaceId);
    _put(body, 'latitude', latitude);
    _put(body, 'longitude', longitude);
    _put(body, 'notes', recommendedDish);
    _put(body, 'googleMapsLink', googleMapsUri);
    _put(body, 'imageUrl', imageUrl);
    _put(body, 'priceRange', priceRange);
    if (rating != null) body['rating'] = rating;
    return body;
  }
}

class MealRecommendationsResult {
  final String? destination;
  final String? period;
  final List<MealRecommendation> recommendations;

  const MealRecommendationsResult({
    this.destination,
    this.period,
    this.recommendations = const [],
  });

  factory MealRecommendationsResult.fromJson(Map<String, dynamic> json) {
    final raw = json['recommendations'];
    final recommendations = raw is List
        ? raw
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (item) => MealRecommendation.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : const <MealRecommendation>[];
    return MealRecommendationsResult(
      destination: _readText(json['destination']),
      period: _readText(json['period']),
      recommendations: recommendations,
    );
  }
}

/// Photo from Core `verifiedDetails.photos` (Core PR #3).
class PlacePhoto {
  final String? name;
  final String? photoUri;
  final int? widthPx;
  final int? heightPx;
  final String? licenseName;
  final List<PlacePhotoAttribution> attributions;

  const PlacePhoto({
    this.name,
    this.photoUri,
    this.widthPx,
    this.heightPx,
    this.licenseName,
    this.attributions = const [],
  });

  factory PlacePhoto.fromJson(Map<String, dynamic> json) {
    return PlacePhoto(
      name: _readText(json['name']),
      photoUri:
          _readText(json['photoUri']) ??
          _readText(json['uri']) ??
          _readText(json['url']),
      widthPx: _readInt(json['widthPx']),
      heightPx: _readInt(json['heightPx']),
      licenseName: _readText(json['licenseName']),
      attributions:
          _readList(json['authorAttributions'], PlacePhotoAttribution.fromJson) ??
          const [],
    );
  }

  bool get hasUri => photoUri != null && photoUri!.trim().isNotEmpty;

  PlacePhotoAttribution? get credit {
    if (attributions.isEmpty && (licenseName == null || licenseName!.isEmpty)) {
      return null;
    }
    final first = attributions.isEmpty ? null : attributions.first;
    return PlacePhotoAttribution(
      displayName: first?.displayName,
      fileUri: first?.fileUri,
      licenseUri: first?.licenseUri,
      licenseName: licenseName ?? first?.licenseName,
    );
  }
}

/// Crédito da foto livre: autor, página do arquivo e licença.
class PlacePhotoAttribution {
  final String? displayName;
  final String? fileUri;
  final String? licenseUri;
  final String? licenseName;

  const PlacePhotoAttribution({
    this.displayName,
    this.fileUri,
    this.licenseUri,
    this.licenseName,
  });

  factory PlacePhotoAttribution.fromJson(Map<String, dynamic> json) {
    return PlacePhotoAttribution(
      displayName: _readText(json['displayName']),
      fileUri: _readText(json['uri']),
      licenseUri: _readText(json['photoUri']) ?? _readText(json['licenseUri']),
      licenseName: _readText(json['licenseName']),
    );
  }

  bool get hasCredit =>
      (displayName != null && displayName!.trim().isNotEmpty) ||
      (licenseName != null && licenseName!.trim().isNotEmpty) ||
      (fileUri != null && fileUri!.trim().isNotEmpty) ||
      (licenseUri != null && licenseUri!.trim().isNotEmpty);
}

/// Review from Core `verifiedDetails.reviews`.
class PlaceReview {
  final String? authorName;
  final String? authorPhotoUri;
  final String? authorUri;
  final double? rating;
  final String? text;
  final String? relativePublishTimeDescription;
  final String? publishTime;

  const PlaceReview({
    this.authorName,
    this.authorPhotoUri,
    this.authorUri,
    this.rating,
    this.text,
    this.relativePublishTimeDescription,
    this.publishTime,
  });

  factory PlaceReview.fromJson(Map<String, dynamic> json) {
    return PlaceReview(
      authorName:
          _readText(json['authorName']) ??
          _readText(json['author']) ??
          _readText(json['name']),
      authorPhotoUri:
          _readText(json['authorPhotoUri']) ??
          _readText(json['authorPhotoUrl']) ??
          _readText(json['profilePhotoUri']),
      authorUri: _readText(json['authorUri']),
      rating: _readDouble(json['rating']),
      text: _readText(json['text']) ?? _readText(json['comment']),
      relativePublishTimeDescription: _readText(
        json['relativePublishTimeDescription'],
      ),
      publishTime: _readText(json['publishTime']),
    );
  }
}

/// Maps-verified place payload from `GET /itinerary-items/:id` → `verifiedDetails`.
/// Aligned with Core Places enrichment (hours, photos, reviews, editorial).
class VerifiedPlaceDetails {
  final String? name;
  final String? formattedAddress;
  final double? rating;
  final int? userRatingsTotal;
  final String? googleMapsUri;
  final String? websiteUri;
  final String? internationalPhoneNumber;
  final String? priceLevel;
  /// UI-ready `$` / `$$` / … from Core `priceLevelDisplay`.
  final String? priceLevelDisplay;
  final List<String>? types;
  final String? primaryType;
  final String? primaryTypeDisplayName;
  final double? latitude;
  final double? longitude;
  final String? openingHoursText;
  final List<String>? weekdayDescriptions;
  final String? editorialSummary;
  final String? cuisineType;
  final List<PlacePhoto>? photos;
  final List<PlaceReview>? reviews;

  const VerifiedPlaceDetails({
    this.name,
    this.formattedAddress,
    this.rating,
    this.userRatingsTotal,
    this.googleMapsUri,
    this.websiteUri,
    this.internationalPhoneNumber,
    this.priceLevel,
    this.priceLevelDisplay,
    this.types,
    this.primaryType,
    this.primaryTypeDisplayName,
    this.latitude,
    this.longitude,
    this.openingHoursText,
    this.weekdayDescriptions,
    this.editorialSummary,
    this.cuisineType,
    this.photos,
    this.reviews,
  });

  factory VerifiedPlaceDetails.fromJson(Map<String, dynamic> json) {
    final rawTypes = json['types'];
    final types = rawTypes is List
        ? rawTypes
              .whereType<String>()
              .map((type) => type.trim())
              .where((type) => type.isNotEmpty)
              .toList()
        : null;

    final weekday = json['weekdayDescriptions'];
    final weekdayDescriptions = weekday is List
        ? weekday
              .whereType<String>()
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : null;

    final photos = _readList(json['photos'], PlacePhoto.fromJson);
    final reviews = _readList(json['reviews'], PlaceReview.fromJson);

    final location = json['location'];
    double? lat = _readDouble(json['latitude']);
    double? lng = _readDouble(json['longitude']);
    if (location is Map) {
      lat ??= _readDouble(location['latitude']) ?? _readDouble(location['lat']);
      lng ??=
          _readDouble(location['longitude']) ?? _readDouble(location['lng']);
    }

    final editorial = json['editorialSummary'];
    final editorialSummary = editorial is String
        ? _readText(editorial)
        : (_readNestedText(editorial, 'text') ??
              _readNestedText(editorial, 'overview'));

    return VerifiedPlaceDetails(
      name: _readText(json['name']),
      formattedAddress: _readText(json['formattedAddress']),
      rating: _readDouble(json['rating']),
      userRatingsTotal: _readInt(json['userRatingsTotal']) ??
          _readInt(json['userRatingCount']),
      googleMapsUri: _readText(json['googleMapsUri']),
      websiteUri: _readText(json['websiteUri']),
      internationalPhoneNumber: _readText(json['internationalPhoneNumber']),
      priceLevel: _readRaw(json['priceLevel']),
      priceLevelDisplay: _readText(json['priceLevelDisplay']),
      types: types == null || types.isEmpty ? null : types,
      primaryType: _readText(json['primaryType']),
      primaryTypeDisplayName: _readText(json['primaryTypeDisplayName']),
      latitude: lat,
      longitude: lng,
      openingHoursText:
          _readText(json['openingHoursText']) ??
          _readOpeningHours(json['regularOpeningHours']) ??
          _readOpeningHours(json['currentOpeningHours']) ??
          _readText(json['openingHours']),
      weekdayDescriptions:
          weekdayDescriptions == null || weekdayDescriptions.isEmpty
          ? null
          : weekdayDescriptions,
      editorialSummary: editorialSummary,
      cuisineType: _readText(json['cuisineType']),
      photos: photos,
      reviews: reviews,
    );
  }

  bool get hasAny =>
      name != null ||
      formattedAddress != null ||
      rating != null ||
      userRatingsTotal != null ||
      googleMapsUri != null ||
      websiteUri != null ||
      internationalPhoneNumber != null ||
      priceLevel != null ||
      priceLevelDisplay != null ||
      (types != null && types!.isNotEmpty) ||
      primaryType != null ||
      primaryTypeDisplayName != null ||
      latitude != null ||
      longitude != null ||
      openingHoursText != null ||
      (weekdayDescriptions != null && weekdayDescriptions!.isNotEmpty) ||
      editorialSummary != null ||
      cuisineType != null ||
      (photos != null && photos!.isNotEmpty) ||
      (reviews != null && reviews!.isNotEmpty);
}

List<T>? _readList<T>(
  dynamic raw,
  T Function(Map<String, dynamic> json) map,
) {
  if (raw is! List) return null;
  final items = <T>[];
  for (final entry in raw) {
    if (entry is Map) {
      items.add(map(Map<String, dynamic>.from(entry)));
    }
  }
  return items.isEmpty ? null : items;
}

String? _readOpeningHours(dynamic raw) {
  if (raw == null) return null;
  if (raw is String) return _readText(raw);
  if (raw is! Map) return null;
  final map = Map<String, dynamic>.from(raw);
  final weekday = map['weekdayDescriptions'] ?? map['weekdayText'];
  if (weekday is List) {
    final today = weekday.whereType<String>().map((e) => e.trim()).where(
      (e) => e.isNotEmpty,
    );
    final joined = today.join(' · ');
    if (joined.isNotEmpty) {
      // Prefer a compact today-style range when the string has ":" hours.
      final compact = RegExp(r'(\d{1,2}:\d{2})\s*[–\-—]\s*(\d{1,2}:\d{2})')
          .firstMatch(joined);
      if (compact != null) {
        return '${compact.group(1)}-${compact.group(2)}';
      }
      return joined;
    }
  }
  return _readText(map['openNowText']) ?? _readText(map['text']);
}

String? _readNestedText(dynamic raw, String key) {
  if (raw is! Map) return null;
  return _readText(raw[key]);
}

class AccommodationDraft {
  final String name;
  final String? address;
  final String? neighborhood;
  final String? zipCode;
  final double? latitude;
  final double? longitude;
  final String? providerPlaceId;
  final String? checkInDateTime;
  final String? checkOutDateTime;
  final String? checkInDate;
  final String? checkInTime;
  final String? checkOutDate;
  final String? checkOutTime;

  const AccommodationDraft({
    required this.name,
    this.address,
    this.neighborhood,
    this.zipCode,
    this.latitude,
    this.longitude,
    this.providerPlaceId,
    this.checkInDateTime,
    this.checkOutDateTime,
    this.checkInDate,
    this.checkInTime,
    this.checkOutDate,
    this.checkOutTime,
  });

  factory AccommodationDraft.fromJson(Map<String, dynamic> json) {
    return AccommodationDraft(
      name: _readText(json['name']) ?? '',
      address: _readText(json['address']),
      neighborhood: _readText(json['neighborhood']),
      zipCode: _readText(json['zipCode']),
      latitude: _readDouble(json['latitude']),
      longitude: _readDouble(json['longitude']),
      providerPlaceId: _readText(json['providerPlaceId']),
      checkInDateTime: _readText(json['checkInDateTime']),
      checkOutDateTime: _readText(json['checkOutDateTime']),
      checkInDate: _readText(json['checkInDate']),
      checkInTime: _readText(json['checkInTime']),
      checkOutDate: _readText(json['checkOutDate']),
      checkOutTime: _readText(json['checkOutTime']),
    );
  }

  /// Reenvia os campos carregados. O upsert do core zera latitude,
  /// longitude e endereço quando o corpo os omite.
  Map<String, dynamic> toJson() {
    final body = <String, dynamic>{'name': name.trim()};
    _put(body, 'address', address);
    _put(body, 'neighborhood', neighborhood);
    _put(body, 'zipCode', zipCode);
    _put(body, 'latitude', latitude);
    _put(body, 'longitude', longitude);
    _put(body, 'providerPlaceId', providerPlaceId);
    _put(body, 'checkInDateTime', checkInDateTime);
    _put(body, 'checkOutDateTime', checkOutDateTime);
    _put(body, 'checkInDate', checkInDate);
    _put(body, 'checkInTime', checkInTime);
    _put(body, 'checkOutDate', checkOutDate);
    _put(body, 'checkOutTime', checkOutTime);
    return body;
  }
}

void _put(Map<String, dynamic> body, String key, Object? value) {
  if (value == null) return;
  if (value is String && value.trim().isEmpty) return;
  body[key] = value is String ? value.trim() : value;
}

String? _readText(dynamic raw) {
  if (raw is! String) return null;
  final value = raw.trim();
  return value.isEmpty ? null : value;
}

String? _readRaw(dynamic raw) {
  if (raw == null) return null;
  if (raw is String) return _readText(raw);
  if (raw is num || raw is bool) return raw.toString();
  return null;
}

double? _readDouble(dynamic raw) {
  if (raw is num) return raw.toDouble();
  return null;
}

int? _readInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return null;
}
