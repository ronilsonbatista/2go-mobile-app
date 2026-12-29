import 'entities/itinerary_item_entity.dart';
import 'entities/trip_accommodation.dart';
import 'paid_trip_controls.dart';
import 'place_photo_cache.dart';

/// Full-screen / modal mode for Detalhes.
enum PlaceDetailsMode {
  /// Pick from search / alternatives → primary CTA selects.
  pick,

  /// Already on the itinerary → duration + substitute / delete.
  edit,
}

/// Visual kind drives cuisine row, ticket vs site link, CTA copy.
enum PlaceDetailsKind {
  restaurant,
  attraction,
  mealSlot,
  /// Paid-trip / timeline lodging with name (Modal hotel).
  hotel,
  /// Fim do dia — same lodging coords, address-only card (Modal end).
  endOfDay,
  other,
}

/// Merged itinerary item + Core `verifiedDetails` for Detalhes UI.
///
/// Ownership (see docs/detalhes-openai-fields-2026-11-19.md):
/// Maps = facts; item.description = editorial; duration from item.
class PlaceDetailsViewData {
  final String? itemId;
  final String displayName;
  final String? description;
  final double? rating;
  final String? priceLevelDisplay;
  final String? cuisineTags;
  final String? openingHoursText;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? websiteUri;
  final String? ticketUri;
  final String? mapsUri;
  final String? ticketStatus;
  final List<String> photoUrls;
  final List<PlacePhotoCredit> photoCredits;
  final List<PlaceReview> reviews;
  final String? timeLabel;
  final String? period;
  final int? durationMinutes;
  final int? recommendedDurationMinutes;
  final ItineraryCategory category;
  final PlaceDetailsKind kind;
  final PlaceDetailsMode mode;
  final String? imageUrl;

  const PlaceDetailsViewData({
    this.itemId,
    required this.displayName,
    this.description,
    this.rating,
    this.priceLevelDisplay,
    this.cuisineTags,
    this.openingHoursText,
    this.address,
    this.latitude,
    this.longitude,
    this.websiteUri,
    this.ticketUri,
    this.mapsUri,
    this.ticketStatus,
    this.photoUrls = const [],
    this.photoCredits = const [],
    this.reviews = const [],
    this.timeLabel,
    this.period,
    this.durationMinutes,
    this.recommendedDurationMinutes,
    this.category = ItineraryCategory.touristAttraction,
    this.kind = PlaceDetailsKind.other,
    this.mode = PlaceDetailsMode.edit,
    this.imageUrl,
  });

  bool get isRestaurantLike =>
      kind == PlaceDetailsKind.restaurant ||
      category == ItineraryCategory.restaurant ||
      category == ItineraryCategory.cafe ||
      category == ItineraryCategory.bar;

  bool get isMealSlot => kind == PlaceDetailsKind.mealSlot;

  bool get isLodgingDetails =>
      kind == PlaceDetailsKind.hotel || kind == PlaceDetailsKind.endOfDay;

  bool get requiresTicket {
    final status = ticketStatus?.trim().toUpperCase();
    return status == 'TICKET_REQUIRED';
  }

  /// "Site oficial" for food; "Compra ingresso" when ticket required.
  String? get externalLinkLabel {
    if (requiresTicket && (ticketUri != null || websiteUri != null)) {
      return 'Compra ingresso';
    }
    if (isRestaurantLike && websiteUri != null) return 'Site oficial';
    if (ticketUri != null || websiteUri != null) {
      return requiresTicket ? 'Compra ingresso' : 'Site oficial';
    }
    return null;
  }

  String? get externalLinkUri => ticketUri ?? websiteUri;

  String get selectCtaLabel {
    if (isRestaurantLike) return 'Selecionar restaurante';
    return 'Selecionar atividade';
  }

  String get substituteCtaLabel {
    if (isRestaurantLike) return 'Substituir restaurante';
    return 'Substituir atração';
  }

