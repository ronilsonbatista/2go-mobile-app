import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import '../form_course_tokens.dart';

/// Result of the Onde Chegada / Partida sheet (calendar + hour pills).
class DestinationDateTimeSelection {
  const DestinationDateTimeSelection({required this.date, required this.time});

  final DateTime date;

  /// `HH:mm` (hour on the hour).
  final String time;
}

/// Course date+time panel: month calendar + horizontal **Horário previsto**
/// hour pills (selected = black fill / white label).
///
/// Presented via [showGeneralDialog] at a **fixed height** with fade + short
/// slide — never as a bottom sheet that grows while laying out.
class DestinationDateTimeSheet extends StatefulWidget {
  const DestinationDateTimeSheet({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.initialTime,
    required this.primaryLabel,
    required this.secondaryLabel,
    this.title,
    this.onConfirm,
    this.onCancel,
    this.embedded = false,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String initialTime;
  final String primaryLabel;
  final String secondaryLabel;

  /// When set, the panel is drawn on the page instead of inside a dialog.
  final String? title;
  final ValueChanged<DestinationDateTimeSelection>? onConfirm;
  final VoidCallback? onCancel;

  /// Drawn as its own card under Onde, as in Form - Onde-2 and Onde-4.
  /// Actions sit below that card. No floating shadow.
  final bool embedded;

  /// Calendar card height on Form - Onde-2.pdf.
  static const double calendarCardHeight = 464;

  /// Hours `00:00` … `23:00` for the horizontal pill strip.
  static const hourOptions = <String>[
    '00:00',
    '01:00',
    '02:00',
    '03:00',
    '04:00',
    '05:00',
    '06:00',
    '07:00',
    '08:00',
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
    '19:00',
    '20:00',
    '21:00',
    '22:00',
    '23:00',
  ];

  /// Fixed panel height so open animation never morphs size (Form-Onde).
  static const double panelHeight = 560;

  static Future<DestinationDateTimeSelection?> show(
    BuildContext context, {
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
    required String initialTime,
    required String primaryLabel,
    required String secondaryLabel,
  }) {
    return showGeneralDialog<DestinationDateTimeSelection>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        final media = MediaQuery.of(ctx);
        final height = panelHeight.clamp(420.0, media.size.height * 0.78);
        final bottomPad = media.padding.bottom;

        return SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                FormCourseTokens.pageGutter,
                0,
                FormCourseTokens.pageGutter,
                FormCourseTokens.pageGutter + bottomPad,
              ),
              child: SizedBox(
                height: height.toDouble(),
                width: double.infinity,
                child: DestinationDateTimeSheet(
                  initialDate: initialDate,
                  firstDate: firstDate,
                  lastDate: lastDate,
                  initialTime: initialTime,
                  primaryLabel: primaryLabel,
                  secondaryLabel: secondaryLabel,
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            // Short slide of the already-final-sized panel — no height grow.
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<DestinationDateTimeSheet> createState() =>
      _DestinationDateTimeSheetState();
}

class _DestinationDateTimeSheetState extends State<DestinationDateTimeSheet> {
  late DateTime _selectedDate;
  late String _selectedTime;
  final _hourScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _selectedDate = _clampDay(
      widget.initialDate,
      widget.firstDate,
      widget.lastDate,
    );
    _selectedTime = _normalizeHour(widget.initialTime);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
  }

  @override
  void dispose() {
    _hourScroll.dispose();
    super.dispose();
  }

  static DateTime _clampDay(DateTime value, DateTime first, DateTime last) {
    final day = DateTime(value.year, value.month, value.day);
    final min = DateTime(first.year, first.month, first.day);
    final max = DateTime(last.year, last.month, last.day);
    if (day.isBefore(min)) return min;
    if (day.isAfter(max)) return max;
    return day;
  }

  static String _normalizeHour(String raw) {
    final parts = raw.split(':');
    final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 9;
    final clamped = hour.clamp(0, 23);
    return '${clamped.toString().padLeft(2, '0')}:00';
  }

  void _scrollToSelected() {
    if (!_hourScroll.hasClients) return;
    final index = DestinationDateTimeSheet.hourOptions.indexOf(_selectedTime);
    if (index < 0) return;
    // Approximate pill width + gap (~76).
    final start = (index - 2).clamp(
      0,
      DestinationDateTimeSheet.hourOptions.length - 1,
    );
    final offset = start * 72.0;
    _hourScroll.jumpTo(offset.clamp(0.0, _hourScroll.position.maxScrollExtent));
  }

  void _cancel() {
    final cancel = widget.onCancel;
    if (cancel != null) {
      cancel();
      return;
    }
    Navigator.of(context).pop();
  }

  void _confirm() {
    final selection = DestinationDateTimeSelection(
      date: _selectedDate,
      time: _selectedTime,
    );
    final confirm = widget.onConfirm;
    if (confirm != null) {
      confirm(selection);
      return;
    }
    Navigator.of(context).pop(selection);
  }

  Widget _actions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: Row(
        children: [
          TextButton(
            onPressed: _cancel,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              widget.secondaryLabel,
              style: const TextStyle(
                fontSize: 14,
                color: FormCourseTokens.black,
              ),
            ),
          ),
          const Spacer(),
          SizedBox(
            // Form - Onde-2.pdf: lime face 84×38, outer ring 88×42 (#95A425, 2 pt).
            // The stroke paints inside the box, so the box is the outer ring.
            width: widget.primaryLabel == 'Salvar' ? 71 : 88,
            height: widget.primaryLabel == 'Salvar' ? 38 : 42,
            child: FilledButton(
              onPressed: _confirm,
              style: FilledButton.styleFrom(
                backgroundColor: FormCourseTokens.lime,
                foregroundColor: FormCourseTokens.black,
                padding: EdgeInsets.zero,
                side: const BorderSide(color: Color(0xFF95A425), width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    widget.primaryLabel == 'Salvar' ? 19 : 21,
                  ),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontFamily: TwoGoTypography.fontFamily,
                ),
              ),
              child: Text(widget.primaryLabel),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendarBody() {
    final inset = widget.embedded ? 20.0 : FormCourseTokens.pageGutter;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          0,
          widget.embedded
              ? 17
              : FormCourseTokens.sheetTopPadding + TwoGoSpacing.sm,
          0,
          TwoGoSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.title != null) ...[
              Row(
                children: [
                  Text(
                    widget.title == 'Partida' ? '⏰' : '🗓️',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(width: TwoGoSpacing.xs),
                  Text(
                    widget.title!,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: FormCourseTokens.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TwoGoSpacing.sm),
            ],
            _CourseMonthCalendar(
              selected: _selectedDate,
              firstDate: widget.firstDate,
              lastDate: widget.lastDate,
              onSelected: (date) => setState(() => _selectedDate = date),
            ),
            const SizedBox(height: TwoGoSpacing.md),
            Row(
              children: [
                const Text('⏰', style: TextStyle(fontSize: 14)),
                const SizedBox(width: TwoGoSpacing.xs),
                const Text(
                  'Horário previsto',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: FormCourseTokens.black,
                  ),
                ),
              ],
            ),
            const SizedBox(height: TwoGoSpacing.sm),
            SingleChildScrollView(
              controller: _hourScroll,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final hour in DestinationDateTimeSheet.hourOptions) ...[
                    _HourPill(
                      label: hour,
                      selected: hour == _selectedTime,
                      onTap: () {
                        setState(() => _selectedTime = hour);
                      },
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: FormCourseTokens.surface,
      borderRadius: BorderRadius.circular(
        widget.embedded ? FormCourseTokens.destinationCardRadius : 11,
      ),
      clipBehavior: Clip.antiAlias,
      elevation: widget.embedded ? 0 : 8,
      shadowColor: Colors.black26,
      child: widget.embedded
          ? _calendarBody()
          : Column(
              children: [
                Expanded(child: _calendarBody()),
                Padding(
                  padding: const EdgeInsets.only(bottom: TwoGoSpacing.md),
                  child: _actions(),
                ),
              ],
            ),
    );
    if (!widget.embedded) return card;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: DestinationDateTimeSheet.calendarCardHeight,
          width: double.infinity,
          child: card,
        ),
        const SizedBox(height: 16),
        _actions(),
      ],
    );
  }
}

class _HourPill extends StatelessWidget {
  const _HourPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? FormCourseTokens.black : FormCourseTokens.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 66,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? FormCourseTokens.black
                  : FormCourseTokens.label.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: selected
                  ? FormCourseTokens.surface
                  : FormCourseTokens.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Month grid measured on Form - Onde-2.pdf and Form - Onde-4.pdf.
/// Day circle 36. Day and weekday size 16. Month size 18.
class _CourseMonthCalendar extends StatefulWidget {
  const _CourseMonthCalendar({
    required this.selected,
    required this.firstDate,
    required this.lastDate,
    required this.onSelected,
  });

  final DateTime selected;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onSelected;

  @override
  State<_CourseMonthCalendar> createState() => _CourseMonthCalendarState();
}

class _CourseMonthCalendarState extends State<_CourseMonthCalendar> {
  late DateTime _month;

  static const _months = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  @override
  void initState() {
    super.initState();
    _month = DateTime(widget.selected.year, widget.selected.month);
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _inRange(DateTime day) {
    final first = DateTime(
      widget.firstDate.year,
      widget.firstDate.month,
      widget.firstDate.day,
    );
    final last = DateTime(
      widget.lastDate.year,
      widget.lastDate.month,
      widget.lastDate.day,
    );
    return !day.isBefore(first) && !day.isAfter(last);
  }

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday % 7;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = <DateTime?>[
      for (var i = 0; i < firstWeekday; i++) null,
      for (var d = 1; d <= daysInMonth; d++)
        DateTime(_month.year, _month.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() {
                _month = DateTime(_month.year, _month.month - 1);
              }),
              icon: const Icon(Icons.chevron_left, color: Color(0xFF848A89)),
            ),
            Expanded(
              child: Text(
                '${_months[_month.month - 1]} ${_month.year}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: Color(0xFF353838)),
              ),
            ),
            IconButton(
              onPressed: () => setState(() {
                _month = DateTime(_month.year, _month.month + 1);
              }),
              icon: const Icon(Icons.chevron_right, color: Color(0xFF848A89)),
            ),
          ],
        ),
        Row(
          children: [
            for (final label in const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'])
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: Center(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFFB2B0AD),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var row = 0; row < cells.length ~/ 7; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: _dayCell(cells[row * 7 + col])),
            ],
          ),
      ],
    );
  }

  Widget _dayCell(DateTime? day) {
    if (day == null) {
      return const SizedBox(height: 40);
    }
    final enabled = _inRange(day);
    final selected = _sameDay(day, widget.selected);
    return SizedBox(
      height: 40,
      child: Center(
        child: GestureDetector(
          onTap: enabled ? () => widget.onSelected(day) : null,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF000000) : null,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 16,
                color: selected
                    ? const Color(0xFFFFFFFF)
                    : enabled
                    ? const Color(0xFF5C6160)
                    : const Color(0xFFB2B8B7),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
