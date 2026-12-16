import 'package:flutter/material.dart';
import '../../accessibility/twogo_touch_target.dart';
import '../../icons/twogo_icons.dart';
import '../../tokens/colors.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';

class TwoGoCounter extends StatelessWidget {
  final int value;
  final int min;
  final int? max;
  final ValueChanged<int>? onChanged;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;
  final String? label;
  final String? subtitle;

  const TwoGoCounter({
    super.key,
    required this.value,
    this.min = 0,
    this.max,
    this.onChanged,
    this.onIncrement,
    this.onDecrement,
    this.label,
    this.subtitle,
  });

  bool get canDecrement => value > min;
  bool get canIncrement => max == null || value < max!;

  void _handleDecrement() {
    if (!canDecrement) return;
    if (onDecrement != null) {
      onDecrement!();
    } else if (onChanged != null) {
      onChanged!(value - 1);
    }
  }

  void _handleIncrement() {
    if (!canIncrement) return;
    if (onIncrement != null) {
      onIncrement!();
    } else if (onChanged != null) {
      onChanged!(value + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLabel = label != null && label!.isNotEmpty;

    return Semantics(
      label: label,
      value: '$value',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (hasLabel)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label!,
                    style: TwoGoTypography.titleSmall.copyWith(
                      fontSize: 20,
                      color: const Color(0xFF000000),
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: TwoGoSpacing.xxs),
                    Text(
                      subtitle!,
                      style: TwoGoTypography.bodySmall.copyWith(
                        fontSize: 14,
                        color: const Color(0xFF848A89),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Course Age steppers: white circle + black − / + (refs e66a8526, b88c4ee4).
              // Design Age PDF: circles ≈ 31pt, value gap ≈ 12, count width ≈ 28.
              _StepperCircleButton(
                icon: TwoGoIcons.remove,
                enabled: canDecrement,
                onPressed: canDecrement ? _handleDecrement : null,
                semanticLabel: 'Diminuir',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TwoGoSpacing.sm,
                ),
                child: SizedBox(
                  width: 28,
                  child: Text(
                    '$value',
                    textAlign: TextAlign.center,
                    style: TwoGoTypography.titleMedium.copyWith(
                      fontSize: 20,
                      color: const Color(0xFF000000),
                    ),
                  ),
                ),
              ),
              _StepperCircleButton(
                icon: TwoGoIcons.add,
                enabled: canIncrement,
                onPressed: canIncrement ? _handleIncrement : null,
                semanticLabel: 'Aumentar',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// White circle + black +/− control used by Age (and other) count steppers.
class _StepperCircleButton extends StatelessWidget {
  const _StepperCircleButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
    required this.semanticLabel,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? TwoGoColors.neutral900 : TwoGoColors.contentDisabled;

    return TwoGoTouchTarget(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: semanticLabel,
        child: Material(
          color: TwoGoColors.neutral0,
          shape: const CircleBorder(),
          elevation: enabled ? 1 : 0,
          shadowColor: Colors.black26,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              // Design Age PDF measures ≈ 31pt; 32 keeps even logical pixels.
              width: 32,
              height: 32,
              child: Icon(icon, size: 18, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
