import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../../domain/day_split.dart';
import '../../../domain/models/planning_preview.dart';

/// Horizontal day pills — selected black, locked grey + padlock.
class PlanningPreviewDayChips extends StatefulWidget {
  const PlanningPreviewDayChips({
    super.key,
    required this.preview,
    required this.selectedDayNumber,
    required this.onSelectDay,
    this.splitDates = const {},
    this.selectedHalf,
    this.onSelectHalf,
  });

  final PlanningPreview preview;
  final int selectedDayNumber;
  final ValueChanged<int> onSelectDay;
  final Set<String> splitDates;
  final String? selectedHalf;
  final void Function(int dayNumber, String half)? onSelectHalf;

  @override
  State<PlanningPreviewDayChips> createState() =>
      _PlanningPreviewDayChipsState();

  /// e.g. `Sáb 25/07` from ISO date; falls back to `Dia N`.
  static String formatDayChipLabel(String? isoDate, int dayNumber) {
    final parsed = isoDate == null ? null : DateTime.tryParse(isoDate.trim());
    if (parsed == null) return 'Dia $dayNumber';
    const weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    final wd = weekdays[parsed.weekday - 1];
    final dd = parsed.day.toString().padLeft(2, '0');
    final mm = parsed.month.toString().padLeft(2, '0');
    return '$wd $dd/$mm';
  }
}

class _PlanningPreviewDayChipsState extends State<PlanningPreviewDayChips> {
  /// Transfer days start whole, as in Mjultimos Destinos.pdf.
  /// The arrow opens Tarde/Noite, the state drawn in Mjultimos Destinos-1.pdf.
  /// Neither PDF draws the control that switches the strip; the arrow is the
  /// only control that sits on the transfer in both frames.
  final Set<String> _expanded = {};

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final selectedDayNumber = widget.selectedDayNumber;
    final splitDates = widget.splitDates;
    final selectedHalf = widget.selectedHalf;
    final onSelectDay = widget.onSelectDay;
    final onSelectHalf = widget.onSelectHalf;
    final entries = <_DayEntry>[
      ...preview.visibleDays.map(
        (d) => _DayEntry(dayNumber: d.dayNumber, date: d.date, locked: false),
      ),
      ...preview.lockedDays.map(
        (d) => _DayEntry(dayNumber: d.dayNumber, date: d.date, locked: true),
      ),
    ]..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));

    String destinationOf(int dayNumber) {
      for (final day in preview.visibleDays) {
        if (day.dayNumber == dayNumber) return day.destination.trim();
      }
      for (final day in preview.lockedDays) {
        if (day.dayNumber == dayNumber) return day.destination.trim();
      }
      return '';
    }

    bool destinationChangesAfter(int index) {
      if (index < 0 || index + 1 >= entries.length) return false;
      final current = entries[index];
      final next = entries[index + 1];
      if (current.locked || next.locked) return false;
      final from = destinationOf(current.dayNumber).toLowerCase();
      final to = destinationOf(next.dayNumber).toLowerCase();
      return from.isNotEmpty && to.isNotEmpty && from != to;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.symmetric(vertical: TwoGoSpacing.xxs),
      child: Row(
        children: [
          for (var index = 0; index < entries.length; index++) ...[
            ..._chipsFor(
              entry: entries[index],
              selectedDayNumber: selectedDayNumber,
              selectedHalf: selectedHalf,
              splitDates: splitDates,
              onSelectDay: onSelectDay,
              onSelectHalf: onSelectHalf,
              showDayChangeArrow: destinationChangesAfter(index) &&
                  !splitDates.contains(
                    dayDateKey(entries[index].date) ?? '',
                  ),
            ),
            const SizedBox(width: TwoGoSpacing.sm),
          ],
        ],
      ),
    );
  }

  List<Widget> _chipsFor({
    required _DayEntry entry,
    required int selectedDayNumber,
    required String? selectedHalf,
    required Set<String> splitDates,
    required ValueChanged<int> onSelectDay,
    required void Function(int dayNumber, String half)? onSelectHalf,
    required bool showDayChangeArrow,
  }) {
    final dateKey = dayDateKey(entry.date) ?? '';
    final split = !entry.locked && splitDates.contains(dateKey);
    if (split && _expanded.contains(dateKey)) {
      return [
        _DayChip(
          label:
              '${PlanningPreviewDayChips.formatDayChipLabel(entry.date, entry.dayNumber)} (Tarde)',
          selected:
              entry.dayNumber == selectedDayNumber && selectedHalf != 'noite',
          locked: false,
          onTap: () {
            onSelectDay(entry.dayNumber);
            onSelectHalf?.call(entry.dayNumber, 'tarde');
          },
        ),
        const SizedBox(width: TwoGoSpacing.sm),
        const _TransferArrow(),
        const SizedBox(width: TwoGoSpacing.sm),
        _DayChip(
          label:
              '${PlanningPreviewDayChips.formatDayChipLabel(entry.date, entry.dayNumber)} (Noite)',
          selected:
              entry.dayNumber == selectedDayNumber && selectedHalf == 'noite',
          locked: false,
          onTap: () {
            onSelectDay(entry.dayNumber);
            onSelectHalf?.call(entry.dayNumber, 'noite');
          },
        ),
      ];
    }
    if (split) {
      return [
        _DayChip(
          label: PlanningPreviewDayChips.formatDayChipLabel(
            entry.date,
            entry.dayNumber,
          ),
          selected: entry.dayNumber == selectedDayNumber,
          locked: false,
          onTap: () => onSelectDay(entry.dayNumber),
        ),
        const SizedBox(width: TwoGoSpacing.sm),
        _TransferArrow(
          onTap: () => setState(() => _expanded.add(dateKey)),
        ),
      ];
    }
    return [
      _DayChip(
        label: PlanningPreviewDayChips.formatDayChipLabel(
          entry.date,
          entry.dayNumber,
        ),
        selected: entry.dayNumber == selectedDayNumber,
        locked: entry.locked,
        onTap: () => onSelectDay(entry.dayNumber),
      ),
      if (showDayChangeArrow) ...[
        const SizedBox(width: TwoGoSpacing.sm),
        const _TransferArrow(),
      ],
    ];
  }
}

class _DayEntry {
  const _DayEntry({
    required this.dayNumber,
    required this.date,
    required this.locked,
  });

  final int dayNumber;
  final String? date;
  final bool locked;
}

class _TransferArrow extends StatelessWidget {
  const _TransferArrow({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFBAD300),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.arrow_forward, size: 16, color: Colors.black),
    );
    if (onTap == null) return circle;
    return GestureDetector(
      key: const Key('transfer-arrow'),
      onTap: onTap,
      child: circle,
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final fg = selected ? const Color(0xFFFFFFFF) : const Color(0xFF353838);

    return Material(
      color: bg,
      shape: StadiumBorder(
        side: selected
            ? BorderSide.none
            : const BorderSide(color: Color(0xFFB2B0AD)),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: SizedBox(
          height: 40,
          child: Padding(
            // Selected chip keeps the PDF inset of 16. Locked chips use 12 so
            // the padlock still fits and the third chip stays on a 393 pt screen.
            padding: EdgeInsets.symmetric(horizontal: locked ? 12 : 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TwoGoTypography.labelMedium.copyWith(
                    color: fg,
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (locked) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.lock_rounded,
                    size: 13,
                    color: selected
                        ? TwoGoColors.contentInverse
                        : TwoGoColors.neutral500,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