  /// Build lodging Detalhes from `Trip.accommodation` (no Places enrich).
  static PlaceDetailsViewData fromAccommodation({
    required TripAccommodation stay,
    required PlaceDetailsKind kind,
  }) {
    assert(
      kind == PlaceDetailsKind.hotel || kind == PlaceDetailsKind.endOfDay,
      'fromAccommodation expects hotel or endOfDay',
    );
    final address = _joinAddressParts([
      stay.address,
      stay.neighborhood,
      stay.zipCode,
    ]);
    final mapsUri = stay.latitude != null && stay.longitude != null
        ? 'https://www.google.com/maps/dir/?api=1'
            '&destination=${stay.latitude},${stay.longitude}'
        : null;
    return PlaceDetailsViewData(
      displayName: _nonEmpty(stay.name) ?? 'Hospedagem',
      address: address,
      latitude: stay.latitude,
      longitude: stay.longitude,
      mapsUri: mapsUri,
      kind: kind,
      mode: PlaceDetailsMode.edit,
    );
  }

  static PlaceDetailsViewData merge({
    ItineraryItemEntity? item,
    VerifiedPlaceDetails? verified,
    PlaceDetailsMode mode = PlaceDetailsMode.edit,
    String? fallbackImageUrl,
    String? cuisineOverride,
  }) {
    final category = item?.category ?? ItineraryCategory.touristAttraction;
    // Busca Places pode devolver outro ponto. A ficha fica no lugar salvo.
    final trusted = _verifiedMatchesItem(item, verified) ? verified : null;
    final kind = _resolveKind(item: item, verified: trusted, category: category);

    final photos = <String>[];
    final credits = <PlacePhotoCredit>[];
    for (final photo in trusted?.photos ?? const <PlacePhoto>[]) {
      final uri = photo.photoUri?.trim();
      if (uri != null && uri.isNotEmpty) {
        photos.add(uri);
        credits.add(PlacePhotoCredit.fromPhoto(photo));
      }
    }
    if (photos.isEmpty) {
      final fallback = (fallbackImageUrl ?? photoUrlForItemSafe(item))?.trim();
      if (fallback != null && fallback.isNotEmpty) photos.add(fallback);
    }
    if (credits.isEmpty && photos.isNotEmpty && item != null) {
      credits.addAll(PlacePhotoCache.instance.creditsFor(item));
    }

    final priceDisplay =
        trusted?.priceLevelDisplay ??
        formatPriceLevelDisplay(trusted?.priceLevel);

    final cuisine =
        cuisineOverride ??
        trusted?.cuisineType ??
        _cuisineFromTypes(trusted?.types) ??
        trusted?.primaryTypeDisplayName;

    final ticketStatus = item?.ticketStatus;
    final external = _nonEmpty(item?.externalLink);
    final website = _nonEmpty(trusted?.websiteUri) ?? external;
    final ticketUri = ticketStatus?.toUpperCase() == 'TICKET_REQUIRED'
        ? external ?? website
        : null;

    return PlaceDetailsViewData(
      itemId: item?.id,
      displayName: _nonEmpty(trusted?.name) ??
          _nonEmpty(item?.title) ??
          'Lugar',
      description: _nonEmpty(item?.description) ??
          _nonEmpty(trusted?.editorialSummary),
      rating: trusted?.rating,
      priceLevelDisplay: priceDisplay,
      cuisineTags: cuisine,
      openingHoursText: trusted?.openingHoursText,
      address: trusted == null
          ? _nonEmpty(item?.location)
          : (_nonEmpty(trusted.formattedAddress) ?? _nonEmpty(item?.location)),
      latitude: trusted == null
          ? item?.latitude
          : (item?.latitude ?? trusted.latitude),
      longitude: trusted == null
          ? item?.longitude
          : (item?.longitude ?? trusted.longitude),
      websiteUri: website,
      ticketUri: ticketUri,
      mapsUri: _nonEmpty(item?.googleMapsLink) ??
          _nonEmpty(trusted?.googleMapsUri),
      ticketStatus: ticketStatus,
      photoUrls: photos,
      photoCredits: credits,
      reviews: trusted?.reviews ?? const [],
      timeLabel: item?.timeLabel,
      period: item?.period,
      durationMinutes: item?.duration,
      recommendedDurationMinutes: item?.duration,
      category: category,
      kind: kind,
      mode: mode,
      imageUrl: photos.isNotEmpty ? photos.first : fallbackImageUrl,
    );
  }

