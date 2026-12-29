import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_places/places.dart';
import 'package:twogo_planning/twogo_planning.dart';

import '../../../domain/paid_trip_controls.dart';
import '../trip_control_sheets.dart';
import 'accommodation_candidate.dart';

/// Design: map pin + name + address + Selecionar hospedagem / Alterar.
class ConfirmAccommodationPage extends StatefulWidget {
  final TripControls controls;
  final String tripId;
  final AccommodationCandidate candidate;
  final VoidCallback onChange;

  /// Guest / debug Day-1 preview: dismiss without Core `saveAccommodation`.
  final bool previewOnly;

  /// Destination used to geocode a manual address before the map is drawn.
  final String? destinationHint;

  const ConfirmAccommodationPage({
    super.key,
    required this.controls,
    required this.tripId,
    required this.candidate,
    required this.onChange,
    this.previewOnly = false,
    this.destinationHint,
  });

  @override
  State<ConfirmAccommodationPage> createState() =>
      _ConfirmAccommodationPageState();
}

class _ConfirmAccommodationPageState extends State<ConfirmAccommodationPage> {
  var _saving = false;
  String? _error;
  late AccommodationCandidate _candidate;

  @override
  void initState() {
    super.initState();
    _candidate = widget.candidate;
    _resolveManualCoordinates();
  }

  Future<void> _resolveManualCoordinates() async {
    if (_candidate.hasCoordinates) return;
    final details = widget.controls.getPlaceDetails;
    final placeId = _candidate.providerPlaceId?.trim() ?? '';
    if (details != null && placeId.isNotEmpty) {
      final detail = await details(placeId);
      if (!mounted) return;
      final resolved = detail.fold((value) => value, (_) => null);
      if (resolved?.latitude != null && resolved?.longitude != null) {
        setState(() {
          _candidate = _candidate.copyWith(
            latitude: resolved!.latitude,
            longitude: resolved.longitude,
            address: _candidate.address ?? resolved.formattedAddress,
          );
        });
        return;
      }
    }

    final search = widget.controls.searchPlaceText;
    final autocomplete = widget.controls.searchPlaces;
    if (search == null && autocomplete == null) return;
    final query = [
      _candidate.address,
      _candidate.name,
      widget.destinationHint,
    ].where((part) => part != null && part.trim().isNotEmpty).join(', ');
    if (query.isEmpty) return;
    final result = search != null
        ? await search(query)
        : await autocomplete!(query);
    if (!mounted) return;
    var hits = result.fold((value) => value, (_) => const <PlaceSearchResult>[]);
    if (hits.every((hit) => hit.latitude == null || hit.longitude == null) &&
        autocomplete != null &&
        search != null) {
      final fallback = await autocomplete(query);
      if (!mounted) return;
      hits = fallback.fold((value) => value, (_) => const <PlaceSearchResult>[]);
    }
    var resolved = candidateWithResolvedPlace(_candidate, hits);
    if (!resolved.hasCoordinates && details != null) {
      for (final hit in hits) {
        final id = hit.providerPlaceId.trim();
        if (id.isEmpty) continue;
        final detail = await details(id);
        if (!mounted) return;
        final place = detail.fold((value) => value, (_) => null);
        if (place?.latitude == null || place?.longitude == null) continue;
        resolved = resolved.copyWith(
          latitude: place!.latitude,
          longitude: place.longitude,
          providerPlaceId: resolved.providerPlaceId ?? id,
          address: resolved.address ?? place.formattedAddress,
        );
        break;
      }
    }
    if (!resolved.hasCoordinates) return;
    setState(() => _candidate = resolved);
  }

  void _openPlaceActions() {
    NavigatePlaceSheet.show(
      context,
      address: _candidate.address ?? _candidate.name,
      latitude: _candidate.latitude,
      longitude: _candidate.longitude,
    );
  }

  bool get _skipCoreSave =>
      widget.previewOnly ||
      widget.tripId == 'debug-preview' ||
      widget.tripId.startsWith('preview-');

