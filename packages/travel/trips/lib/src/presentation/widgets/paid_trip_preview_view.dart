import 'package:flutter/material.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_places/places.dart';
import 'package:twogo_planning/twogo_planning.dart';

import '../../domain/entities/itinerary_item_entity.dart';
import '../../domain/entities/trip_accommodation.dart';
import '../../domain/entities/trip_day_entity.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/paid_trip_controls.dart';
import '../../domain/place_details_view_data.dart';
import '../../domain/place_photo_cache.dart';
import '../../domain/trip_to_planning_preview.dart';
import '../insert/insert_activity_page.dart';
import '../place_details/empty_lodging_details_sheet.dart';
import '../place_details/lodging_details_sheet.dart';
import '../place_details/place_details_sheet.dart';
import 'accommodation/add_accommodation_flow.dart';
import 'trip_control_sheets.dart';
import 'trip_itinerary_view.dart';

/// Paid / owned trip itinerary using the Day-1 **preview** layout
/// (hero + countdown + day chips + timeline) — not the dense Viagens list.
///
/// Paid trips unlock every day. Unpaid claimed trips keep Day 1 and lock
/// the later days. Home day chips open via [initialDayNumber].
class PaidTripPreviewView extends StatefulWidget {
  final TripEntity trip;
  final ValueChanged<Uri>? onOpenUrl;
  final TripControls? controls;
  final VoidCallback? onShare;
  final VoidCallback? onUnlock;
  final int? initialDayNumber;
  final VoidCallback? onClose;
  final DateTime Function()? now;
  final ImageProvider Function(String url)? coverImageProviderBuilder;
  final Future<List<PreviewCoverCatalogEntry>> Function()? loadCoverCatalog;

  const PaidTripPreviewView({
    super.key,
    required this.trip,
    this.onOpenUrl,
    this.controls,
    this.onShare,
    this.onUnlock,
    this.initialDayNumber,
    this.onClose,
    this.now,
    this.coverImageProviderBuilder,
    this.loadCoverCatalog,
  });

  @override
  State<PaidTripPreviewView> createState() => _PaidTripPreviewViewState();
}

class _PaidTripPreviewViewState extends State<PaidTripPreviewView> {
  late int _selectedDay;
  String? _selectedHalf;
  int? _deletedSlotIndex;
  String? _deletedSlotDayId;
  int? _deletedSlotOrder;
  late PlanningPreview _preview;
  ImageProvider? _resolvedHeroImage;
  ImageProvider? _resolvedHeroFallback;
  String? _heroResolutionKey;
  Map<String, TripDayWeather> _weatherByDate = const {};

  Set<String> get _splitDates {
    final prefs = widget.trip.preferences;
    final raw = prefs == null ? null : prefs['destinations'];
    if (raw is List && raw.isNotEmpty) return transferSplitDates(raw);
    return transferSplitDates(_preview.summary.destinations);
  }

