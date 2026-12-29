import '../../domain/entities/trip_day_entity.dart';
import 'itinerary_item_dto.dart';

class TripDayDto {
  final String id;
  final String tripId;
  final int dayNumber;
  final String? date;
  final String? title;
  final String? description;
  final List<ItineraryItemDto> items;

  const TripDayDto({
    required this.id,
    required this.tripId,
    required this.dayNumber,
    this.date,
    this.title,
    this.description,
    this.items = const [],
  });

  factory TripDayDto.fromJson(Map<String, dynamic> json) {
    return TripDayDto(
      id: json['id'] as String? ?? '',
      tripId: json['tripId'] as String? ?? '',
      dayNumber: _readDayNumber(json['dayNumber']),
      date: json['date']?.toString(),
      title: json['title'] as String?,
      description: json['description'] as String?,
      items: json['items'] is List
          ? [
              for (final item in json['items'] as List)
                if (item is Map)
                  ItineraryItemDto.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tripId': tripId,
      'dayNumber': dayNumber,
      'date': date,
      'title': title,
      'description': description,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }

  TripDayEntity toEntity() {
    return TripDayEntity(
      id: id,
      tripId: tripId,
      dayNumber: dayNumber,
      date: date != null ? DateTime.tryParse(date!) : null,
      title: title,
      description: description,
      items: items.map((e) => e.toEntity()).toList(),
    );
  }
}

int _readDayNumber(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw?.toString() ?? '') ?? 1;
}