  Future<void> _select() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final c = _candidate;
      if (!_skipCoreSave) {
        await widget.controls.repository.saveAccommodation(
          widget.tripId,
          AccommodationDraft(
            name: c.name,
            address: c.address,
            neighborhood: c.neighborhood,
            zipCode: c.zipCode,
            latitude: c.latitude,
            longitude: c.longitude,
            providerPlaceId: c.providerPlaceId,
          ),
        );
        if (!mounted) return;
        await widget.controls.reloadTrip();
      }
      if (!mounted) return;
      Navigator.of(context).pop(_candidate);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _candidate;
    return Scaffold(
      backgroundColor: TwoGoColors.surfacePrimary,
      appBar: AppBar(
        backgroundColor: TwoGoColors.surfacePrimary,
        elevation: 0,
        centerTitle: true,
        leading: _CircleBack(onPressed: () => Navigator.of(context).pop()),
        title: Text(
          'Adicionar hospedagem',
          style: TwoGoTypography.titleMedium.copyWith(
            color: const Color(0xFF5C6160),
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: TwoGoSpacing.sm),
              _MapPreview(
                latitude: c.latitude,
                longitude: c.longitude,
              ),
              const SizedBox(height: TwoGoSpacing.lg),
              const Text('🏨', style: TextStyle(fontSize: 24)),
              const SizedBox(height: TwoGoSpacing.sm),
              Text(
                c.name,
                style: TwoGoTypography.headlineSmall.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (c.address != null && c.address!.trim().isNotEmpty) ...[
                const SizedBox(height: TwoGoSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        c.address!,
                        style: TwoGoTypography.bodyMedium.copyWith(
                          fontSize: 16,
                          color: const Color(0xFF5C6160),
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('lodging-copy-address'),
                      tooltip: 'Copiar endereço',
                      onPressed: _openPlaceActions,
                      icon: const Icon(Icons.copy_rounded, size: 20),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const Key('lodging-directions'),
                    onPressed: _openPlaceActions,
                    child: const Text('Obter direções'),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: TwoGoSpacing.md),
                Text(
                  _error!,
                  style: TwoGoTypography.bodySmall.copyWith(
                    color: TwoGoColors.error,
                  ),
                ),
              ],
              const Spacer(),
              TwoGoButton(
                text: 'Selecionar hospedagem',
                loading: _saving,
                onPressed: _saving ? null : _select,
              ),
              const SizedBox(height: TwoGoSpacing.sm),
              TextButton(
                onPressed: _saving ? null : widget.onChange,
                child: Text(
                  'Alterar hospedagem',
                  style: TwoGoTypography.titleMedium.copyWith(
                    fontSize: 16,
                    color: const Color(0xFF000000),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: TwoGoSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleBack extends StatelessWidget {
  final VoidCallback onPressed;

  const _CircleBack({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: TwoGoSpacing.sm),
      child: Center(
        child: Material(
          color: TwoGoColors.surfacePrimary,
          shape: const CircleBorder(),
          elevation: 1,
          shadowColor: Colors.black26,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(Icons.chevron_left, color: TwoGoColors.contentPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapPreview extends StatelessWidget {
  final double? latitude;
  final double? longitude;

  const _MapPreview({this.latitude, this.longitude});

  @override
  Widget build(BuildContext context) {
    final hasPin = latitude != null && longitude != null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 200,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: TwoGoColors.surfaceSecondary,
              child: hasPin
                  ? OsmTileBasemap(
                      centerLat: latitude!,
                      centerLng: longitude!,
                      zoom: 15,
                    )
                  : const Center(
                      child: Icon(
                        Icons.map_outlined,
                        size: 48,
                        color: TwoGoColors.contentSecondary,
                      ),
                    ),
            ),
            if (hasPin)
              const Align(
                alignment: Alignment(0, -0.05),
                child: Icon(
                  Icons.location_on,
                  color: Color(0xFFE53935),
                  size: 40,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
