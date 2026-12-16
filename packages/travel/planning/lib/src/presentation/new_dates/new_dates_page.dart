import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../domain/models/new_dates_seed.dart';
import 'discount_duration_sheet.dart';
import '../../domain/models/planning_destination.dart';
import '../wizard/form_course_tokens.dart';
import '../wizard/widgets/destination_datetime_sheet.dart';
import '../wizard/widgets/place_thumb.dart';
import '../wizard/widgets/planning_step_footer.dart';
import '../wizard/widgets/planning_step_header.dart';
import '../wizard/widgets/review_step_content.dart';

/// “Defina as novas datas” / “Confira as novas datas” (layouts Form - Onde - novo).
class NewDatesPage extends StatefulWidget {
  const NewDatesPage({
    super.key,
    required this.seed,
    required this.onExit,
    required this.onConfirm,
  });

  final NewDatesSeed seed;
  final VoidCallback onExit;

  /// Called on review Continuar with destinations that already have the new dates.
  final Future<void> Function(List<PlanningDestination> destinations) onConfirm;

  @override
  State<NewDatesPage> createState() => _NewDatesPageState();
}

enum _DatePicker { none, arrival, departure }

class _NewDatesPageState extends State<NewDatesPage> {
  var _step = 1;
  var _picker = _DatePicker.none;
  String? _arrivalDate;
  String? _arrivalTime;
  String? _departureDate;
  String? _departureTime;
  var _submitting = false;
  String? _error;

  bool get _datesReady =>
      (_arrivalDate ?? '').isNotEmpty &&
      (_arrivalTime ?? '').isNotEmpty &&
      (_departureDate ?? '').isNotEmpty &&
      (_departureTime ?? '').isNotEmpty;

  PlanningDestination get _primary => widget.seed.destinations.first;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FormCourseTokens.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: PlanningStepHeader(
                currentStep: _step,
                totalSteps: 2,
                title: _step == 1
                    ? 'Defina as novas datas'
                    : 'Confira as novas datas',
                onBack: _onBack,
              ),
            ),
            Expanded(
              child: _step == 1 ? _buildDatesStep() : _buildReviewStep(),
            ),
            if (_picker == _DatePicker.none)
              PlanningStepFooter(
                enabled: _step == 1 ? _datesReady : !_submitting,
                loading: _submitting,
                onPressed: _step == 1 ? () => _goToReview() : _confirm,
              ),
          ],
        ),
      ),
    );
  }

  void _onBack() {
    if (_picker != _DatePicker.none) {
      setState(() => _picker = _DatePicker.none);
      return;
    }
    if (_step == 2) {
      setState(() => _step = 1);
      return;
    }
    widget.onExit();
  }

  Future<void> _goToReview() async {
    if (!_datesReady) return;
    final originalDays = widget.seed.originalDayCount;
    final newDays = NewDatesSeed.inclusiveDayCount(_arrivalDate, _departureDate);
    final durationChanged =
        originalDays != null && newDays != null && originalDays != newDays;
    if (durationChanged) {
      final proceed = await DiscountDurationSheet.show(context);
      if (!proceed || !mounted) return;
    }
    setState(() {
      _step = 2;
      _error = null;
    });
  }

  Future<void> _confirm() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onConfirm(_destinationsWithNewDates());
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  List<PlanningDestination> _destinationsWithNewDates() {
    final source = widget.seed.destinations;
    if (source.isEmpty) return const [];
    final oldStart = DateTime.tryParse(
      widget.seed.originalArrivalDate ?? source.first.arrivalDate,
    );
    final newStart = DateTime.tryParse(_arrivalDate ?? '');
    final delta = (oldStart != null && newStart != null)
        ? DateTime(newStart.year, newStart.month, newStart.day)
            .difference(DateTime(oldStart.year, oldStart.month, oldStart.day))
            .inDays
        : 0;

    return [
      for (var i = 0; i < source.length; i++)
        source[i].copyWith(
          arrivalDate: i == 0
              ? _arrivalDate
              : _shiftDate(source[i].arrivalDate, delta),
          arrivalTime: i == 0 ? _arrivalTime : source[i].arrivalTime,
          departureDate: i == source.length - 1
              ? _departureDate
              : _shiftDate(source[i].departureDate, delta),
          departureTime:
              i == source.length - 1 ? _departureTime : source[i].departureTime,
        ),
    ];
  }

  String _shiftDate(String iso, int deltaDays) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final shifted = DateTime(parsed.year, parsed.month, parsed.day)
        .add(Duration(days: deltaDays));
    final month = shifted.month.toString().padLeft(2, '0');
    final day = shifted.day.toString().padLeft(2, '0');
    return '${shifted.year}-$month-$day';
  }

  Widget _buildDatesStep() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      children: [
        _LockedDestinationCard(destination: _primary),
        const SizedBox(height: 12),
        if (_picker == _DatePicker.none) _DateRows(
          arrivalLabel: _formatLong(_arrivalDate, _arrivalTime),
          departureLabel: _formatLong(_departureDate, _departureTime),
          onArrival: () => setState(() => _picker = _DatePicker.arrival),
          onDeparture: _arrivalDate == null
              ? null
              : () => setState(() => _picker = _DatePicker.departure),
        ),
        if (_picker != _DatePicker.none) _InlineDatePicker(
          pickingArrival: _picker == _DatePicker.arrival,
          arrivalLabel: _formatLong(_arrivalDate, _arrivalTime),
          initialDate: _picker == _DatePicker.arrival
              ? (DateTime.tryParse(_arrivalDate ?? '') ??
                  DateTime.now().add(const Duration(days: 7)))
              : (DateTime.tryParse(_departureDate ?? '') ??
                  DateTime.tryParse(_arrivalDate ?? '') ??
                  DateTime.now()),
          firstDate: _picker == _DatePicker.departure
              ? (DateTime.tryParse(_arrivalDate ?? '') ?? DateTime.now())
              : DateTime.now(),
          initialTime: _picker == _DatePicker.arrival
              ? (_arrivalTime ?? '09:00')
              : (_departureTime ?? '23:00'),
          onCancel: () => setState(() => _picker = _DatePicker.none),
          onPicked: (selection) {
            final iso = selection.date.toIso8601String().split('T').first;
            setState(() {
              if (_picker == _DatePicker.arrival) {
                _arrivalDate = iso;
                _arrivalTime = selection.time;
                _picker = _DatePicker.departure;
              } else {
                _departureDate = iso;
                _departureTime = selection.time;
                _picker = _DatePicker.none;
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildReviewStep() {
    final destinations = _destinationsWithNewDates();
    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 24),
      children: [
        if (!widget.seed.hasTravelers ||
            !widget.seed.hasInterests ||
            !widget.seed.hasBudget ||
            !widget.seed.hasActivityWindow)
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              'Esta viagem não trouxe viajantes, interesses ou estilo. '
              'O roteiro novo só pode ser gerado com essas respostas.',
              style: TextStyle(fontSize: 14, color: Color(0xFF5C6160)),
            ),
          ),
        ReviewStepContent(
          destinations: destinations,
          travelers: widget.seed.travelers,
          interests: widget.seed.interests,
          activityWindow: widget.seed.activityWindow,
          budgetLevel: widget.seed.budgetLevel,
          showEditHint: false,
          showBudgetLabel: false,
          onEditSection: (_) {},
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text(
              _error!,
              style: TwoGoTypography.bodyMedium.copyWith(
                color: TwoGoColors.feedbackError,
              ),
            ),
          ),
      ],
    );
  }

  String _formatLong(String? iso, String? time) {
    if (iso == null || iso.isEmpty) return 'Selecionar';
    final date = DateTime.tryParse(iso);
    if (date == null) return 'Selecionar';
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
    final datePart = '${date.day} de ${months[date.month - 1]}';
    final clock = (time ?? '').trim();
    if (clock.isEmpty) return datePart;
    final parts = clock.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? parts[1] : '00';
    final timePart = minute == '00' ? '$hour:00' : '$hour:$minute';
    return '$datePart - $timePart';
  }
}

class _LockedDestinationCard extends StatelessWidget {
  const _LockedDestinationCard({required this.destination});

  final PlanningDestination destination;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: FormCourseTokens.surface,
        borderRadius: BorderRadius.circular(FormCourseTokens.cardRadius),
      ),
      child: Row(
        children: [
          const Text(
            'Onde',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF858A89),
            ),
          ),
          const Spacer(),
          Text(
            destination.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111111),
            ),
          ),
          const SizedBox(width: 8),
          PlaceThumb(
            iconUrl: destination.coverImage,
            placeName: destination.name,
            size: 36,
          ),
        ],
      ),
    );
  }
}