  @override
  void initState() {
    super.initState();
    _preview = tripToPlanningPreview(widget.trip);
    _selectedDay = _resolveInitialDay(widget.initialDayNumber, _preview);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resolveHeroCover(_preview.summary);
      if (mounted) _loadWeather();
    });
  }

  Future<void> _loadWeather() async {
    final controls = widget.controls;
    if (controls == null) return;
    try {
      final weather = await controls.repository.getTripWeather(widget.trip.id);
      if (!mounted) return;
      setState(() => _weatherByDate = weather);
    } catch (_) {
      // Sem previsão, a timeline segue sem ícone.
    }
  }

  TripDayWeather? _weatherFor(TripDayEntity? day) {
    final raw = _calendarDateKey(day?.date);
    if (raw == null) return null;
    return _weatherByDate[raw];
  }

  /// Usa o dia civil gravado. `toUtc()` deslocava a data e escondia a previsão.
  String? _calendarDateKey(DateTime? date) {
    if (date == null) return null;
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  IconData _weatherIconFor(String icon) {
    switch (icon) {
      case 'clear':
        return Icons.wb_sunny_outlined;
      case 'partly':
        return Icons.wb_cloudy_outlined;
      case 'cloudy':
        return Icons.cloud_outlined;
      case 'fog':
        return Icons.blur_on;
      case 'rain':
        return Icons.umbrella_outlined;
      case 'snow':
        return Icons.ac_unit;
      case 'storm':
        return Icons.thunderstorm_outlined;
      default:
        return Icons.cloud_outlined;
    }
  }

  String _weatherLabel(TripDayWeather weather) {
    final temp = weather.temperatureMax;
    if (temp == null) return 'Previsão do dia';
    return 'Previsão do dia · ${temp.round()}°';
  }

  @override
  void didUpdateWidget(covariant PaidTripPreviewView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trip != widget.trip) {
      _preview = tripToPlanningPreview(widget.trip);
      if (findTripDay(widget.trip, _selectedDay) == null) {
        _selectedDay = _resolveInitialDay(widget.initialDayNumber, _preview);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _resolveHeroCover(_preview.summary);
      });
      PlacePhotoCache.instance.retainTrip([
        for (final day in widget.trip.days) ...day.items,
      ]);
    } else if (oldWidget.initialDayNumber != widget.initialDayNumber &&
        widget.initialDayNumber != null) {
      final next = _resolveInitialDay(widget.initialDayNumber, _preview);
      if (next != _selectedDay) {
        _selectedDay = next;
      }
    }
  }

  static int _resolveInitialDay(int? requested, PlanningPreview preview) {
    final days = preview.visibleDays;
    if (days.isEmpty) return requested ?? 1;
    if (requested != null) {
      for (final d in days) {
        if (d.dayNumber == requested) return requested;
      }
      for (final d in preview.lockedDays) {
        if (d.dayNumber == requested) return requested;
      }
    }
    final sorted = [...days]
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));
    return sorted.first.dayNumber;
  }

  Future<void> _resolveHeroCover(PlanningPreviewSummary summary) async {
    final key =
        '${summary.coverImageUrl}|${summary.destinations}|${summary.totalDays}|$_destinationName';
    if (_heroResolutionKey == key &&
        (_resolvedHeroImage != null || _resolvedHeroFallback != null)) {
      return;
    }
    _heroResolutionKey = key;

    List<PreviewCoverCatalogEntry> catalog = const [];
    final loader = widget.loadCoverCatalog;
    if (loader != null) {
      try {
        catalog = await loader();
      } catch (_) {
        catalog = const [];
      }
    }

    final resolution = resolvePreviewCover(
      summary: summary,
      catalog: catalog,
      destinationName: _destinationName,
    );
    if (!mounted) return;

    ImageProvider? primary;
    ImageProvider? fallback;
    final url = resolution?.networkUrl?.trim();
    final asset = resolution?.toAssetImageProvider();
    if (url != null && url.isNotEmpty) {
      primary =
          widget.coverImageProviderBuilder?.call(url) ?? NetworkImage(url);
      fallback = asset;
    } else {
      primary = asset ?? resolution?.toImageProvider();
      fallback = null;
    }

    if (!mounted) return;
    setState(() {
      _resolvedHeroImage = primary;
      _resolvedHeroFallback = fallback;
    });
  }

  String get _destinationName {
    for (final day in _preview.visibleDays) {
      if (day.dayNumber != _selectedDay) continue;
      final dayName = day.destination.trim();
      if (dayName.isNotEmpty) return dayName;
    }
    for (final day in _preview.lockedDays) {
      if (day.dayNumber != _selectedDay) continue;
      final dayName = day.destination.trim();
      if (dayName.isNotEmpty) return dayName;
    }
    final d = widget.trip.destination.trim();
    if (d.isNotEmpty) return d;
    final t = widget.trip.title.trim();
    return t.isNotEmpty ? t : 'Sua Viagem';
  }

  void _close() {
    final close = widget.onClose;
    if (close != null) {
      close();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _save() {
    TwoGoSnackbar.show(
      context,
      message: 'Roteiro salvo',
      variant: TwoGoSnackbarVariant.success,
    );
    _close();
  }

  Future<void> _openItemDetails(ItineraryItemEntity item) async {
    final c = widget.controls;
    if (c == null) return;
    await showPlaceDetailsFlow(
      context,
      item: item,
      controls: c,
      onOpenUrl: widget.onOpenUrl,
    );
  }

  Future<void> _openItemMenu(ItineraryItemEntity item) async {
    final c = widget.controls;
    if (c == null) {
      await _openItemDetails(item);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: TwoGoColors.surfacePrimary,
      shape: const RoundedRectangleBorder(borderRadius: TwoGoRadius.sheetTop),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('Detalhes'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openItemDetails(item);
                },
              ),
              ListTile(
                leading: const Icon(Icons.swap_horiz_rounded),
                title: const Text('Substituir'),
                onTap: () {
                  Navigator.pop(ctx);
                  showItemSubstitute(
                    context,
                    controls: c,
                    item: item,
                    destinationHint: widget.trip.destination,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('Duração'),
                onTap: () {
                  Navigator.pop(ctx);
                  showDurationEditor(
                    context,
                    controls: c,
                    itemId: item.id,
                    currentDuration: item.duration,
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: TwoGoColors.error,
                ),
                title: Text(
                  'Excluir',
                  style: TwoGoTypography.bodyMedium.copyWith(
                    color: TwoGoColors.error,
                  ),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _deleteItem(item, slotIndex: _slotIndexOf(item));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _moveItem(
    TripDayEntity tripDay,
    ItineraryItemEntity item,
    int delta,
  ) async {
    final controls = widget.controls;
    if (controls == null) return;
    final items = [...tripDay.items]
      ..sort((a, b) => a.order.compareTo(b.order));
    final index = items.indexWhere((candidate) => candidate.id == item.id);
    final next = index + delta;
    if (index < 0 || next < 0 || next >= items.length) return;
    final targetOrder = items[next].order;
    try {
      await controls.repository.reorderItineraryItem(item.id, targetOrder);
      await controls.reloadTrip();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
    }
  }

  void _showReorderSoon() {
    // Delete already reloads the day with the remaining items compacted.
    // Closing the slot shows that reorganized timeline.
    setState(() {
      _deletedSlotIndex = null;
      _deletedSlotDayId = null;
      _deletedSlotOrder = null;
    });
  }

  void _insertAtDeletedSlot(TripDayEntity tripDay) {
    final controls = widget.controls;
    if (controls == null) return;
    final items = [...tripDay.items]
      ..sort((a, b) => a.order.compareTo(b.order));
    InsertActivityPage.open(
      context,
      controls: controls,
      dayId: tripDay.id,
      nextOrder:
          _deletedSlotOrder ??
          (items.isEmpty
              ? 1
              : items.map((i) => i.order).reduce((a, b) => a > b ? a : b) + 1),
      destinationHint: widget.trip.destination,
    );
  }

  int? _slotIndexOf(ItineraryItemEntity item) {
    final day = findTripDay(widget.trip, _selectedDay);
    if (day == null) return null;
    final items = [...day.items]..sort((a, b) => a.order.compareTo(b.order));
    final index = items.indexWhere((row) => row.id == item.id);
    return index < 0 ? null : index;
  }

  Future<void> _deleteItem(ItineraryItemEntity item, {int? slotIndex}) async {
    final c = widget.controls;
    if (c == null) return;
    try {
      await c.repository.deleteItineraryItem(item.id);
      PlacePhotoCache.instance.forget(item.id);
      await c.reloadTrip();
      if (!mounted) return;
      setState(() {
        _deletedSlotIndex = slotIndex;
        _deletedSlotDayId = item.tripDayId;
        _deletedSlotOrder = item.order;
      });
    } catch (error) {
      if (!mounted) return;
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

  Future<void> _openEmptyLodgingSheet() async {
    if (widget.controls == null) return;
    await EmptyLodgingDetailsSheet.show(
      context,
      onAddLodging: _openAddOrEditAccommodation,
    );
  }

  Future<void> _openAddOrEditAccommodation() async {
    final c = widget.controls;
    if (c == null) return;
    final trip = widget.trip;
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
    await showAccommodationSheet(context, controls: c, tripId: trip.id);
  }

  Future<void> _openLodgingDetails({
    required TripAccommodation stay,
    required PlaceDetailsKind kind,
  }) async {
    await showLodgingDetailsFlow(
      context,
      stay: stay,
      kind: kind,
      onOpenUrl: widget.onOpenUrl,
      onChangeLodging: widget.controls == null
          ? null
          : _openAddOrEditAccommodation,
    );
  }

  Future<List<DayMapStop>> _lodgingStopsForMap() async {
    final stay = widget.trip.accommodation;
    if (stay == null) return const [];
    var latitude = stay.latitude;
    var longitude = stay.longitude;
    if (latitude == null || longitude == null) {
      final resolved = await _resolveLodgingCoordinates(stay);
      latitude = resolved.$1;
      longitude = resolved.$2;
    }
    final place = [
      stay.address,
      stay.neighborhood,
      stay.zipCode,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
    final startTitle = (stay.name?.trim().isNotEmpty ?? false)
        ? stay.name!.trim()
        : (place.isNotEmpty ? place : 'Hospedagem');
    final address = place.isNotEmpty ? place : stay.address;
    return [
      DayMapStop(
        title: startTitle,
        latitude: latitude,
        longitude: longitude,
        address: address,
      ),
      DayMapStop(
        title: 'Fim do dia',
        latitude: latitude,
        longitude: longitude,
        address: address,
      ),
    ];
  }

  Future<(double?, double?)> _resolveLodgingCoordinates(
    TripAccommodation stay,
  ) async {
    final details = widget.controls?.getPlaceDetails;
    final placeId = stay.providerPlaceId?.trim() ?? '';
    if (details != null && placeId.isNotEmpty) {
      final result = await details(placeId);
      final place = result.fold((value) => value, (_) => null);
      if (place?.latitude != null && place?.longitude != null) {
        return (place!.latitude, place.longitude);
      }
    }
    final textSearch = widget.controls?.searchPlaceText;
    final autocomplete = widget.controls?.searchPlaces;
    final search = textSearch != null ? textSearch.call : autocomplete?.call;
    if (search == null) return (stay.latitude, stay.longitude);
    final queries = <String>[
      [
        stay.name,
        stay.address,
        stay.neighborhood,
        stay.zipCode,
        _destinationName,
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', '),
      [
        stay.address,
        _destinationName,
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', '),
    ].where((query) => query.trim().isNotEmpty).toSet();
    if (queries.isEmpty) return (stay.latitude, stay.longitude);
    for (final query in queries) {
      final result = await search(query);
      final hits = result.fold(
        (value) => value,
        (_) => const <PlaceSearchResult>[],
      );
      for (final hit in hits) {
        if (!_lodgingHitFits(stay, hit)) continue;
        if (hit.latitude != null && hit.longitude != null) {
          return (hit.latitude, hit.longitude);
        }
        final id = hit.providerPlaceId.trim();
        if (details == null || id.isEmpty) continue;
        final detail = await details(id);
        final place = detail.fold((value) => value, (_) => null);
        if (place?.latitude == null || place?.longitude == null) continue;
        if (!_lodgingHitFits(
          stay,
          PlaceSearchResult(
            providerPlaceId: place!.providerPlaceId,
            name: place.name,
            formattedAddress: place.formattedAddress,
            latitude: place.latitude,
            longitude: place.longitude,
          ),
        )) {
          continue;
        }
        return (place.latitude, place.longitude);
      }
    }
    return (stay.latitude, stay.longitude);
  }

  Future<PlanningPreview> _previewWithResolvedCoordinates(
    PlanningPreview preview,
  ) async {
    final details = widget.controls?.getPlaceDetails;
    final textSearch = widget.controls?.searchPlaceText;
    final autocomplete = widget.controls?.searchPlaces;
    final search = textSearch != null ? textSearch.call : autocomplete?.call;
    if (details == null && search == null) return preview;

    final days = <PlanningVisibleDay>[];
    for (final day in preview.visibleDays) {
      final activities = <PlanningVisibleActivity>[];
      for (final activity in day.activities) {
        if (activity.latitude != null && activity.longitude != null) {
          activities.add(activity);
          continue;
        }
        final resolved = await _resolveActivityCoordinates(
          activity,
          destination: day.destination,
          details: details,
          search: search,
        );
        activities.add(resolved);
      }
      days.add(
        PlanningVisibleDay(
          dayNumber: day.dayNumber,
          date: day.date,
          destination: day.destination,
          title: day.title,
          description: day.description,
          activities: activities,
        ),
      );
    }
    return PlanningPreview(
      id: preview.id,
      status: preview.status,
      summary: preview.summary,
      policy: preview.policy,
      visibleDays: days,
      lockedDays: preview.lockedDays,
      unlockOffer: preview.unlockOffer,
    );
  }

  Future<PlanningVisibleActivity> _resolveActivityCoordinates(
    PlanningVisibleActivity activity, {
    required String destination,
    required GetPlaceDetailsUseCase? details,
    required Future<Result<List<PlaceSearchResult>>> Function(String query)?
    search,
  }) async {
    double? latitude;
    double? longitude;
    final placeId = activity.providerPlaceId?.trim() ?? '';
    if (details != null && placeId.isNotEmpty) {
      final result = await details(placeId);
      final place = result.fold((value) => value, (_) => null);
      latitude = place?.latitude;
      longitude = place?.longitude;
    }
    if ((latitude == null || longitude == null) && search != null) {
      final query = [
        activity.title,
        activity.location,
        destination,
      ].where((part) => part != null && part.trim().isNotEmpty).join(', ');
      if (query.isNotEmpty) {
        final result = await search(query);
        final hits = result.fold(
          (value) => value,
          (_) => const <PlaceSearchResult>[],
        );
        for (final hit in hits) {
          if (!_placeNameFits(activity.title, hit.name)) continue;
          if (hit.latitude != null && hit.longitude != null) {
            latitude = hit.latitude;
            longitude = hit.longitude;
            break;
          }
          final id = hit.providerPlaceId.trim();
          if (details == null || id.isEmpty) continue;
          final detail = await details(id);
          final place = detail.fold((value) => value, (_) => null);
          if (place?.latitude == null || place?.longitude == null) continue;
          if (!_placeNameFits(activity.title, place!.name)) continue;
          latitude = place.latitude;
          longitude = place.longitude;
          break;
        }
      }
    }
    if (latitude == null || longitude == null) return activity;
    return PlanningVisibleActivity(
      title: activity.title,
      description: activity.description,
      category: activity.category,
      period: activity.period,
      timeLabel: activity.timeLabel,
      duration: activity.duration,
      cost: activity.cost,
      order: activity.order,
      location: activity.location,
      latitude: latitude,
      longitude: longitude,
      providerPlaceId: activity.providerPlaceId,
      imageUrl: activity.imageUrl,
      reservationUrl: activity.reservationUrl,
      ticketUrl: activity.ticketUrl,
      sourceType: activity.sourceType,
      sourceId: activity.sourceId,
    );
  }

  Future<void> _openMapForDay(PlanningVisibleDay? day) async {
    if (day == null) return;
    final preview = await _previewWithResolvedCoordinates(_preview);
    final lodgingStops = await _lodgingStopsForMap();
    if (!mounted) return;
    final stay = widget.trip.accommodation;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DayMapPage(
          destinationName: _destinationName,
          preview: preview,
          initialDayNumber: day.dayNumber,
          splitDates: _splitDates,
          initialHalf: _selectedHalf,
          lodgingStops: lodgingStops,
          anchorLatitude: lodgingStops.isNotEmpty
              ? lodgingStops.first.latitude
              : stay?.latitude,
          anchorLongitude: lodgingStops.isNotEmpty
              ? lodgingStops.first.longitude
              : stay?.longitude,
          anchorTitle: stay?.name,
          anchorAddress: stay?.address,
          onStopTap: (stop) {
            NavigatePlaceSheet.show(
              context,
              address: stop.address ?? stop.title,
              latitude: stop.latitude,
              longitude: stop.longitude,
              onOpenUrl: widget.onOpenUrl,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _preview.summary;

    final visibleDay = _preview.visibleDays
        .cast<PlanningVisibleDay?>()
        .firstWhere((d) => d?.dayNumber == _selectedDay, orElse: () => null);
    final lockedDay = _preview.lockedDays.cast<PlanningLockedDay?>().firstWhere(
      (d) => d?.dayNumber == _selectedDay,
      orElse: () => null,
    );
    final tripDay = findTripDay(widget.trip, _selectedDay);

    final syncCover = resolvePreviewCover(
      summary: summary,
      destinationName: _destinationName,
    );
    final heroImage = _resolvedHeroImage ?? syncCover?.toImageProvider();
    final heroFallback =
        _resolvedHeroFallback ?? syncCover?.toAssetImageProvider();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F2EF),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _PaidHeroHeader(
                  coverImage: heroImage,
                  coverImageFallback: heroFallback,
                  coverImageUrl: syncCover?.networkUrl,
                  destinationName: _destinationName,
                  coverImageProviderBuilder: widget.coverImageProviderBuilder,
                  onClose: _close,
                  onSave: _save,
                  onShare: widget.onShare,
                ),
              ),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                      child: PlanningPreviewCountdown(
                        startDate: summary.startDate,
                        now: widget.now,
                      ),
                    ),
                    // Roma.pdf: countdown bottom to chips is 32. The chip
                    // strip adds 4 pt above the 40 pt chips.
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: PlanningPreviewDayChips(
                        preview: _preview,
                        selectedDayNumber: _selectedDay,
                        splitDates: _splitDates,
                        selectedHalf: _selectedHalf,
                        onSelectDay: (day) {
                          setState(() {
                            _selectedDay = day;
                            _selectedHalf = null;
                          });
                          _resolveHeroCover(_preview.summary);
                        },
                        onSelectHalf: (day, half) {
                          setState(() => _selectedHalf = half);
                        },
                      ),
                    ),
                    // Chip strip adds 4 pt under the chips; PDF gap is 24.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (lockedDay != null)
                            _LockedDayCard(
                              day: lockedDay,
                              onUnlock: widget.onUnlock,
                            )
                          else if (visibleDay != null && tripDay != null) ...[
                            if (_weatherFor(tripDay) != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  children: [
                                    Icon(
                                      _weatherIconFor(
                                        _weatherFor(tripDay)!.icon,
                                      ),
                                      key: const Key('trip-weather-icon'),
                                      size: 22,
                                      color: const Color(0xFF5C6160),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _weatherLabel(_weatherFor(tripDay)!),
                                      key: const Key('trip-weather-label'),
                                      style: TwoGoTypography.bodyMedium
                                          .copyWith(
                                            color: const Color(0xFF5C6160),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            _buildTimeline(visibleDay, tripDay),
                          ] else
                            Text(
                              'Nenhuma atividade neste dia.',
                              style: TwoGoTypography.bodyMedium.copyWith(
                                color: TwoGoColors.contentSecondary,
                              ),
                            ),
                          const SizedBox(height: 148),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (lockedDay == null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 28,
              child: Center(
                child: _MapFab(onPressed: () => _openMapForDay(visibleDay)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeline(PlanningVisibleDay day, TripDayEntity tripDay) {
    final half = _splitDates.contains(dayDateKey(day.date) ?? '')
        ? _selectedHalf
        : null;
    final activities = [
      for (final activity in day.activities)
        if (activityMatchesHalf(activity, half)) activity,
    ]..sort((a, b) => a.order.compareTo(b.order));
    final itemById = <String, ItineraryItemEntity>{
      for (final item in tripDay.items) item.id: item,
    };

    final stay = widget.trip.accommodation;
    final children = <Widget>[
      if (stay == null)
        PlanningLodgingTimelineItem(
          onTap: widget.controls == null ? null : _openEmptyLodgingSheet,
        )
      else
        _LodgingSummaryCard(
          stay: stay,
          onTap: () =>
              _openLodgingDetails(stay: stay, kind: PlaceDetailsKind.hotel),
        ),
    ];

    for (var i = 0; i < activities.length; i++) {
      final activity = activities[i];
      final item = activity.sourceId == null
          ? null
          : itemById[activity.sourceId!];

      if (item != null) {
        final transit = TripItineraryView.transitLabel(
          meters: item.transitDistanceMeters,
          minutes: item.transitDurationMinutes,
          mode: item.transitMode,
        );
        if (transit != null && transit.isNotEmpty) {
          children.add(PlanningTransitLabel(label: 'Deslocamento: $transit'));
        }
      } else if (i > 0) {
        final prev = activities[i - 1];
        if (!prev.isTransport && !activity.isTransport) {
          final computed = PlanningTimelineItem.transitBetween(prev, activity);
          if (computed != null) {
            children.add(PlanningTransitLabel(label: computed));
          }
        }
      }

      final isLast = i == activities.length - 1;
      Widget card = PlanningTimelineItem(
        activity: activity,
        isLast: isLast && activity.isTransport,
        nodeStyle: PlanningTimelineNodeStyle.solid,
        onOpenUrl: widget.onOpenUrl,
        onTap: activity.isTransport || item == null
            ? null
            : () => _openItemDetails(item),
        onRecommendationsTap: activity.isMeal && item != null
            ? () {
                final c = widget.controls;
                if (c == null) return;
                showMealRecommendationsSheet(
                  context,
                  controls: c,
                  dayId: item.tripDayId,
                  items: [item],
                  initialPeriod: '${item.period ?? ''} ${item.title}',
                );
              }
            : null,
        onMenuTap: item == null ? null : () => _openItemMenu(item),
      );

      if (item != null && widget.controls != null && !activity.isTransport) {
        card = TwoGoSwipeDelete(
          keyPrefix: 'paid',
          itemId: item.id,
          onDelete: () => _deleteItem(item, slotIndex: i),
          child: card,
        );
      }

      if (item != null && widget.controls != null && !activity.isTransport) {
        card = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 18, right: 4),
              child: IconButton(
                key: Key('reorder-handle-${item.id}'),
                tooltip: 'Reordenar',
                icon: const Icon(Icons.drag_handle, color: Color(0xFF5C6160)),
                onPressed: () => _moveItem(tripDay, item, -1),
                onLongPress: () => _moveItem(tripDay, item, 1),
              ),
            ),
            Expanded(child: card),
          ],
        );
      }

      if (_deletedSlotDayId == tripDay.id && _deletedSlotIndex == i) {
        children.add(
          _DeletedActivitySlot(
            onReorder: _showReorderSoon,
            onInsert: () => _insertAtDeletedSlot(tripDay),
          ),
        );
      }

      children.add(card);
    }

    if (_deletedSlotDayId == tripDay.id &&
        _deletedSlotIndex != null &&
        _deletedSlotIndex! >= activities.length) {
      children.add(
        _DeletedActivitySlot(
          onReorder: _showReorderSoon,
          onInsert: () => _insertAtDeletedSlot(tripDay),
        ),
      );
    }

    if (stay != null) {
      final place = [
        stay.address,
        stay.neighborhood,
        stay.zipCode,
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
      final label = place.isNotEmpty
          ? place
          : ((stay.name?.trim().isNotEmpty ?? false)
                ? stay.name!.trim()
                : 'Retorno à hospedagem');
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: TwoGoSpacing.sm),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('lodging-end-of-day'),
              onTap: () => _openLodgingDetails(
                stay: stay,
                kind: PlaceDetailsKind.endOfDay,
              ),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(TwoGoSpacing.md),
                decoration: BoxDecoration(
                  color: TwoGoColors.neutral100,
                  borderRadius: BorderRadius.circular(12),
                ),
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
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

class _PaidHeroHeader extends StatelessWidget {
  const _PaidHeroHeader({
    required this.destinationName,
    required this.onClose,
    required this.onSave,
    this.coverImage,
    this.coverImageFallback,
    this.coverImageUrl,
    this.coverImageProviderBuilder,
    this.onShare,
  });

  final ImageProvider? coverImage;
  final ImageProvider? coverImageFallback;
  final String? coverImageUrl;
  final String destinationName;
  final VoidCallback onClose;
  final VoidCallback onSave;
  final ImageProvider Function(String url)? coverImageProviderBuilder;
  final VoidCallback? onShare;

  ImageProvider? get _image {
    if (coverImage != null) return coverImage;
    final url = coverImageUrl?.trim();
    if (url == null || url.isEmpty) return null;
    return coverImageProviderBuilder?.call(url) ?? NetworkImage(url);
  }

  Widget _coverLayer(ImageProvider image, {ImageProvider? fallback}) {
    return Image(
      image: image,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) {
        if (fallback != null) {
          return Image(
            image: fallback,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallbackBg(),
          );
        }
        return _fallbackBg();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final image = _image;
    return SizedBox(
      height: 220 + topPad,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null)
            _coverLayer(image, fallback: coverImageFallback)
          else if (coverImageFallback != null)
            _coverLayer(coverImageFallback!)
          else
            _fallbackBg(),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Color(0x00000000),
                  Color(0x99000000),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          Positioned(
            top: topPad + TwoGoSpacing.xs,
            left: TwoGoSpacing.sm,
            right: TwoGoSpacing.sm,
            child: Row(
              children: [
                _RoundIconButton(icon: Icons.close_rounded, onPressed: onClose),
                const Spacer(),
                if (onShare != null) ...[
                  _RoundIconButton(
                    icon: Icons.ios_share_rounded,
                    onPressed: onShare,
                  ),
                  const SizedBox(width: TwoGoSpacing.xs),
                ],
                Material(
                  color: const Color(0xFFBAD300),
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: onSave,
                    borderRadius: BorderRadius.circular(999),
                    child: SizedBox(
                      width: 165,
                      height: 38,
                      child: Center(
                        child: Text(
                          'Salvar',
                          style: TwoGoTypography.labelLarge.copyWith(
                            fontSize: 14,
                            color: const Color(0xFF000000),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            bottom: TwoGoSpacing.md,
            right: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Editar roteiro',
                  style: TwoGoTypography.labelMedium.copyWith(
                    fontSize: 20,
                    color: TwoGoColors.contentInverse,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  destinationName,
                  style: TwoGoTypography.headlineLarge.copyWith(
                    color: TwoGoColors.contentInverse,
                    fontWeight: FontWeight.w800,
                    fontSize: 36,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackBg() {
    return const ColoredBox(
      color: TwoGoColors.neutral800,
      child: Center(
        child: Icon(
          Icons.landscape_outlined,
          size: 64,
          color: TwoGoColors.neutral500,
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TwoGoColors.neutral0.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 18, color: TwoGoColors.neutral900),
        ),
      ),
    );
  }
}

class _MapFab extends StatelessWidget {
  const _MapFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TwoGoColors.neutral900,
      borderRadius: BorderRadius.circular(999),
      elevation: 6,
      shadowColor: Colors.black45,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.map_outlined,
                size: 18,
                color: TwoGoColors.contentInverse,
              ),
              const SizedBox(width: 8),
              Text(
                'Mapa',
                style: TwoGoTypography.labelLarge.copyWith(
                  color: TwoGoColors.contentInverse,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LodgingSummaryCard extends StatelessWidget {
  const _LodgingSummaryCard({required this.stay, required this.onTap});

  final TripAccommodation stay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = stay.name?.trim();
    final place = [
      stay.address,
      stay.neighborhood,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: TwoGoSpacing.sm),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('lodging-hotel-card'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(TwoGoSpacing.md),
            decoration: BoxDecoration(
              color: TwoGoColors.neutral100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.apartment_outlined,
                  size: 22,
                  color: TwoGoColors.contentSecondary,
                ),
                const SizedBox(width: TwoGoSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name != null && name.isNotEmpty ? name : 'Hospedagem',
                        style: TwoGoTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (place.isNotEmpty) ...[
                        const SizedBox(height: TwoGoSpacing.xxs),
                        Text(
                          place,
                          style: TwoGoTypography.bodySmall.copyWith(
                            color: TwoGoColors.contentSecondary,
                          ),
                        ),
                      ],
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
}

class _DeletedActivitySlot extends StatelessWidget {
  const _DeletedActivitySlot({required this.onReorder, required this.onInsert});

  final VoidCallback onReorder;
  final VoidCallback onInsert;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 44, bottom: 8),
      child: CustomPaint(
        painter: const _DashedSlotBorder(),
        child: Container(
          constraints: const BoxConstraints(minHeight: 84),
          color: const Color(0xFFEBE9E6),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: _SlotAction(
                  line1: 'Reorganizar',
                  line2: 'roteiro',
                  onTap: onReorder,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SlotAction(
                  line1: 'Inserir nova',
                  line2: 'atividade',
                  onTap: onInsert,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotAction extends StatelessWidget {
  const _SlotAction({
    required this.line1,
    required this.line2,
    required this.onTap,
  });

  final String line1;
  final String line2;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F2EF),
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  line1,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Color(0xFF000000),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  line2,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF000000),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedSlotBorder extends CustomPainter {
  const _DashedSlotBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFA496)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + 5).clamp(0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next.toDouble()), paint);
        distance += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

bool _lodgingHitFits(TripAccommodation stay, PlaceSearchResult hit) {
  final name = stay.name?.trim() ?? '';
  if (name.isNotEmpty && _placeNameFits(name, hit.name)) return true;
  final address = stay.address?.trim() ?? '';
  if (address.isNotEmpty &&
      (_placeNameFits(address, hit.formattedAddress) ||
          _placeNameFits(address, hit.name))) {
    return true;
  }
  final street = _streetToken(address.isNotEmpty ? address : name);
  if (street == null) return name.isEmpty && address.isEmpty;
  final haystack = _normalizePlaceToken(
    '${hit.name} ${hit.formattedAddress ?? ''}',
  );
  if (haystack == null) return false;
  final parts = street.split(' ');
  final number = parts.length > 1 ? parts.last : null;
  final road = number != null && int.tryParse(number) != null
      ? parts.sublist(0, parts.length - 1).join(' ')
      : street;
  if (!haystack.contains(road)) return false;
  if (number == null || int.tryParse(number) == null) return true;
  return RegExp(
    '(?:^|\\s)${RegExp.escape(number)}(?:\\s|\$)',
  ).hasMatch(haystack);
}

/// Rua e número do endereço salvo. O nome "Via Nazionale" casa com o hotel nesse endereço.
String? _streetToken(String raw) {
  final normalized = _normalizePlaceToken(raw);
  if (normalized == null) return null;
  final match = RegExp(
    r'([a-z]+(?:\s+[a-z]+){0,3})\s+(\d+)',
  ).firstMatch(normalized);
  if (match == null) return normalized.length >= 6 ? normalized : null;
  return '${match.group(1)} ${match.group(2)}';
}

bool _placeNameFits(String expected, String? actual) {
  final left = _normalizePlaceToken(expected);
  final right = _normalizePlaceToken(actual);
  if (left == null || right == null) return false;
  return left == right || left.contains(right) || right.contains(left);
}

class _LockedDayCard extends StatelessWidget {
  const _LockedDayCard({required this.day, this.onUnlock});

  final PlanningLockedDay day;
  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 24),
      child: Column(
        children: [
          const Icon(Icons.lock_rounded, size: 40, color: Color(0xFF111111)),
          const SizedBox(height: 16),
          Text(
            day.title,
            textAlign: TextAlign.center,
            style: TwoGoTypography.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Desbloqueie o acesso completo para visualizar as atividades deste dia.',
            textAlign: TextAlign.center,
            style: TwoGoTypography.bodyMedium.copyWith(
              color: TwoGoColors.contentSecondary,
            ),
          ),
          const SizedBox(height: 20),
          TwoGoButton(text: 'Aproveitar', onPressed: onUnlock),
        ],
      ),
    );
  }
}

String? _normalizePlaceToken(String? raw) {
  final text = raw?.trim().toLowerCase();
  if (text == null || text.isEmpty) return null;
  return text
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
