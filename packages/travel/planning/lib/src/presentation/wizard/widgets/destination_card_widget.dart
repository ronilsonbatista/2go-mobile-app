import 'dart:async';

import 'package:flutter/material.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_places/places.dart';
import '../../../domain/destination_picker_dates.dart';
import '../../../domain/models/planning_destination.dart';
import '../form_course_tokens.dart';
import 'destination_datetime_sheet.dart';
import 'place_thumb.dart';
import 'planning_course_sheet.dart';

enum _DatePicker { none, arrival, departure }

class DestinationCardWidget extends StatefulWidget {
  final int index;
  final PlanningDestination destination;
  final bool canRemove;
  final SearchPlacesUseCase? searchPlacesUseCase;
  final ValueChanged<PlanningDestination> onChanged;
  final VoidCallback? onRemove;
  final ValueChanged<bool>? onPickerChanged;

  /// End date of the previous destination. Later cards cannot pick this day
  /// or any earlier day.
  final DateTime? previousDestinationEnd;

  const DestinationCardWidget({
    super.key,
    required this.index,
    required this.destination,
    this.canRemove = false,
    this.searchPlacesUseCase,
    required this.onChanged,
    this.onRemove,
    this.onPickerChanged,
    this.previousDestinationEnd,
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
  _DatePicker _picker = _DatePicker.none;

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

  void _setPicker(_DatePicker picker) {
    setState(() => _picker = picker);
    widget.onPickerChanged?.call(picker != _DatePicker.none);
  }

  void _openArrival() {
    setState(() => _searching = false);
    _setPicker(_DatePicker.arrival);
  }

  void _openDeparture() {
    setState(() => _searching = false);
    _setPicker(_DatePicker.departure);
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

    return Column(
      children: [
        _DestinationSurface(
          child: Column(
            children: [
              SizedBox(
                height: hasName
                    ? FormCourseTokens.destinationFilledHeight
                    : FormCourseTokens.destinationRowHeight,
                child: _DestinationRow(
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
              ),
              if (_searching) _searchPanel(focused),
            ],
          ),
        ),
        if (_picker == _DatePicker.none) ...[
          const SizedBox(height: FormCourseTokens.destinationCardGap),
          _dateCard(label: 'Chegada', value: arrivalLabel, onTap: _openArrival),
          const SizedBox(height: FormCourseTokens.dateCardGap),
          _dateCard(
            label: 'Partida',
            value: departureLabel,
            onTap: _openDeparture,
          ),
        ] else ...[
          const SizedBox(height: FormCourseTokens.destinationCardGap),
          if (_picker == _DatePicker.departure) ...[
            _dateCard(
              label: 'Chegada',
              value: arrivalLabel,
              onTap: _openArrival,
            ),
            const SizedBox(height: FormCourseTokens.dateCardGap),
          ],
          DestinationDateTimeSheet(
            key: ValueKey(_picker),
            embedded: true,
            title: _picker == _DatePicker.arrival ? 'Chegada' : 'Partida',
            initialDate: _pickerInitialDate(),
            firstDate: _pickerFirstDate(),
            lastDate: DateTime.now().add(const Duration(days: 730)),
            initialTime: _picker == _DatePicker.arrival
                ? (destination.arrivalTime.isEmpty
                      ? '09:00'
                      : destination.arrivalTime)
                : (destination.departureTime.isEmpty
                      ? '23:00'
                      : destination.departureTime),
            primaryLabel: _picker == _DatePicker.arrival ? 'Próximo' : 'Salvar',
            secondaryLabel: _picker == _DatePicker.arrival
                ? 'Fechar'
                : 'Voltar',
            onCancel: () {
              if (_picker == _DatePicker.departure) {
                _setPicker(_DatePicker.arrival);
                return;
              }
              _setPicker(_DatePicker.none);
            },
            onConfirm: (picked) {
              final iso = picked.date.toIso8601String().split('T').first;
              if (_picker == _DatePicker.arrival) {
                widget.onChanged(
                  widget.destination.copyWith(
                    arrivalDate: iso,
                    arrivalTime: picked.time,
                  ),
                );
                _setPicker(_DatePicker.departure);
                return;
              }
              widget.onChanged(
                widget.destination.copyWith(
                  departureDate: iso,
                  departureTime: picked.time,
                ),
              );
              _setPicker(_DatePicker.none);
            },
          ),
        ],
      ],
    );
  }

  Widget _dateCard({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return _DestinationSurface(
      child: SizedBox(
        height: FormCourseTokens.destinationRowHeight,
        child: _DestinationRow(
          label: label,
          trailing: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TwoGoTypography.bodyMedium.copyWith(
              color: FormCourseTokens.black,
              fontWeight: FontWeight.w500,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  DateTime _pickerFirstDate() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final arrival = _picker == _DatePicker.departure
        ? DateTime.tryParse(widget.destination.arrivalDate)
        : null;
    return destinationPickerFirstDate(
      today: today,
      destinationIndex: widget.index,
      previousDestinationEnd: widget.previousDestinationEnd,
      currentArrival: arrival,
    );
  }

  DateTime _pickerInitialDate() {
    final raw = _picker == _DatePicker.arrival
        ? widget.destination.arrivalDate
        : widget.destination.departureDate;
    return destinationPickerInitialDate(
      firstDate: _pickerFirstDate(),
      destinationIndex: widget.index,
      pickingArrival: _picker == _DatePicker.arrival,
      rawDate: raw,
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

class _DestinationSurface extends StatelessWidget {
  const _DestinationSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: FormCourseTokens.surface,
        borderRadius: BorderRadius.circular(
          FormCourseTokens.destinationCardRadius,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _DestinationRow extends StatelessWidget {
  const _DestinationRow({
    required this.label,
    required this.trailing,
    required this.onTap,
  });

  final String label;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: double.infinity,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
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
      ),
    );
  }
}
