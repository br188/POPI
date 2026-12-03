import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/errore_eventi.dart';
import '../../../models/evento.dart';
import '../../../providers/eventi_provider.dart';
import '../../vicini/widgets/stati_elenco.dart';
import 'contenuto_vicino.dart';
import 'scheda_evento.dart';

/// Righe della scheda "I miei" (§3.7): Organizzo, Partecipo, Passati e
/// annullati. [vaiAVicino] porta alla scheda "Vicino".
List<Widget> righeMiei(
  BuildContext context,
  WidgetRef ref,
  StatoMieiEventi stato, {
  required VoidCallback vaiAVicino,
}) {
  final tema = Theme.of(context);
  if (stato.caricamento) {
    return [
      Semantics(
        label: TestiEventi.caricamento,
        child: const Column(
          children: [ScheletroEvento(), ScheletroEvento()],
        ),
      ),
    ];
  }
  if (stato.errore != null) {
    return [
      StatoMessaggio(
        key: const Key('miei_errore'),
        icona: Icons.cloud_off_outlined,
        titolo: stato.errore == ErroreEventi.nessunaRete
            ? TestiEventi.erroreRete
            : TestiEventi.erroreGenerico,
        azioni: [
          FilledButton(
            key: const Key('miei_riprova'),
            onPressed: () => ref.invalidate(mieiEventiProvider),
            child: const Text(TestiEventi.riprova),
          ),
        ],
      ),
    ];
  }
  if (stato.vuoto) {
    return [
      StatoMessaggio(
        key: const Key('miei_vuoto'),
        icona: Icons.event_available_outlined,
        titolo: TestiEventi.mieiVuotoTitolo,
        azioni: [
          FilledButton(
            key: const Key('miei_cerca'),
            onPressed: vaiAVicino,
            child: const Text(TestiEventi.cercaEventi),
          ),
          OutlinedButton.icon(
            key: const Key('miei_crea'),
            onPressed: () => context.push(Percorsi.eventoNuovo),
            icon: const Icon(Icons.add),
            label: const Text(TestiEventi.creaEvento),
          ),
        ],
      ),
    ];
  }
  List<Widget> sezione(String titolo, List<Evento> eventi) => [
    if (eventi.isNotEmpty) ...[
      Padding(
        padding: const EdgeInsets.only(top: SpaziatureApp.l),
        child: Semantics(
          header: true,
          child: Text(titolo, style: tema.textTheme.titleMedium),
        ),
      ),
      for (final e in eventi)
        SchedaEvento(
          evento: e,
          onTap: () => context.push(Percorsi.eventoDi(e.id)),
        ),
    ],
  ];
  return [
    ...sezione(TestiEventi.sezioneOrganizzo, stato.organizzo),
    ...sezione(TestiEventi.sezionePartecipo, stato.partecipo),
    ...sezione(TestiEventi.sezionePassati, stato.passati),
  ];
}