  PlaceDetailsViewData copyWithDuration(int minutes) {
    return PlaceDetailsViewData(
      itemId: itemId,
      displayName: displayName,
      description: description,
      rating: rating,
      priceLevelDisplay: priceLevelDisplay,
      cuisineTags: cuisineTags,
      openingHoursText: openingHoursText,
      address: address,
      latitude: latitude,
      longitude: longitude,
      websiteUri: websiteUri,
      ticketUri: ticketUri,
      mapsUri: mapsUri,
      ticketStatus: ticketStatus,
      photoUrls: photoUrls,
      photoCredits: photoCredits,
      reviews: reviews,
      timeLabel: timeLabel,
      period: period,
      durationMinutes: minutes,
      recommendedDurationMinutes: recommendedDurationMinutes,
      category: category,
      kind: kind,
      mode: mode,
      imageUrl: imageUrl,
    );
  }
}

PlaceDetailsKind _resolveKind({
  ItineraryItemEntity? item,
  VerifiedPlaceDetails? verified,
  required ItineraryCategory category,
}) {
  if (item != null && _isMealSlot(item)) return PlaceDetailsKind.mealSlot;

  final types = verified?.types ?? const [];
  final primary = (verified?.primaryType ?? '').toLowerCase();
  final foodType = types.any((t) {
    final lower = t.toLowerCase();
    return lower.contains('restaurant') ||
        lower.contains('cafe') ||
        lower.contains('bar') ||
        lower.contains('food');
  });

  if (category == ItineraryCategory.restaurant ||
      category == ItineraryCategory.cafe ||
      category == ItineraryCategory.bar ||
      primary.contains('restaurant') ||
      primary.contains('cafe') ||
      primary.contains('bar') ||
      foodType) {
    return PlaceDetailsKind.restaurant;
  }

  if (category == ItineraryCategory.touristAttraction ||
      category == ItineraryCategory.museum ||
      category == ItineraryCategory.park ||
      category == ItineraryCategory.paidActivity ||
      category == ItineraryCategory.freeActivity ||
      primary.contains('tourist') ||
      primary.contains('museum')) {
    return PlaceDetailsKind.attraction;
  }

  return PlaceDetailsKind.other;
}

/// Meal period placeholder without a concrete place (Modal / Modal-1).
bool _isMealSlot(ItineraryItemEntity item) {
  final hasPlace = (item.providerPlaceId?.trim().isNotEmpty ?? false);
  if (hasPlace) return false;
  final title = item.title.trim().toLowerCase();
  const slots = {
    'café da manhã',
    'cafe da manha',
    'almoço',
    'almoco',
    'jantar',
    'lanche',
    'pausa',
  };
  // Aviso do Core fica na descrição. Com esse texto, o horário deixa de ser
  // só um slot vazio e a ficha mostra o que a viagem trouxe.
  if (slots.contains(title)) {
    return item.description == null || item.description!.trim().isEmpty;
  }
  final period = item.period?.trim().toLowerCase() ?? '';
  if ((period == 'almoço' ||
          period == 'almoco' ||
          period == 'jantar' ||
          period == 'manhã' ||
          period == 'manha') &&
      (item.description == null || item.description!.trim().isEmpty) &&
      item.latitude == null) {
    return categoryIsFood(item.category);
  }
  return false;
}

bool categoryIsFood(ItineraryCategory category) {
  return category == ItineraryCategory.restaurant ||
      category == ItineraryCategory.cafe ||
      category == ItineraryCategory.bar;
}

/// Format minutes as `H:MM` for the duration stepper.
String formatDurationHm(int? minutes) {
  final safe = (minutes ?? 0).clamp(0, 24 * 60);
  final h = safe ~/ 60;
  final m = safe % 60;
  return '$h:${m.toString().padLeft(2, '0')}';
}

int? parseDurationHm(String raw) {
  final text = raw.trim();
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(text);
  if (match == null) return null;
  final h = int.tryParse(match.group(1)!);
  final m = int.tryParse(match.group(2)!);
  if (h == null || m == null || m >= 60) return null;
  return h * 60 + m;
}

