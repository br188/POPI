import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_auth.dart';

/// Campo email: tastiera adatta, nessun suggerimento automatico.
class CampoEmail extends StatelessWidget {
  const CampoEmail({
    super.key,
    required this.controller,
    this.chiave,
    this.errore,
    this.onChanged,
    this.onSubmitted,
    this.azioneTastiera = TextInputAction.next,
    this.autofocus = false,
  });

  final TextEditingController controller;

  /// Chiave applicata al campo di testo (per i test).
  final Key? chiave;
  final String? errore;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction azioneTastiera;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: chiave,
      controller: controller,
      autofocus: autofocus,
      keyboardType: TextInputType.emailAddress,
      textInputAction: azioneTastiera,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.email],
      inputFormatters: [LengthLimitingTextInputFormatter(300)],
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: TestiAuth.campoEmail,
        errorText: errore,
        prefixIcon: const Icon(Icons.mail_outline),
      ),
    );
  }
}

/// Campo password con pulsante per mostrarla o nasconderla.
class CampoPassword extends StatefulWidget {
  const CampoPassword({
    super.key,
    required this.controller,
    this.chiave,
    this.etichetta = TestiAuth.campoPassword,
    this.errore,
    this.aiuto,
    this.onChanged,
    this.onSubmitted,
    this.azioneTastiera = TextInputAction.next,
    this.nuova = false,
  });

  final TextEditingController controller;
  final Key? chiave;
  final String etichetta;
  final String? errore;

  /// Suggerimento sotto il campo quando non c'è un errore.
  final String? aiuto;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction azioneTastiera;

  /// `true` per una password nuova (registrazione), `false` per l'accesso.
  final bool nuova;

  @override
  State<CampoPassword> createState() => _CampoPasswordState();
}

class _CampoPasswordState extends State<CampoPassword> {
  bool _nascosta = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: widget.chiave,
      controller: widget.controller,
      obscureText: _nascosta,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.azioneTastiera,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [
        widget.nuova ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.etichetta,
        errorText: widget.errore,
        helperText: widget.aiuto,
        helperMaxLines: 2,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip:
              _nascosta ? TestiAuth.mostraPassword : TestiAuth.nascondiPassword,
          icon: Icon(
            _nascosta ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _nascosta = !_nascosta),
        ),
      ),
    );
  }
}
