import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

/// Empty lodging Detalhes sheet from layout Hopedagem Detalhes - Modal.
class EmptyLodgingDetailsSheet extends StatelessWidget {
  const EmptyLodgingDetailsSheet({super.key, this.onAddLodging});

  final VoidCallback? onAddLodging;

  static Future<void> show(BuildContext context, {VoidCallback? onAddLodging}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // PDF scrim composites to #444443. Backdrop is not separable.
      barrierColor: Colors.black.withValues(alpha: 0.733),
      builder: (ctx) => EmptyLodgingDetailsSheet(onAddLodging: onAddLodging),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: TwoGoRadius.sheetTop,
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Detalhes',
                  style: TextStyle(
                    fontSize: 24,
                    height: 30 / 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF353838),
                  ),
                ),
              ),
              Material(
                color: const Color(0xFFF4F2EF),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: Color(0xFF353838),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            height: 84,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFEBE9E6)),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F2EF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    'assets/lodging/hotel.png',
                    package: 'twogo_trips',
                    width: 24,
                    height: 24,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                const SizedBox(width: 16),
                const Text(
                  'Hospedagem',
                  style: TextStyle(
                    fontSize: 20,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF000000),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Adicionar hospedagem para estimar o deslocamento',
            style: TextStyle(
              fontSize: 14,
              height: 18 / 14,
              color: Color(0xFF848A89),
            ),
          ),
          const SizedBox(height: 33),
          SizedBox(
            height: 56,
            child: FilledButton(
              onPressed: () {
                Navigator.of(context).maybePop();
                onAddLodging?.call();
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFBAD300),
                foregroundColor: Colors.black,
                elevation: 0,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Adicionar hospedagem'),
            ),
          ),
        ],
      ),
    );
  }
}
