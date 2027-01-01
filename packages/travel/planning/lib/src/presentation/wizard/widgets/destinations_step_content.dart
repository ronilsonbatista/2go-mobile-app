import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_places/places.dart';
import '../../../domain/destination_picker_dates.dart';
import '../../../domain/models/planning_destination.dart';
import '../../../domain/models/planning_highlighted_destination.dart';
import '../form_course_tokens.dart';
import 'destination_card_widget.dart';
import 'highlighted_destinations_strip.dart';

class DestinationsStepContent extends StatefulWidget {
  final List<PlanningDestination> destinations;
  final SearchPlacesUseCase? searchPlacesUseCase;
  final List<PlanningHighlightedDestination> highlightedDestinations;
  final ValueChanged<PlanningDestination> onDestinationChanged;
  final VoidCallback onAddDestination;
  final ValueChanged<int> onRemoveDestination;
  final ValueChanged<bool>? onDatePickerChanged;

  const DestinationsStepContent({
    super.key,
    required this.destinations,
    this.searchPlacesUseCase,
    this.highlightedDestinations = const [],
    required this.onDestinationChanged,
    required this.onAddDestination,
    required this.onRemoveDestination,
    this.onDatePickerChanged,
  });

  @override
  State<DestinationsStepContent> createState() =>
      _DestinationsStepContentState();
}

class _DestinationsStepContentState extends State<DestinationsStepContent> {
  var _pickerOpen = false;

  bool get _destinationEmpty =>
      widget.destinations.isEmpty ||
      widget.destinations.every((d) => d.name.trim().isEmpty);

  void _applyHighlighted(PlanningHighlightedDestination highlighted) {
    final index = widget.destinations.indexWhere((d) => d.name.trim().isEmpty);
    final targetIndex = index < 0 ? 0 : index;
    final current = widget.destinations[targetIndex];
    widget.onDestinationChanged(
      current.copyWith(
        providerPlaceId: highlighted.providerPlaceId,
        name: highlighted.name,
        city: highlighted.name,
        country: highlighted.country,
        coverImage: highlighted.imageUrl ?? highlighted.fallbackImageUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Match course PDF page gutter (Form Onde / Age frames).
      padding: const EdgeInsets.symmetric(
        horizontal: FormCourseTokens.pageGutter,
      ),
      child: Column(
        children: [
          ...widget.destinations.asMap().entries.map((entry) {
            final index = entry.key;
            final dest = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DestinationCardWidget(
                index: index,
                destination: dest,
                canRemove: widget.destinations.length > 1,
                searchPlacesUseCase: widget.searchPlacesUseCase,
                previousDestinationEnd: previousDestinationEnd(
                  widget.destinations,
                  index,
                ),
                onChanged: (updated) => widget.onDestinationChanged(updated),
                onRemove: () => widget.onRemoveDestination(index),
                onPickerChanged: (open) {
                  if (_pickerOpen == open) return;
                  setState(() => _pickerOpen = open);
                  widget.onDatePickerChanged?.call(open);
                },
              ),
            );
          }),
          if (!_pickerOpen && _destinationEmpty) ...[
            const SizedBox(height: 34),
            HighlightedDestinationsStrip(
              destinations: widget.highlightedDestinations,
              onSelected: _applyHighlighted,
            ),
          ],
          if (!_pickerOpen && !_destinationEmpty) ...[
            const SizedBox(height: TwoGoSpacing.xs),
            InkWell(
              onTap: widget.onAddDestination,
              borderRadius: BorderRadius.circular(TwoGoRadius.medium),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: TwoGoSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('🌎', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: TwoGoSpacing.sm),
                    Flexible(
                      child: Text(
                        'Deseja adicionar mais um destino?',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TwoGoTypography.bodyMedium.copyWith(
                          color: FormCourseTokens.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: TwoGoSpacing.lg),
        ],
      ),
    );
  }
}
