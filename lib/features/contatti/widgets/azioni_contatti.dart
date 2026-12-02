import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../models/errore_contatti.dart';
import '../../../providers/contatti_provider.dart';
import '../../../providers/profilo_provider.dart';
import 'foglio_chiedi_contatto.dart';

void _snackbar(ScaffoldMessengerState messaggero, String testo) {
  messaggero
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(testo)));
}

/// Esegue [azione] e racconta l'esito con una snackbar: [ok] se riuscita,
/// altrimenti il testo dell'errore (§8). Restituisce `true` se riuscita.
Future<bool> _esegui(
  ScaffoldMessengerState messaggero,
  Future<ErroreContatti?> azione,
  String ok,
  String nome,
) async {
  final errore = await azione;
  _snackbar(
    messaggero,
    errore == null ? ok : TestiContatti.perErrore(errore, nomeAltro: nome),
  );
  return errore == null;
}

/// "Chiedi il contatto" (§3.1, §3.2): con il proprio profilo nascosto apre
/// l'avviso con "Rendilo visibile", altrimenti il foglio del saluto.
Future<void> chiediContatto(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String nome,
}) async {
  final messaggero = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final nascosto = ref.read(profiloUtenteProvider).value?.visibile == false;
  if (nascosto) {
    final rendi = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text(TestiContatti.profiloNascostoTitolo),
        actions: [
          TextButton(
            key: const Key('nascosto_annulla'),
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text(TestiContatti.annulla),
          ),
          FilledButton(
            key: const Key('nascosto_rendi_visibile'),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text(TestiContatti.rendiVisibile),
          ),
        ],
      ),
    );
    if (rendi == true) router.push(Percorsi.profiloModifica);
    return;
  }
  final esito = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (c) => FoglioChiediContatto(uid: uid, nome: nome),
  );
  if (esito == true) {
    _snackbar(messaggero, TestiContatti.richiestaInviataA(nome));
  } else if (esito == false) {
    final errore = ref.read(azioneContattoProvider(uid)).errore;
    _snackbar(
      messaggero,
      TestiContatti.perErrore(
        errore ?? ErroreContatti.nonDisponibile,
        nomeAltro: nome,
      ),
    );
  }
}

/// "Accetta": nessuna conferma.
Future<bool> accettaRichiesta(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String nome,
}) => _esegui(
  ScaffoldMessenger.of(context),
  ref.read(azioneContattoProvider(uid).notifier).accetta(),
  TestiContatti.ora(nome),
  nome,
);

/// "Rifiuta": nessuna conferma e nessun "Annulla" (contatti.md §3.3).
Future<bool> rifiutaRichiesta(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String nome,
}) => _esegui(
  ScaffoldMessenger.of(context),
  ref.read(azioneContattoProvider(uid).notifier).rifiuta(),
  TestiContatti.richiestaRifiutata,
  nome,
);

Future<bool> _conferma(
  BuildContext context, {
  required String titolo,
  String? testo,
  required String conferma,
  required Key chiaveConferma,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titolo),
      content: testo == null ? null : Text(testo),
      actions: [
        TextButton(
          key: const Key('conferma_annulla'),
          onPressed: () => Navigator.of(c).pop(false),
          child: const Text(TestiContatti.annulla),
        ),
        TextButton(
          key: chiaveConferma,
          onPressed: () => Navigator.of(c).pop(true),
          child: Text(conferma),
        ),
      ],
    ),
  );
  return ok == true;
}

/// "Ritirare la richiesta a Luca?" (§3.1).
Future<bool> ritiraRichiesta(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String nome,
}) async {
  final messaggero = ScaffoldMessenger.of(context);
  final ok = await _conferma(
    context,
    titolo: TestiContatti.ritiraTitolo(nome),
    conferma: TestiContatti.ritira,
    chiaveConferma: const Key('ritira_conferma'),
  );
  if (!ok) return false;
  return _esegui(
    messaggero,
    ref.read(azioneContattoProvider(uid).notifier).ritira(),
    TestiContatti.richiestaRitirata,
    nome,
  );
}

/// "Rimuovere Luca dai contatti?" (§3.5).
Future<bool> rimuoviContatto(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String nome,
}) async {
  final messaggero = ScaffoldMessenger.of(context);
  final ok = await _conferma(
    context,
    titolo: TestiContatti.rimuoviTitolo(nome),
    testo: TestiContatti.rimuoviTesto(nome),
    conferma: TestiContatti.rimuovi,
    chiaveConferma: const Key('rimuovi_conferma'),
  );
  if (!ok) return false;
  return _esegui(
    messaggero,
    ref.read(azioneContattoProvider(uid).notifier).rimuovi(),
    TestiContatti.rimosso(nome),
    nome,
  );
}
