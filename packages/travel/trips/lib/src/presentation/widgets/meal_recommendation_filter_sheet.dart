import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../domain/meal_recommendation_filter.dart';

Future<MealRecommendationFilter?> showMealRecommendationFilterSheet(
  BuildContext context, {
  required MealRecommendationFilter initial,
  required List<String> locations,
}) {
  return showModalBottomSheet<MealRecommendationFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.733),
    builder: (ctx) => _MealFilterSheet(initial: initial, locations: locations),
  );
}

class _MealFilterSheet extends StatefulWidget {
  const _MealFilterSheet({required this.initial, required this.locations});

  final MealRecommendationFilter initial;
  final List<String> locations;

  @override
  State<_MealFilterSheet> createState() => _MealFilterSheetState();
}

class _MealFilterSheetState extends State<_MealFilterSheet> {
  late Set<String> _cuisines;
  late String? _location;
  late Set<String> _prices;

  @override
  void initState() {
    super.initState();
    _cuisines = {...widget.initial.cuisines};
    _location = widget.initial.location;
    _prices = {...widget.initial.priceLevels};
  }

  MealRecommendationFilter get _current => MealRecommendationFilter(
    cuisines: _cuisines,
    location: _location,
    priceLevels: _prices,
  );

  void _clear() {
    setState(() {
      _cuisines = {};
      _location = null;
      _prices = {};
    });
  }

  Future<void> _pickLocation() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: const Text('Todos'),
                onTap: () => Navigator.pop(ctx, ''),
              ),
              for (final location in widget.locations)
                ListTile(
                  title: Text(location),
                  onTap: () => Navigator.pop(ctx, location),
                ),
            ],
          ),
        );
      },
    );
    if (choice == null) return;
    setState(() => _location = choice.isEmpty ? null : choice);
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height - 106;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: TwoGoRadius.sheetTop,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filtrar por',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF000000),
                      ),
                    ),
                  ),
                  Material(
                    color: const Color(0xFFF4F2EF),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(Icons.close, size: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                children: [
                  const _SectionLabel('Tipo de comida'),
                  const SizedBox(height: 16),
                  for (final cuisine in MealRecommendationFilter.cuisineOptions)
                    _CheckRow(
                      label: cuisine,
                      checked: _cuisines.contains(cuisine),
                      onTap: () => setState(() {
                        if (!_cuisines.add(cuisine)) _cuisines.remove(cuisine);
                      }),
                    ),
                  const SizedBox(height: 28),
                  const _SectionLabel('Localização'),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _pickLocation,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F2EF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _location ?? 'Todos',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF000000),
                              ),
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down, size: 22),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const _SectionLabel('Valor'),
                  const SizedBox(height: 16),
                  for (final price in MealRecommendationFilter.priceOptions)
                    _CheckRow(
                      checked: _prices.contains(price.level),
                      onTap: () => setState(() {
                        if (!_prices.add(price.level)) {
                          _prices.remove(price.level);
                        }
                      }),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${price.level}  ',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF3A4088),
                              ),
                            ),
                            TextSpan(
                              text: price.label,
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF000000),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFEBE9E6)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Row(
                children: [
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _clear,
                        child: const Text(
                          'Limpar filtros',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF000000),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 112,
                    height: 38,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, _current),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFBAD300),
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.zero,
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFamily: TwoGoTypography.fontFamily,
                        ),
                      ),
                      child: const Text('Aplicar'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, color: Color(0xFF848A89)),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.checked,
    required this.onTap,
    this.label,
    this.child,
  });

  final bool checked;
  final VoidCallback onTap;
  final String? label;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: checked ? const Color(0xFFB3CB00) : Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: checked
                      ? const Color(0xFFB3CB00)
                      : const Color(0xFF848A89),
                ),
              ),
              child: checked
                  ? const Icon(Icons.check, size: 16, color: Colors.black)
                  : null,
            ),
            const SizedBox(width: 12),
            child ??
                Text(
                  label ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Color(0xFF000000),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
