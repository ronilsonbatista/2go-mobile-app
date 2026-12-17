import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

/// White overlapping sheet with course CTAs (Home-9/10/11).
class HomeCtaSheet extends StatelessWidget {
  const HomeCtaSheet({
    required this.onCreateItinerary,
    required this.onAccessItineraries,
    this.topRadius = 36,
    super.key,
  });

  final VoidCallback onCreateItinerary;
  final VoidCallback onAccessItineraries;
  final double topRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F2EF),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(topRadius),
          topRight: Radius.circular(topRadius),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          TwoGoSpacing.lg,
          TwoGoSpacing.xl,
          TwoGoSpacing.lg,
          TwoGoSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SizedBox(
                width: 274,
                height: 56,
                child: FilledButton(
                  onPressed: onCreateItinerary,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF000000),
                    foregroundColor: TwoGoColors.neutral0,
                    shape: const StadiumBorder(),
                    textStyle: TwoGoTypography.labelLarge.copyWith(
                      fontFamily: TwoGoTypography.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Criar novo roteiro'),
                ),
              ),
            ),
            const SizedBox(height: TwoGoSpacing.md),
            Center(
              child: TextButton(
                onPressed: onAccessItineraries,
                style: TextButton.styleFrom(
                  foregroundColor: TwoGoColors.contentPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: TwoGoSpacing.md,
                    vertical: TwoGoSpacing.xs,
                  ),
                ),
                child: Text(
                  'Acessar roteiros',
                  style: TwoGoTypography.labelLarge.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF000000),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