class _DateRows extends StatelessWidget {
  const _DateRows({
    required this.arrivalLabel,
    required this.departureLabel,
    required this.onArrival,
    required this.onDeparture,
  });

  final String arrivalLabel;
  final String departureLabel;
  final VoidCallback onArrival;
  final VoidCallback? onDeparture;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: FormCourseTokens.surface,
        borderRadius: BorderRadius.circular(FormCourseTokens.cardRadius),
      ),
      child: Column(
        children: [
          _DateRow(label: 'Chegada', value: arrivalLabel, onTap: onArrival),
          const Divider(height: 1, color: Color(0xFFF4F2EF)),
          _DateRow(
            label: 'Partida',
            value: departureLabel,
            onTap: onDeparture,
          ),
        ],
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final selected = value != 'Selecionar';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 16, color: Color(0xFF858A89)),
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? const Color(0xFF111111)
                    : const Color(0xFF858A89),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineDatePicker extends StatelessWidget {
  const _InlineDatePicker({
    required this.pickingArrival,
    required this.arrivalLabel,
    required this.initialDate,
    required this.firstDate,
    required this.initialTime,
    required this.onCancel,
    required this.onPicked,
  });

  final bool pickingArrival;
  final String arrivalLabel;
  final DateTime initialDate;
  final DateTime firstDate;
  final String initialTime;
  final VoidCallback onCancel;
  final ValueChanged<DestinationDateTimeSelection> onPicked;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final first = DateTime(firstDate.year, firstDate.month, firstDate.day);
    final initial = initialDate.isBefore(first) ? first : initialDate;
    return Column(
      children: [
        if (!pickingArrival)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: FormCourseTokens.surface,
              borderRadius: BorderRadius.circular(FormCourseTokens.cardRadius),
            ),
            child: _DateRow(
              label: 'Chegada',
              value: arrivalLabel,
              onTap: null,
            ),
          ),
        SizedBox(
          height: DestinationDateTimeSheet.panelHeight,
          child:           DestinationDateTimeSheet(
            initialDate: initial,
            firstDate: first.isBefore(DateTime(today.year, today.month, today.day))
                ? DateTime(today.year, today.month, today.day)
                : first,
            lastDate: today.add(const Duration(days: 730)),
            initialTime: initialTime,
            primaryLabel: pickingArrival ? 'Próximo' : 'Salvar',
            secondaryLabel: pickingArrival ? 'Fechar' : 'Voltar',
            title: pickingArrival ? 'Chegada' : 'Partida',
            onConfirm: onPicked,
            onCancel: onCancel,
          ),
        ),
      ],
    );
  }
}
