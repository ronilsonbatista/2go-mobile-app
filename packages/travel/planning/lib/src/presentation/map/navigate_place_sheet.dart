import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// iOS action sheet from layout Mapa_ Navegar.
class NavigatePlaceSheet extends StatelessWidget {
  const NavigatePlaceSheet({
    super.key,
    required this.address,
    this.latitude,
    this.longitude,
    this.onOpenUrl,
  });

  final String? address;
  final double? latitude;
  final double? longitude;
  final ValueChanged<Uri>? onOpenUrl;

  static Future<void> show(
    BuildContext context, {
    required String? address,
    double? latitude,
    double? longitude,
    ValueChanged<Uri>? onOpenUrl,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      // Composed scrim on the PDF is #444443. Backdrop under the sheet is not
      // separable, so the scrim is black at the opacity that paints that gray
      // over white. Recorded as a measurement limitation.
      barrierColor: Colors.black.withValues(alpha: 0.733),
      builder: (ctx) => NavigatePlaceSheet(
        address: address,
        latitude: latitude,
        longitude: longitude,
        onOpenUrl: onOpenUrl,
      ),
    );
  }

  String? get _query {
    final text = address?.trim();
    if (text != null && text.isNotEmpty) return text;
    if (latitude != null && longitude != null) return '$latitude,$longitude';
    return null;
  }

  Future<void> _copy(BuildContext context) async {
    final text = address?.trim();
    if (text == null || text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) Navigator.pop(context);
  }

  void _open(BuildContext context, Uri uri) {
    Navigator.pop(context);
    onOpenUrl?.call(uri);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset > 32 ? bottomInset : 32),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFD8D8D8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const SizedBox(
                    height: 42.5,
                    child: Center(
                      child: Text(
                        'Selecione',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1,
                          color: Color(0xFF818181),
                        ),
                      ),
                    ),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 0.5,
                    color: Color(0xFFACACAB),
                  ),
                  _Action(
                    label: 'Copiar endereço',
                    onTap: () => _copy(context),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 0.5,
                    color: Color(0xFFACACAB),
                  ),
                  _Action(
                    label: 'Abrir no Maps',
                    onTap: query == null
                        ? null
                        : () => _open(
                            context,
                            Uri.parse(
                              'https://maps.apple.com/?q=${Uri.encodeComponent(query)}',
                            ),
                          ),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 0.5,
                    color: Color(0xFFACACAB),
                  ),
                  _Action(
                    label: 'Abrir no Google Maps',
                    onTap: query == null
                        ? null
                        : () => _open(
                            context,
                            Uri.parse(
                              'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: _Action(
                label: 'Cancelar',
                bold: true,
                onTap: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onTap, this.bold = false});

  final String label;
  final VoidCallback? onTap;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 20,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              color: const Color(0xFF0078FF),
            ),
          ),
        ),
      ),
    );
  }
}
