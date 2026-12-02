import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../models/costanti_profilo.dart';
import '../../../models/errore_campo_profilo.dart';

/// Campo "Il tuo nome" (2–30 caratteri) con contatore e errore sotto il campo.
class CampoNome extends StatelessWidget {
  const CampoNome({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.errore,
    this.abilitato = true,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ErroreCampoProfilo? errore;
  final bool abilitato;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('campo_nome'),
      controller: controller,
      enabled: abilitato,
      onChanged: onChanged,
      maxLength: CostantiProfilo.nomeMassimo,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.givenName],
      decoration: InputDecoration(
        labelText: TestiProfilo.campoNome,
        errorText: errore == null ? null : TestiProfilo.perCampo(errore!),
        errorMaxLines: 3,
      ),
    );
  }
}

/// Campo "Raccontati in poche righe" (facoltativo, fino a 300 caratteri).
class CampoPresentazione extends StatelessWidget {
  const CampoPresentazione({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.errore,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ErroreCampoProfilo? errore;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('campo_presentazione'),
      controller: controller,
      onChanged: onChanged,
      maxLength: CostantiProfilo.presentazioneMassimo,
      minLines: 3,
      maxLines: 6,
      textCapitalization: TextCapitalization.sentences,
      keyboardType: TextInputType.multiline,
      decoration: InputDecoration(
        labelText: TestiProfilo.presentazioneCampo,
        alignLabelWithHint: true,
        errorText: errore == null ? null : TestiProfilo.perCampo(errore!),
        errorMaxLines: 3,
      ),
    );
  }
}
