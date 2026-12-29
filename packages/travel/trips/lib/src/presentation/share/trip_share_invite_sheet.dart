import 'package:flutter/material.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_design_system/design_system.dart';

String _coreErrorMessage(Object error) {
  if (error is AppFailure) {
    final message = error.message.trim();
    if (message.isNotEmpty) return message;
  }
  final text = error.toString().trim();
  return text.isEmpty ? 'Não foi possível enviar o convite.' : text;
}

/// Bottom sheet: Nome + E-mail → Enviar roteiro (Core invite uses email only).
class TripShareInviteSheet extends StatefulWidget {
  const TripShareInviteSheet({
    super.key,
    required this.onSubmit,
    this.initialName = '',
    this.initialEmail = '',
  });

  final Future<void> Function({required String name, required String email})
  onSubmit;
  final String initialName;
  final String initialEmail;

  static Future<bool?> show(
    BuildContext context, {
    required Future<void> Function({
      required String name,
      required String email,
    })
    onSubmit,
  }) {
    return TwoGoBottomSheet.show<bool>(
      context,
      title: 'Compartilhar roteiro',
      titleFontSize: 24,
      titleColor: const Color(0xFF353838),
      child: TripShareInviteSheet(onSubmit: onSubmit),
    );
  }

  @override
  State<TripShareInviteSheet> createState() => _TripShareInviteSheetState();
}

class _TripShareInviteSheetState extends State<TripShareInviteSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  String? _nameError;
  String? _emailError;
  String? _submitError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _emailController = TextEditingController(text: widget.initialEmail);
    _nameController.addListener(_onChanged);
    _emailController.addListener(_onChanged);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (_nameError != null || _emailError != null || _submitError != null) {
      setState(() {
        _nameError = null;
        _emailError = null;
        _submitError = null;
      });
    } else {
      setState(() {});
    }
  }

  bool get _canSubmit {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    return name.isNotEmpty && email.isNotEmpty && !_submitting;
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    String? nameError;
    String? emailError;
    if (name.isEmpty) nameError = TwoGoErrorFeedback.requiredField;
    if (email.isEmpty) {
      emailError = TwoGoErrorFeedback.requiredField;
    } else if (!_looksLikeEmail(email)) {
      emailError = TwoGoErrorFeedback.invalidField;
    }
    if (nameError != null || emailError != null) {
      setState(() {
        _nameError = nameError;
        _emailError = emailError;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      await widget.onSubmit(name: name, email: email);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      // O toast pode ficar atrás do modal. O texto do Core fica no próprio sheet.
      if (mounted) {
        setState(() {
          _submitting = false;
          _submitError = _coreErrorMessage(error);
        });
      }
    }
  }

  static bool _looksLikeEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InviteField(
          label: 'Nome:',
          controller: _nameController,
          errorText: _nameError,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        _InviteField(
          label: 'E-mail:',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          errorText: _emailError,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (_canSubmit) _submit();
          },
        ),
        if (_submitError != null) ...[
          const SizedBox(height: 12),
          Text(
            _submitError!,
            style: const TextStyle(fontSize: 14, color: Color(0xFFC62F1B)),
          ),
        ],
        const SizedBox(height: TwoGoSpacing.lg),
        TwoGoButton(
          text: 'Enviar roteiro',
          height: 56,
          fontSize: 16,
          loading: _submitting,
          onPressed: _canSubmit ? _submit : null,
        ),
      ],
    );
  }
}

/// Field from Roma. - compartilhar - Modal.pdf: 354×52, fill #F4F2EF,
/// border #848A89, label 16. Corner walk on the 72 dpi render is about 10 pt.
class _InviteField extends StatelessWidget {
  const _InviteField({
    required this.label,
    required this.controller,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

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
        SizedBox(
          height: 52,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            onSubmitted: onSubmitted,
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
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: const TextStyle(fontSize: 12, color: Color(0xFFC62F1B)),
          ),
        ],
      ],
    );
  }
}
