import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../domain/account_profile.dart';
import '../account_profile_cubit.dart';
import '../widgets/profile_back_button.dart';

/// Dados pessoais — layout from design. Prefills name/email/phone from
/// `GET /users/me`. Salvar calls `PATCH /users/me`.
class PersonalDataPage extends StatefulWidget {
  const PersonalDataPage({
    super.key,
    this.onBack,
    this.onSaved,
  });

  final VoidCallback? onBack;

  /// Fired after local save so Home can refresh greeting/avatar.
  final ValueChanged<AccountProfile>? onSaved;

  @override
  State<PersonalDataPage> createState() => _PersonalDataPageState();
}

class _PersonalDataPageState extends State<PersonalDataPage> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _cpf;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AccountProfileCubit>().state.profile;
    _name = TextEditingController(text: profile.displayName ?? '');
    _email = TextEditingController(text: profile.email);
    _phone = TextEditingController(text: profile.phone ?? '');
    _cpf = TextEditingController(text: profile.cpf ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _cpf.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = TwoGoErrorFeedback.requiredField);
      return;
    }
    setState(() => _nameError = null);
    final cubit = context.read<AccountProfileCubit>();
    final ok = await cubit.savePersonalData(
      displayName: name,
      phone: _phone.text,
      cpf: _cpf.text,
    );
    if (!mounted) return;
    if (!ok) {
      TwoGoSnackbar.show(
        context,
        message: cubit.state.errorMessage ?? 'Não foi possível salvar.',
        variant: TwoGoSnackbarVariant.error,
      );
      return;
    }
    widget.onSaved?.call(cubit.state.profile);
    TwoGoSnackbar.show(
      context,
      message: 'Dados salvos.',
      variant: TwoGoSnackbarVariant.success,
    );
    (widget.onBack ?? () => Navigator.of(context).maybePop())();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TwoGoColors.backgroundPrimary,
      appBar: profileAppBar(
        title: 'Dados pessoais',
        onBack: widget.onBack,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 25, 24, 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD6D3CF)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PersonalField(
                        label: 'Nome completo:',
                        controller: _name,
                        errorText: _nameError,
                        onChanged: (_) {
                          if (_nameError != null) {
                            setState(() => _nameError = null);
                          }
                        },
                      ),
                      const SizedBox(height: 28),
                      _PersonalField(
                        label: 'E-mail',
                        controller: _email,
                        enabled: false,
                      ),
                      const SizedBox(height: 28),
                      _PersonalField(
                        label: 'Telefone:',
                        controller: _phone,
                        hint: '(00) 9 1234 5678',
                        keyboardType: TextInputType.phone,
                        inputFormatters: const [_PhoneInputFormatter()],
                      ),
                      const SizedBox(height: 28),
                      _PersonalField(
                        label: 'CPF:',
                        controller: _cpf,
                        enabled: false,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                          const _CpfInputFormatter(),
                        ],
                        fill: const Color(0xFFF2F5F4),
                        valueColor: const Color(0xFF848A89),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: TwoGoButton(text: 'Salvar', onPressed: _save),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonalField extends StatelessWidget {
  const _PersonalField({
    required this.label,
    required this.controller,
    this.enabled = true,
    this.hint,
    this.errorText,
    this.onChanged,
    this.keyboardType,
    this.inputFormatters,
    this.fill = const Color(0xFFF4F2EF),
    this.valueColor = const Color(0xFF000000),
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final String? hint;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Color fill;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            color: Color(0xFF5C6160),
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: TextField(
            controller: controller,
            enabled: enabled,
            onChanged: onChanged,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            style: TextStyle(fontSize: 16, color: valueColor),
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: fill,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF848A89)),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF848A89)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF848A89)),
              ),
              errorText: errorText,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhoneInputFormatter extends TextInputFormatter {
  const _PhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.length > 11 ? digits.substring(0, 11) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      if (i == 0) buffer.write('(');
      if (i == 2) buffer.write(') ');
      if (i == 3) buffer.write(' ');
      if (i == 7) buffer.write(' ');
      buffer.write(capped[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _CpfInputFormatter extends TextInputFormatter {
  const _CpfInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.length > 11 ? digits.substring(0, 11) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      if (i == 3 || i == 6) buffer.write('.');
      if (i == 9) buffer.write('-');
      buffer.write(capped[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
