import 'dart:async';

import 'package:flutter/material.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_places/places.dart';
import '../../../domain/models/planning_destination.dart';
import '../form_course_tokens.dart';
import 'destination_datetime_sheet.dart';
import 'place_thumb.dart';
import 'planning_course_sheet.dart';

class DestinationCardWidget extends StatefulWidget {
  final int index;
  final PlanningDestination destination;
  final bool canRemove;
  final SearchPlacesUseCase? searchPlacesUseCase;
  final ValueChanged<PlanningDestination> onChanged;
  final VoidCallback? onRemove;

  const DestinationCardWidget({
    super.key,
    required this.index,
    required this.destination,
    this.canRemove = false,
    this.searchPlacesUseCase,
    required this.onChanged,
    this.onRemove,
  });

  @override
  State<DestinationCardWidget> createState() => _DestinationCardWidgetState();
}

class _DestinationCardWidgetState extends State<DestinationCardWidget> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  var _searching = false;
  var _loading = false;
  String? _error;
  List<PlaceSearchResult> _results = const [];

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _openSearch() {
    if (widget.searchPlacesUseCase == null) return;
    setState(() => _searching = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _loading = false;
        _error = null;
        _results = const [];
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final search = widget.searchPlacesUseCase;
      if (search == null) return;
      setState(() {
        _loading = true;
        _error = null;
      });
      final result = await search(query);
      if (!mounted) return;
      result.fold(
        (places) {
          setState(() {
            _loading = false;
            _results = places;
          });
        },
        (failure) {
          setState(() {
            _loading = false;
            if (failure is NetworkFailure) {
              _error = null;
              TwoGoErrorFeedback.present(context, failure);
            } else {
              _error = failure.message;
            }
          });
        },
      );
    });
  }

  void _pick(PlaceSearchResult place) {
    widget.onChanged(
      widget.destination.copyWith(
        providerPlaceId: place.providerPlaceId,
        name: place.name,
        city: place.city,
        country: place.country,
        coverImage: place.iconUrl ?? widget.destination.coverImage,
      ),
    );
    setState(() {
      _searching = false;
      _query.clear();
      _results = const [];
    });
  }

  Future<void> _selectArrivalDateTime(BuildContext context) async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final initial =
        DateTime.tryParse(widget.destination.arrivalDate) ??
        now.add(const Duration(days: 7));
    final picked = await DestinationDateTimeSheet.show(
      context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: now.add(const Duration(days: 730)),
      initialTime: widget.destination.arrivalTime.isEmpty
          ? '09:00'
          : widget.destination.arrivalTime,
      primaryLabel: 'Próximo',
      secondaryLabel: 'Fechar',
    );
    if (picked == null) return;
    widget.onChanged(
      widget.destination.copyWith(
        arrivalDate: picked.date.toIso8601String().split('T').first,
        arrivalTime: picked.time,
      ),
    );
  }

  Future<void> _selectDepartureDateTime(BuildContext context) async {
    final arrival =
        DateTime.tryParse(widget.destination.arrivalDate) ?? DateTime.now();
    final arrivalDay = DateTime(arrival.year, arrival.month, arrival.day);
    final initial =
        DateTime.tryParse(widget.destination.departureDate) ??
        arrival.add(const Duration(days: 4));
    final picked = await DestinationDateTimeSheet.show(
      context,
      initialDate: initial.isBefore(arrivalDay) ? arrivalDay : initial,
      firstDate: arrivalDay,
      lastDate: DateTime.now().add(const Duration(days: 730)),
      initialTime: widget.destination.departureTime.isEmpty
          ? '23:00'
          : widget.destination.departureTime,
      primaryLabel: 'Salvar',
      secondaryLabel: 'Voltar',
    );
    if (picked == null) return;
    widget.onChanged(
      widget.destination.copyWith(
        departureDate: picked.date.toIso8601String().split('T').first,
        departureTime: picked.time,
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context) async {
    if (widget.onRemove == null) return;
    final confirmed = await PlanningCourseSheet.show(
      context,
      title: 'Deseja realmente excluir?',
      body: 'Este destino será removido do roteiro.',
      confirmLabel: 'Excluir',
      cancelLabel: 'Cancelar',
    );
    if (confirmed == true) {
      widget.onRemove!();
    }
  }

  /// Layout date: `25 de julho - 9:00`.
  String _formatShortDateTime(String isoDate, String time) {
    if (isoDate.isEmpty) return 'Selecionar';
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return 'Selecionar';
    const months = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];
    final datePart = '${dt.day} de ${months[dt.month - 1]}';
    if (time.trim().isEmpty) return datePart;
    return '$datePart - ${_formatTimeDisplay(time)}';
  }

  String _formatTimeDisplay(String time) {
    final parts = time.split(':');
    if (parts.isEmpty) return time;
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts.length > 1 ? parts[1] : '00';
    if (minute == '00') return '$hour:00';
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final destination = widget.destination;
    final hasName = destination.name.trim().isNotEmpty;
    final arrivalLabel = _formatShortDateTime(
      destination.arrivalDate,
      destination.arrivalTime,
    );
    final departureLabel = _formatShortDateTime(
      destination.departureDate,
      destination.departureTime,
    );
    final focused = _focus.hasFocus;

    return Container(
      decoration: BoxDecoration(
        color: FormCourseTokens.surface,
        borderRadius: BorderRadius.circular(FormCourseTokens.cardRadius),
      ),
      child: Column(
        children: [
          _DestinationRow(
            label: 'Onde',
            trailing: Row(
              children: [
                Expanded(
                  child: Text(
                    hasName ? destination.name : 'Selecionar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TwoGoTypography.titleMedium.copyWith(
                      color: FormCourseTokens.black,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (hasName) ...[
                  const SizedBox(width: TwoGoSpacing.sm),
                  PlaceThumb(
                    iconUrl: destination.coverImage,
                    placeName: destination.name,
                    size: 36,
                  ),
                ],
                if (widget.canRemove) ...[
                  const SizedBox(width: TwoGoSpacing.xs),
                  TwoGoIconButton(
                    icon: TwoGoIcons.trash,
                    onPressed: () => _confirmRemove(context),
                    variant: TwoGoIconButtonVariant.ghost,
                  ),
                ],
              ],
            ),
            onTap: _openSearch,
          ),
          if (_searching) _searchPanel(focused),
          const Divider(height: 1, color: FormCourseTokens.summaryCard),
          _DestinationRow(
            label: 'Chegada',
            trailing: Text(
              arrivalLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TwoGoTypography.bodyMedium.copyWith(
                color: FormCourseTokens.black,
                fontWeight: FontWeight.w500,
              ),
            ),
            onTap: () => _selectArrivalDateTime(context),
            leadingIcon: const Text('🗓️', style: TextStyle(fontSize: 18)),
          ),
          const Divider(height: 1, color: FormCourseTokens.summaryCard),
          _DestinationRow(
            label: 'Partida',
            trailing: Text(
              departureLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TwoGoTypography.bodyMedium.copyWith(
                color: FormCourseTokens.black,
                fontWeight: FontWeight.w500,
              ),
            ),
            onTap: () => _selectDepartureDateTime(context),
            leadingIcon: const Text('⏰', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }

  /// Form - Onde-3.pdf: field 322×52 at x=40, focused #F8FBE3 / #8EA500.
  /// Results 322×224, name 16, country 12.
  Widget _searchPanel(bool focused) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: [
          SizedBox(
            height: 52,
            child: TextField(
              controller: _query,
              focusNode: _focus,
              onChanged: _onQueryChanged,
              style: const TextStyle(fontSize: 16, color: Color(0xFF000000)),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, size: 18),
                filled: true,
                fillColor: focused
                    ? const Color(0xFFF8FBE3)
                    : const Color(0xFFF4F2EF),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: focused
                        ? const Color(0xFF8EA500)
                        : const Color(0xFF848A89),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF848A89)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFF8EA500),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: TwoGoLoadingIndicator(),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: const TextStyle(fontSize: 14)),
            )
          else if (_results.isNotEmpty)
            Container(
              height: 224,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFDEE0E0)),
              ),
              child: ListView.builder(
                itemCount: _results.length,
                itemBuilder: (context, index) {
                  final place = _results[index];
                  return InkWell(
                    onTap: () => _pick(place),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 10, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            place.name,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Color(0xFF353838),
                            ),
                          ),
                          Text(
                            place.country,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF848A89),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _DestinationRow extends StatelessWidget {
  const _DestinationRow({
    required this.label,
    required this.trailing,
    required this.onTap,
    this.leadingIcon,
  });

  final String label;
  final Widget trailing;
  final VoidCallback onTap;
  final Widget? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TwoGoSpacing.md,
          vertical: TwoGoSpacing.md,
        ),
        child: Row(
          children: [
            if (leadingIcon != null) ...[
              leadingIcon!,
              const SizedBox(width: TwoGoSpacing.xs),
            ],
            Text(
              label,
              style: TwoGoTypography.bodyMedium.copyWith(
                color: FormCourseTokens.label,
              ),
            ),
            const SizedBox(width: TwoGoSpacing.sm),
            Expanded(child: trailing),
          ],
        ),
      ),
    );
  }
}
