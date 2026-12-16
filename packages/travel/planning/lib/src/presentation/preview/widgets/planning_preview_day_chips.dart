import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../../domain/day_split.dart';
import '../../../domain/models/planning_preview.dart';

/// Horizontal day pills — selected black, locked grey + padlock.
class PlanningPreviewDayChips extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final entries = <_DayEntry>[
      ...preview.visibleDays.map(
        (d) => _DayEntry(
          dayNumber: d.dayNumber,
          date: d.date,
          locked: false,
        ),
      ),
      ...preview.lockedDays.map(
        (d) => _DayEntry(
          dayNumber: d.dayNumber,
          date: d.date,
          locked: true,
        ),
      ),
    ]..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: TwoGoSpacing.xxs),
      child: Row(
        children: [
          for (final entry in entries) ...[
            if (!entry.locked &&
                splitDates.contains(dayDateKey(entry.date) ?? '')) ...[
              _DayChip(
                label:
                    '${formatDayChipLabel(entry.date, entry.dayNumber)} (Tarde)',
                selected: entry.dayNumber == selectedDayNumber &&
                    selectedHalf != 'noite',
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
                    '${formatDayChipLabel(entry.date, entry.dayNumber)} (Noite)',
                selected: entry.dayNumber == selectedDayNumber &&
                    selectedHalf == 'noite',
                locked: false,
                onTap: () {
                  onSelectDay(entry.dayNumber);
                  onSelectHalf?.call(entry.dayNumber, 'noite');
                },
              ),
            ] else
              _DayChip(
                label: formatDayChipLabel(entry.date, entry.dayNumber),
                selected: entry.dayNumber == selectedDayNumber,
                locked: entry.locked,
                onTap: () => onSelectDay(entry.dayNumber),
              ),
            const SizedBox(width: TwoGoSpacing.sm),
          ],
        ],
      ),
    );
  }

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
  const _TransferArrow();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFBAD300),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.arrow_forward, size: 16, color: Colors.black),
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
            : const BorderSide(color: Color(0xFFC7C4C1)),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: SizedBox(
          height: 40,
          child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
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
                  color: selected ? TwoGoColors.contentInverse : TwoGoColors.neutral500,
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
