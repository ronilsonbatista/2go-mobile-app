import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../domain/entities/itinerary_item_entity.dart';
import '../../domain/entities/trip_accommodation.dart';
import '../../domain/entities/trip_day_entity.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/place_details_view_data.dart';
import '../insert/insert_activity_page.dart';
import '../place_details/lodging_details_sheet.dart';
import '../place_details/place_details_sheet.dart';
import 'accommodation/add_accommodation_flow.dart';
import 'meal_timeline_cards.dart';
import 'trip_control_sheets.dart';

/// Roteiro devolvido por `GET /trips/:id`.
///
/// Dia 2+ sem itens é paywall. Dia 1 vazio não é erro.
class TripItineraryView extends StatelessWidget {
  final TripEntity trip;
  final ValueChanged<Uri>? onOpenUrl;
  final TripControls? controls;
  final VoidCallback? onShare;

  const TripItineraryView({
    super.key,
    required this.trip,
    this.onOpenUrl,
    this.controls,
    this.onShare,
  });

  static const paywallMessage =
      'Desbloqueie o acesso completo para visualizar as atividades deste dia.';

  static String formatDateTime(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}';
  }

  static String? swapsLabel({int? used, int? allowed}) {
    if (used == null && allowed == null) return null;
    if (used != null && allowed != null) return 'Trocas: $used de $allowed';
    if (used != null) return 'Trocas usadas: $used';
    return 'Trocas permitidas: $allowed';
  }

  static String? ticketStatusLabel(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    switch (value.toUpperCase()) {
      case 'FREE':
        return 'Gratuito';
      case 'TICKET_REQUIRED':
        return 'Ingresso necessário';
      case 'UNKNOWN':
        return 'Ingresso não informado';
      default:
        return value;
    }
  }

  static String? transitLabel({int? meters, int? minutes, String? mode}) {
    if (meters == null && minutes == null) return null;
    final parts = <String>[];
    if (meters != null) parts.add(_distanceLabel(meters));
    if (minutes != null) parts.add('$minutes min');
    final modeLabel = _transitModeLabel(mode);
    if (modeLabel != null) parts.add(modeLabel);
    return parts.join(' · ');
  }

  static String? mapUrl(ItineraryItemEntity item) {
    final link = item.googleMapsLink?.trim();
    if (link != null && link.isNotEmpty) return link;
    if (item.latitude == null || item.longitude == null) return null;
    return 'https://www.google.com/maps/search/?api=1&query=${item.latitude},${item.longitude}';
  }

  @override
  Widget build(BuildContext context) {
    final days = [...trip.days]
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));
    final swaps = swapsLabel(
      used: trip.usedSwapsCount,
      allowed: trip.allowedSwapsCount,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(TwoGoSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trip.title,
            style: TwoGoTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: TwoGoSpacing.xs),
          Text(
            trip.destination,
            style: TwoGoTypography.bodyMedium.copyWith(
              color: TwoGoColors.contentSecondary,
            ),
          ),
          if (onShare != null) ...[
            const SizedBox(height: TwoGoSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onShare,
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: const Text('Compartilhar'),
              ),
            ),
          ],
          if (trip.arrivalDateTime != null)
            _line('Chegada: ${formatDateTime(trip.arrivalDateTime!)}'),
          if (trip.departureDateTime != null)
            _line('Partida: ${formatDateTime(trip.departureDateTime!)}'),
          if (swaps != null) _line(swaps),
          if (trip.accommodation != null) ...[
            const SizedBox(height: TwoGoSpacing.md),
            _buildAccommodation(context, trip.accommodation!),
          ],
          if (controls != null) ...[
            const SizedBox(height: TwoGoSpacing.sm),
            if (trip.accommodation == null)
              TextButton(
                onPressed: () => _openAddOrEditAccommodation(context, trip),
                child: const Text('Cadastrar hospedagem'),
              )
            else
              Wrap(
                spacing: TwoGoSpacing.xs,
                children: [
                  TextButton(
                    onPressed: () => _openAddOrEditAccommodation(context, trip),
                    child: const Text('Editar hospedagem'),
                  ),
                  TextButton(
                    onPressed: () => confirmDeleteAccommodation(
                      context,
                      controls: controls!,
                      tripId: trip.id,
                    ),
                    child: const Text('Remover hospedagem'),
                  ),
                ],
              ),
          ],
          const SizedBox(height: TwoGoSpacing.lg),
          ...days.map((day) => _buildDay(context, day)),
        ],
      ),
    );
  }

  Future<void> _openAddOrEditAccommodation(
    BuildContext context,
    TripEntity trip,
  ) async {
    final c = controls;
    if (c == null) return;
    if (c.canSearchHotels) {
      await showAddAccommodationFlow(
        context,
        controls: c,
        tripId: trip.id,
        searchHotels: c.searchHotels!,
        getPlaceDetails: c.getPlaceDetails!,
        trip: trip,
      );
      return;
    }
    await showAccommodationSheet(
      context,
      controls: c,
      tripId: trip.id,
    );
  }

  Widget _buildDay(BuildContext context, TripDayEntity day) {
    // Owned paid trips unlock every day; emptiness alone is not a paywall.
    final locked = !trip.isPremium && day.dayNumber > 1 && day.items.isEmpty;
    final items = [...day.items]..sort((a, b) => a.order.compareTo(b.order));
    final dateLabel = _dateLabel(day.date);

    return Padding(
      padding: const EdgeInsets.only(bottom: TwoGoSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            day.title?.trim().isNotEmpty == true
                ? day.title!
                : 'Dia ${day.dayNumber}',
            style: TwoGoTypography.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (dateLabel != null) ...[
            const SizedBox(height: TwoGoSpacing.xs),
            Text(
              dateLabel,
              style: TwoGoTypography.bodySmall.copyWith(
                color: TwoGoColors.contentSecondary,
              ),
            ),
          ],
          const SizedBox(height: TwoGoSpacing.sm),
          if (controls != null && !locked) ...[
            _DayEditActions(
              onReorder: () => _toast(
                context,
                'Arraste as atividades pelo menu em breve. Use Substituir por agora.',
              ),
              onInsert: () => InsertActivityPage.open(
                context,
                controls: controls!,
                dayId: day.id,
                nextOrder: items.isEmpty
                    ? 1
                    : items.map((i) => i.order).reduce((a, b) => a > b ? a : b) +
                        1,
                destinationHint: trip.destination,
              ),
            ),
            const SizedBox(height: TwoGoSpacing.sm),
          ],
          if (locked)
            TwoGoCard(
              child: Text(
                paywallMessage,
                style: TwoGoTypography.bodyMedium.copyWith(
                  color: TwoGoColors.contentSecondary,
                ),
              ),
            )
          else if (items.isEmpty)
            Text(
              'Nenhuma atividade neste dia.',
              style: TwoGoTypography.bodyMedium.copyWith(
                color: TwoGoColors.contentSecondary,
              ),
            )
          else ...[
            ...items.map((item) => _buildItem(context, item)),
            if (trip.accommodation != null)
              _buildEndOfDayLodging(context, trip.accommodation!),
          ],
        ],
      ),
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildAccommodation(BuildContext context, TripAccommodation stay) {
    final checkIn = _stayMoment(
      stay.checkInDateTime,
      stay.checkInDate,
      stay.checkInTime,
    );
    final checkOut = _stayMoment(
      stay.checkOutDateTime,
      stay.checkOutDate,
      stay.checkOutTime,
    );
    final place = [
      stay.address,
      stay.neighborhood,
      stay.zipCode,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
    final mapLink = stay.latitude != null && stay.longitude != null
        ? 'https://www.google.com/maps/search/?api=1&query=${stay.latitude},${stay.longitude}'
        : null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('lodging-hotel-card'),
        onTap: () => _openLodgingDetails(
          context,
          stay: stay,
          kind: PlaceDetailsKind.hotel,
        ),
        borderRadius: BorderRadius.circular(TwoGoRadius.medium),
        child: TwoGoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hospedagem',
                style: TwoGoTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_filled(stay.name)) _line(stay.name!),
              if (place.isNotEmpty) _line(place),
              if (checkIn != null) _line('Check-in: $checkIn'),
              if (checkOut != null) _line('Check-out: $checkOut'),
              if (mapLink != null) ...[
                const SizedBox(height: TwoGoSpacing.xs),
                _mapLink(mapLink),
              ],
              const SizedBox(height: TwoGoSpacing.xs),
              Text(
                'Ver detalhes',
                style: TwoGoTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: TwoGoColors.contentSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEndOfDayLodging(
    BuildContext context,
    TripAccommodation stay,
  ) {
    final place = [
      stay.address,
      stay.neighborhood,
      stay.zipCode,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
    final label = place.isNotEmpty
        ? place
        : (_filled(stay.name) ? stay.name! : 'Retorno à hospedagem');

    return Padding(
      padding: const EdgeInsets.only(top: TwoGoSpacing.sm),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('lodging-end-of-day'),
          onTap: () => _openLodgingDetails(
            context,
            stay: stay,
            kind: PlaceDetailsKind.endOfDay,
          ),
          borderRadius: BorderRadius.circular(TwoGoRadius.medium),
          child: TwoGoCard(
            child: Row(
              children: [
                const Icon(
                  Icons.home_outlined,
                  size: 20,
                  color: TwoGoColors.contentSecondary,
                ),
                const SizedBox(width: TwoGoSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fim do dia',
                        style: TwoGoTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: TwoGoSpacing.xxs),
                      Text(
                        label,
                        style: TwoGoTypography.bodySmall.copyWith(
                          color: TwoGoColors.contentSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: TwoGoColors.contentSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openLodgingDetails(
    BuildContext context, {
    required TripAccommodation stay,
    required PlaceDetailsKind kind,
  }) async {
    await showLodgingDetailsFlow(
      context,
      stay: stay,
      kind: kind,
      onOpenUrl: onOpenUrl,
      onChangeLodging: controls == null
          ? null
          : () => _openAddOrEditAccommodation(context, trip),
    );
  }

  Widget _buildItem(BuildContext context, ItineraryItemEntity item) {
    final mapLink = mapUrl(item);
    final transit = transitLabel(
      meters: item.transitDistanceMeters,
      minutes: item.transitDurationMinutes,
      mode: item.transitMode,
    );
    final ticket = ticketStatusLabel(item.ticketStatus);
    if (isMealItineraryItem(item)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: TwoGoSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (transit != null) ...[
              Text(
                transit,
                style: TwoGoTypography.labelSmall.copyWith(
                  color: TwoGoColors.contentSecondary,
                ),
              ),
              const SizedBox(height: TwoGoSpacing.xs),
            ],
            MealTimelineCard.fromItineraryItem(
              item,
              onRecommendationsTap: controls == null
                  ? null
                  : () => showMealRecommendationsSheet(
                      context,
                      controls: controls!,
                      dayId: item.tripDayId,
                      items: [item],
                      initialPeriod: '${item.period ?? ''} ${item.title}',
                    ),
              onTap: controls == null
                  ? null
                  : () => showPlaceDetailsFlow(
                      context,
                      item: item,
                      controls: controls!,
                      onOpenUrl: onOpenUrl,
                    ),
              onMenuTap: controls == null
                  ? null
                  : () => showPlaceDetailsFlow(
                      context,
                      item: item,
                      controls: controls!,
                      onOpenUrl: onOpenUrl,
                    ),
            ),
          ],
        ),
      );
    }
    final card = TwoGoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            style: TwoGoTypography.titleSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_filled(item.timeLabel)) _line(item.timeLabel!),
          if (item.duration != null) _line('${item.duration} min'),
          if (item.cost != null && _filled(item.currency))
            _line('${item.currency} ${item.cost}'),
          if (_filled(item.notes)) _line(item.notes!),
          if (ticket != null) _line(ticket),
          if (mapLink != null) ...[
            const SizedBox(height: TwoGoSpacing.xs),
            _mapLink(mapLink),
          ],
          if (controls != null)
            Wrap(
              spacing: TwoGoSpacing.xs,
              children: [
                TextButton(
                  onPressed: () => showItemSubstitute(
                    context,
                    controls: controls!,
                    item: item,
                    destinationHint: trip.destination,
                  ),
                  child: const Text('Substituir'),
                ),
                TextButton(
                  onPressed: () => showDurationEditor(
                    context,
                    controls: controls!,
                    itemId: item.id,
                    currentDuration: item.duration,
                  ),
                  child: const Text('Duração'),
                ),
                TextButton(
                  onPressed: () => showPlaceDetailsFlow(
                    context,
                    item: item,
                    controls: controls!,
                    onOpenUrl: onOpenUrl,
                  ),
                  child: const Text('Detalhes'),
                ),
              ],
            ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: TwoGoSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (transit != null) ...[
            Text(
              transit,
              style: TwoGoTypography.labelSmall.copyWith(
                color: TwoGoColors.contentSecondary,
              ),
            ),
            const SizedBox(height: TwoGoSpacing.xs),
          ],
          if (controls == null)
            card
          else
            _SwipeDeleteItem(
              itemId: item.id,
              onDelete: () => _deleteItem(context, item),
              child: card,
            ),
        ],
      ),
    );
  }

  Future<void> _deleteItem(
    BuildContext context,
    ItineraryItemEntity item,
  ) async {
    final c = controls;
    if (c == null) return;
    try {
      await c.repository.deleteItineraryItem(item.id);
      await c.reloadTrip();
    } catch (error) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(apiErrorMessage(error)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );
    }
  }

  Widget _line(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: TwoGoSpacing.xs),
      child: Text(text, style: TwoGoTypography.bodySmall),
    );
  }

  Widget _mapLink(String url) {
    final uri = Uri.tryParse(url);
    final canOpen = uri != null && onOpenUrl != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (canOpen)
          TextButton(
            onPressed: () => onOpenUrl!(uri),
            child: const Text('Ver no mapa'),
          )
        else
          Text(
            'Ver no mapa',
            style: TwoGoTypography.labelSmall.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        SelectableText(url, style: TwoGoTypography.labelSmall),
      ],
    );
  }

  bool _filled(String? value) => value != null && value.trim().isNotEmpty;

  String? _stayMoment(DateTime? dateTime, DateTime? date, String? time) {
    if (dateTime != null) return formatDateTime(dateTime);
    final clock = time?.trim();
    if (date == null && (clock == null || clock.isEmpty)) return null;
    final day = date == null ? null : formatDateTime(date).split(' ').first;
    if (day != null && clock != null && clock.isNotEmpty) return '$day $clock';
    return day ?? clock;
  }

  static String _distanceLabel(int meters) {
    if (meters < 1000) return '$meters m';
    final km = meters / 1000;
    final digits = km >= 10 ? 0 : 1;
    return '${km.toStringAsFixed(digits)} km';
  }

  static String? _transitModeLabel(String? mode) {
    final value = mode?.trim();
    if (value == null || value.isEmpty) return null;
    switch (value.toUpperCase()) {
      case 'WALKING':
        return 'a pé';
      case 'DRIVING':
        return 'de carro';
      case 'TRANSIT':
        return 'transporte';
      case 'BICYCLING':
        return 'de bicicleta';
      default:
        return value;
    }
  }

  String? _dateLabel(DateTime? date) {
    if (date == null) return null;
    final iso = date.toIso8601String();
    return iso.split('T').first;
  }
}
class _DayEditActions extends StatelessWidget {
  final VoidCallback onReorder;
  final VoidCallback onInsert;