/// Map Core / Google priceLevel → `$`…`$$$$` when `priceLevelDisplay` absent.
String? formatPriceLevelDisplay(String? raw) {
  if (raw == null) return null;
  final value = raw.trim();
  if (value.isEmpty) return null;
  if (RegExp(r'^\$+$').hasMatch(value)) return value;

  const named = {
    'PRICE_LEVEL_FREE': null,
    'PRICE_LEVEL_INEXPENSIVE': '\$',
    'PRICE_LEVEL_MODERATE': '\$\$',
    'PRICE_LEVEL_EXPENSIVE': '\$\$\$',
    'PRICE_LEVEL_VERY_EXPENSIVE': '\$\$\$\$',
  };
  if (named.containsKey(value)) return named[value];

  final asInt = int.tryParse(value);
  if (asInt != null) {
    if (asInt <= 0) return null;
    return '\$' * asInt.clamp(1, 4);
  }
  return null;
}

String? _cuisineFromTypes(List<String>? types) {
  if (types == null || types.isEmpty) return null;
  final labels = <String>[];
  for (final type in types) {
    final lower = type.toLowerCase();
    if (lower == 'restaurant' ||
        lower == 'food' ||
        lower == 'point_of_interest' ||
        lower == 'establishment') {
      continue;
    }
    if (lower.contains('italian')) {
      labels.add('Italiana');
    } else if (lower.contains('mediterranean')) {
      labels.add('Mediterrânea');
    } else if (lower.contains('pizza')) {
      labels.add('Pizza');
    } else if (lower.contains('seafood')) {
      labels.add('Frutos do mar');
    } else if (lower.contains('cafe') || lower.contains('coffee')) {
      labels.add('Café');
    } else if (lower.contains('bar')) {
      labels.add('Bar');
    }
  }
  if (labels.isEmpty) return null;
  return labels.toSet().join(', ');
}

/// Crédito visível na ficha. Sem autor e sem licença, a linha não aparece.
class PlacePhotoCredit {
  final String? author;
  final String? licenseName;
  final String? fileUri;
  final String? licenseUri;

  const PlacePhotoCredit({
    this.author,
    this.licenseName,
    this.fileUri,
    this.licenseUri,
  });

  factory PlacePhotoCredit.fromPhoto(PlacePhoto photo) {
    final credit = photo.credit;
    return PlacePhotoCredit(
      author: credit?.displayName,
      licenseName: photo.licenseName ?? credit?.licenseName,
      fileUri: credit?.fileUri,
      licenseUri: credit?.licenseUri,
    );
  }

  bool get hasCredit =>
      (author != null && author!.trim().isNotEmpty) ||
      (licenseName != null && licenseName!.trim().isNotEmpty) ||
      (fileUri != null && fileUri!.trim().isNotEmpty) ||
      (licenseUri != null && licenseUri!.trim().isNotEmpty);

  String get label {
    final parts = <String>[
      if (author != null && author!.trim().isNotEmpty) author!.trim(),
      if (licenseName != null && licenseName!.trim().isNotEmpty)
        licenseName!.trim(),
    ];
    if (parts.isEmpty) return 'Crédito da foto';
    return 'Foto: ${parts.join(' · ')}';
  }
}

String? photoUrlForItemSafe(ItineraryItemEntity? item) {
  if (item == null) return null;
  return photoUrlForItem(item);
}

bool _verifiedMatchesItem(
  ItineraryItemEntity? item,
  VerifiedPlaceDetails? verified,
) {
  if (verified == null) return false;
  if (item == null) return true;
  final title = _normalizePlaceName(item.title);
  final name = _normalizePlaceName(verified.name);
  if (title == null || name == null) return true;
  if (title == name) return true;
  // Título genérico de refeição não herda o nome de outro estabelecimento.
  if (_isGenericMealTitle(item.title)) return false;
  if (title.contains(name) || name.contains(title)) return true;
  return false;
}

bool _isGenericMealTitle(String? title) {
  final text = _normalizePlaceName(title);
  if (text == null) return false;
  return text == 'cafe da manha' ||
      text == 'almoco' ||
      text == 'jantar' ||
      text == 'lanche' ||
      text == 'pausa';
}

String? _normalizePlaceName(String? raw) {
  final text = raw?.trim().toLowerCase();
  if (text == null || text.isEmpty) return null;
  return text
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
      .replaceAll('ç', 'c')
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String? _nonEmpty(String? value) {
  final text = value?.trim();
  if (text == null || text.isEmpty) return null;
  return text;
}

String? _joinAddressParts(List<String?> parts) {
  final joined = parts
      .whereType<String>()
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .join(', ');
  return joined.isEmpty ? null : joined;
}
