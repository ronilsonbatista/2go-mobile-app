import 'package:flutter/material.dart';

import '../wizard/form_course_tokens.dart';

/// Layout Form - Mensagem. Shown when the new dates change the trip length.
class DiscountDurationSheet extends StatelessWidget {
  const DiscountDurationSheet({super.key});

  static Future<bool> show(BuildContext context) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.733),
      builder: (ctx) => const DiscountDurationSheet(),
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(32, 20, 24, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Material(
                color: const Color(0xFFF4F2EF),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context, false),
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(Icons.close, size: 18),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text.rich(
              TextSpan(
                style: TextStyle(
                  fontSize: 20,
                  height: 28 / 20,
                ),
                children: [
                  TextSpan(
                    text:
                        'O desconto vale apenas para alterar as datas, mantendo a mesma duração da viagem.\n',
                    style: TextStyle(color: Color(0xFF000000)),
                  ),
                  TextSpan(
                    text:
                        'Outras alterações criarão um novo roteiro, retornando ao valor original. Deseja continuar?',
                    style: TextStyle(color: Color(0xFF353838)),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 338,
              height: 52,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: FormCourseTokens.lime,
                  foregroundColor: FormCourseTokens.black,
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Continuar, e criar um novo roteiro'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Cancelar',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF111111),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
