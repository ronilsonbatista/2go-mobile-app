import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import 'accommodation_candidate.dart';

/// Design: Endereço da hospedagem — CEP, logradouro, número, bairro.
Future<AccommodationCandidate?> showManualAddressSheet(BuildContext context) {
  return TwoGoBottomSheet.show<AccommodationCandidate>(
    context,
    title: 'Endereço da hospedagem',
    titleFontSize: 24,
    titleColor: const Color(0xFF353838),
    child: const _ManualAddressForm(),
  );
}

class _ManualAddressForm extends StatefulWidget {
  const _ManualAddressForm();

  @override
  State<_ManualAddressForm> createState() => _ManualAddressFormState();
}

class _ManualAddressFormState extends State<_ManualAddressForm> {
  final _zip = TextEditingController();
  final _street = TextEditingController();
  final _number = TextEditingController();
  final _neighborhood = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _zip.dispose();
    _street.dispose();
    _number.dispose();
    _neighborhood.dispose();
    super.dispose();
  }

  void _save() {
    final street = _street.text.trim();
    if (street.isEmpty) {
      setState(() => _error = 'Informe o logradouro.');
      return;
    }
    final number = _number.text.trim();
    final neighborhood = _neighborhood.text.trim();
    final zip = _zip.text.trim();
    final addressParts = <String>[
      if (number.isNotEmpty) '$street, $number' else street,
      if (neighborhood.isNotEmpty) neighborhood,
      if (zip.isNotEmpty) zip,
    ];
    Navigator.of(context).pop(
      AccommodationCandidate(
        name: street,
        address: addressParts.join(' · '),
        neighborhood: neighborhood.isEmpty ? null : neighborhood,
        zipCode: zip.isEmpty ? null : zip,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TwoGoSpacing.lg,
        0,
        TwoGoSpacing.lg,
        TwoGoSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              style: TwoGoTypography.bodySmall.copyWith(
                color: TwoGoColors.error,
              ),
            ),
            const SizedBox(height: TwoGoSpacing.sm),
          ],
          _ManualField(
            key: const Key('manual-zip'),
            label: 'Código postal',
            controller: _zip,
          ),
          const SizedBox(height: 17),
          _ManualField(
            key: const Key('manual-street'),
            label: 'Logradouro',
            controller: _street,
          ),
          const SizedBox(height: 17),
          LayoutBuilder(
            builder: (context, constraints) {
              final number = SizedBox(
                width: 100,
                child: _ManualField(
                  key: const Key('manual-number'),
                  label: 'Número',
                  controller: _number,
                ),
              );
              final neighborhood = _ManualField(
                key: const Key('manual-neighborhood'),
                label: 'Bairro',
                controller: _neighborhood,
              );
              if (constraints.maxWidth < 340) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    number,
                    const SizedBox(height: 17),
                    neighborhood,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  number,
                  const SizedBox(width: 24),
                  Expanded(child: neighborhood),
                ],
              );
            },
          ),
          const SizedBox(height: TwoGoSpacing.lg),
          TwoGoButton(
            text: 'Salvar endereço',
            height: 56,
            fontSize: 16,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

/// Field from Adcionar hotel - Manualmente.pdf: height 52, fill #F4F2EF,
/// border #848A89, label 16. Corner walk on the 72 dpi render is about 10 pt.
class _ManualField extends StatelessWidget {
  const _ManualField({
    super.key,
    required this.label,
    required this.controller,
  });

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 16, color: Color(0xFF5C6160)),
        ),
        const SizedBox(height: 11),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: TextField(
            controller: controller,
            style: const TextStyle(fontSize: 16, color: Color(0xFF353838)),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF4F2EF),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF848A89)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF848A89)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF848A89)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
