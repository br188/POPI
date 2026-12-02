import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/errore_campo.dart';

/// Le due caselle obbligatorie di Registrati e Consensi (18+ e consensi),
/// con i link ai testi legali.
class CaselleConsensi extends StatelessWidget {
  const CaselleConsensi({
    super.key,
    required this.maggiorenne,
    required this.consensi,
    required this.onMaggiorenne,
    required this.onConsensi,
    required this.chiaveMaggiorenne,
    required this.chiaveConsensi,
    this.erroreMaggiorenne,
    this.erroreConsensi,
  });

  final bool maggiorenne;
  final bool consensi;
  final ValueChanged<bool> onMaggiorenne;
  final ValueChanged<bool> onConsensi;
  final Key chiaveMaggiorenne;
  final Key chiaveConsensi;
  final ErroreCampo? erroreMaggiorenne;
  final ErroreCampo? erroreConsensi;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Casella(
          chiave: chiaveMaggiorenne,
          valore: maggiorenne,
          testo: TestiAuth.dichiaroMaggiorenne,
          errore: erroreMaggiorenne,
          onChanged: onMaggiorenne,
        ),
        _Casella(
          chiave: chiaveConsensi,
          valore: consensi,
          testo: TestiAuth.accettoPrefisso +
              TestiAuth.informativaPrivacy +
              TestiAuth.accettoCongiunzione +
              TestiAuth.terminiUso,
          errore: erroreConsensi,
          onChanged: onConsensi,
        ),
        Wrap(
          children: [
            TextButton(
              onPressed: () => context.push(Percorsi.informativa),
              child: const Text(TestiAuth.informativaTitolo),
            ),
            TextButton(
              onPressed: () => context.push(Percorsi.termini),
              child: const Text(TestiAuth.terminiTitolo),
            ),
          ],
        ),
      ],
    );
  }
}

class _Casella extends StatelessWidget {
  const _Casella({
    required this.chiave,
    required this.valore,
    required this.testo,
    required this.onChanged,
    this.errore,
  });

  final Key chiave;
  final bool valore;
  final String testo;
  final ErroreCampo? errore;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          key: chiave,
          value: valore,
          onChanged: (v) => onChanged(v ?? false),
          title: Text(testo),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          dense: false,
        ),
        if (errore != null)
          Padding(
            padding: const EdgeInsets.only(
              left: SpaziatureApp.xxl,
              bottom: SpaziatureApp.s,
            ),
            child: Semantics(
              liveRegion: true,
              child: Text(
                TestiErrori.perCampo(errore!),
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: colori.error),
              ),
            ),
          ),
      ],
    );
  }
}
