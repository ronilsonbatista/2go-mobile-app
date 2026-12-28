import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../../domain/place_details_view_data.dart';
import '../place_details_tokens.dart';

/// Linha de crédito da foto livre: autor, licença e link.
class PlacePhotoCreditLine extends StatelessWidget {
  final PlacePhotoCredit? credit;
  final ValueChanged<Uri>? onOpenUrl;

  const PlacePhotoCreditLine({
    super.key,
    required this.credit,
    this.onOpenUrl,
  });

  @override
  Widget build(BuildContext context) {
    final value = credit;
    if (value == null || !value.hasCredit) return const SizedBox.shrink();

    final fileUri = _parse(value.fileUri);
    final licenseUri = _parse(value.licenseUri);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Text(
            value.label,
            style: TwoGoTypography.bodySmall.copyWith(
              fontSize: 12,
              color: PlaceDetailsTokens.muted,
              height: 1.3,
            ),
          ),
          if (fileUri != null)
            _CreditLink(
              label: 'Arquivo',
              onTap: onOpenUrl == null ? null : () => onOpenUrl!(fileUri),
            ),
          if (licenseUri != null)
            _CreditLink(
              label: 'Licença',
              onTap: onOpenUrl == null ? null : () => onOpenUrl!(licenseUri),
            ),
        ],
      ),
    );
  }

  Uri? _parse(String? raw) {
    final text = raw?.trim();
    if (text == null || text.isEmpty) return null;
    return Uri.tryParse(text);
  }
}

class _CreditLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _CreditLink({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Text(
        label,
        style: TwoGoTypography.bodySmall.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: PlaceDetailsTokens.ink,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}
