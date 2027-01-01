import '../../domain/entities/itinerary_item_entity.dart';

class ItineraryItemDto {
  final String id;
  final String tripDayId;
  final String title;
  final String? description;
  final String category;
  final String? location;
  final String? googleMapsLink;
  final double? latitude;
  final double? longitude;
  final String? timeLabel;
  final String? period;
  final int? duration;
  final double? cost;
  final String? currency;
  final String? externalLink;
  final String? notes;
  final int order;
  final String? providerPlaceId;
  final String? placeProvider;
  final bool isEditable;
  final bool isUserModified;
  final int? transitDistanceMeters;
  final int? transitDurationMinutes;
  final String? transitMode;
  final String? ticketStatus;
  final String? imageUrl;

  const ItineraryItemDto({
    required this.id,
    required this.tripDayId,
    required this.title,
    this.description,
    required this.category,
    this.location,
    this.googleMapsLink,
    this.latitude,
    this.longitude,
    this.timeLabel,
    this.period,
    this.duration,
    this.cost,
    this.currency,
    this.externalLink,
    this.notes,
    required this.order,
    this.providerPlaceId,
    this.placeProvider,
    this.isEditable = true,
    this.isUserModified = false,
    this.transitDistanceMeters,
    this.transitDurationMinutes,
    this.transitMode,
    this.ticketStatus,
    this.imageUrl,
  });

  factory ItineraryItemDto.fromJson(Map<String, dynamic> json) {
    return ItineraryItemDto(
      id: json['id'] as String? ?? '',
      tripDayId: json['tripDayId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      category: json['category'] as String? ?? 'TOURIST_ATTRACTION',
      location: json['location'] as String?,
      googleMapsLink: json['googleMapsLink'] as String?,
      latitude: _readCoord(json['latitude']),
      longitude: _readCoord(json['longitude']),
      timeLabel: json['timeLabel'] as String?,
      period: json['period'] as String?,
      duration: json['duration'] as int?,
      cost: (json['cost'] as num?)?.toDouble(),
      currency: json['currency'] as String?,
      externalLink: json['externalLink'] as String?,
      notes: json['notes'] as String?,
      order: json['order'] as int? ?? 0,
      providerPlaceId: json['providerPlaceId'] as String?,
      placeProvider: json['placeProvider'] as String?,
      isEditable: json['isEditable'] as bool? ?? true,
      isUserModified: json['isUserModified'] as bool? ?? false,
      transitDistanceMeters: _readInt(json['transitDistanceMeters']),
      transitDurationMinutes: _readInt(json['transitDurationMinutes']),
      transitMode: _readText(json['transitMode']),
      ticketStatus: _readText(json['ticketStatus']),
      imageUrl: _readText(json['imageUrl']) ?? _photoLink(json['externalLink']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tripDayId': tripDayId,
      'title': title,
      'description': description,
      'category': category,
      'location': location,
      'googleMapsLink': googleMapsLink,
      'latitude': latitude,
      'longitude': longitude,
      'timeLabel': timeLabel,
      'period': period,
      'duration': duration,
      'cost': cost,
      'currency': currency,
      'externalLink': externalLink,
      'notes': notes,
      'order': order,
      'providerPlaceId': providerPlaceId,
      'placeProvider': placeProvider,
      'isEditable': isEditable,
      'isUserModified': isUserModified,
      'transitDistanceMeters': transitDistanceMeters,
      'transitDurationMinutes': transitDurationMinutes,
      'transitMode': transitMode,
      'ticketStatus': ticketStatus,
      'imageUrl': imageUrl,
    };
  }

  ItineraryItemEntity toEntity() {
    return ItineraryItemEntity(
      id: id,
      tripDayId: tripDayId,
      title: title,
      description: description,
      category: _mapCategory(category),
      location: location,
      googleMapsLink: googleMapsLink,
      latitude: latitude,
      longitude: longitude,
      timeLabel: timeLabel,
      period: period,
      duration: duration,
      cost: cost,
      currency: currency,
      externalLink: externalLink,
      notes: notes,
      order: order,
      providerPlaceId: providerPlaceId,
      placeProvider: placeProvider,
      isEditable: isEditable,
      isUserModified: isUserModified,
      transitDistanceMeters: transitDistanceMeters,
      transitDurationMinutes: transitDurationMinutes,
      transitMode: transitMode,
      ticketStatus: ticketStatus,
      imageUrl: imageUrl,
    );
  }

  static ItineraryCategory _mapCategory(String cat) {
    switch (cat.toUpperCase()) {
      case 'MUSEUM':
        return ItineraryCategory.museum;
      case 'RESTAURANT':
        return ItineraryCategory.restaurant;
      case 'CAFE':
        return ItineraryCategory.cafe;
      case 'BAR':
        return ItineraryCategory.bar;
      case 'BEACH':
        return ItineraryCategory.beach;
      case 'PARK':
        return ItineraryCategory.park;
      case 'SHOPPING':
        return ItineraryCategory.shopping;
      case 'EXPERIENCE':
        return ItineraryCategory.experience;
      case 'TRANSPORT':
        return ItineraryCategory.transport;
      case 'EVENT':
        return ItineraryCategory.event;
      case 'NIGHTLIFE':
        return ItineraryCategory.nightlife;
      case 'FREE_ACTIVITY':
        return ItineraryCategory.freeActivity;
      case 'PAID_ACTIVITY':
        return ItineraryCategory.paidActivity;
      case 'TOURIST_ATTRACTION':
      default:
        return ItineraryCategory.touristAttraction;
    }
  }
}

double? _readCoord(dynamic raw) {
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim());
  return null;
}

int? _readInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return null;
}

String? _readText(dynamic raw) {
  if (raw is! String) return null;
  final value = raw.trim();
  return value.isEmpty ? null : value;
}

/// Foto gravada em externalLink quando o item não traz imageUrl.
String? _photoLink(dynamic raw) {
  final value = _readText(raw);
  if (value == null) return null;
  final lower = value.toLowerCase();
  if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
    return null;
  }
  if (lower.contains('place-photos') ||
      lower.contains('/uploads/') ||
      lower.contains('4sqi.net') ||
      lower.contains('wikimedia.org') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.png') ||
      lower.endsWith('.webp')) {
    return value;
  }
  return null;
}