  const _DayEditActions({
    required this.onReorder,
    required this.onInsert,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onReorder,
            icon: const Icon(Icons.sync_rounded, size: 18),
            label: const Text('Reorganizar roteiro'),
            style: OutlinedButton.styleFrom(
              foregroundColor: TwoGoColors.contentPrimary,
              side: const BorderSide(color: TwoGoColors.neutral300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onInsert,
            icon: const Icon(Icons.place_outlined, size: 18),
            label: const Text('Inserir nova atividade'),
            style: OutlinedButton.styleFrom(
              foregroundColor: TwoGoColors.contentPrimary,
              side: const BorderSide(color: TwoGoColors.neutral300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Swipe left → trash; confirm → DELETE immediately; brief "Excluído" flash.
class _SwipeDeleteItem extends StatefulWidget {
  final Widget child;
  final String itemId;
  final Future<void> Function() onDelete;

  const _SwipeDeleteItem({
    required this.child,
    required this.itemId,
    required this.onDelete,
  });

  @override
  State<_SwipeDeleteItem> createState() => _SwipeDeleteItemState();
}

class _SwipeDeleteItemState extends State<_SwipeDeleteItem> {
  var _deletedLabel = false;
  var _busy = false;

  Future<void> _confirmAndDelete() async {
    if (_busy) return;
    setState(() {
      _deletedLabel = true;
      _busy = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    try {
      await widget.onDelete();
    } finally {
      if (mounted) {
        setState(() {
          _deletedLabel = false;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('swipe-delete-${widget.itemId}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        await _confirmAndDelete();
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: _deletedLabel
              ? const Color(0xFFFFA496)
              : const Color(0xFFFFDCD6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: _deletedLabel
            ? Text(
                'Excluído',
                style: TwoGoTypography.titleSmall.copyWith(
                  color: const Color(0xFF000000),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              )
            : const Icon(Icons.delete_outline_rounded, color: Color(0xFFC62F1B)),
      ),
      child: widget.child,
    );
  }
}
