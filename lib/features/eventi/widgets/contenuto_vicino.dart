import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_citta.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/errore_eventi.dart';
import '../../../models/filtri_eventi.dart';
import '../../../providers/eventi_provider.dart';
import '../../vicini/widgets/foglio_dove_cerchi.dart';
import '../../vicini/widgets/stati_elenco.dart';
import 'mappa_eventi.dart';
import 'scheda_evento.dart';

/// Scheletro di una card in caricamento.
class ScheletroEvento extends StatelessWidget {
  const ScheletroEvento({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.08);
    Widget barra(double larghezza, double altezza) => Container(
      width: larghezza,
      height: altezza,
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(6),
      ),
    );
    return Card(
      margin: const EdgeInsets.only(top: SpaziatureApp.s + 4),
      child: Padding(
        padding: const EdgeInsets.all(SpaziatureApp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            barra(120, 14),
            const SizedBox(height: SpaziatureApp.s),
            barra(220, 18),
            const SizedBox(height: SpaziatureApp.s),
            barra(160, 14),
          ],
        ),
      ),
    );
  }
}

/// Le card della scheda "Vicino" in modalità elenco, come lista di widget
/// da mettere in un `ListView` (stati: senza luogo, scheletri, errore, vuoto,
/// elenco con coda di caricamento).
List<Widget> righeVicino(
  BuildContext context,
  WidgetRef ref,
  StatoElencoEventi stato,
  FiltriEventi filtri,
) {
  final tema = Theme.of(context);
  if (stato.senzaLuogo) {
    return [
      StatoMessaggio(
        key: const Key('eventi_senza_luogo'),
        icona: Icons.travel_explore,
        titolo: TestiEventi.doveCercareEventi,
        azioni: [
          FilledButton(
            onPressed: () => mostraFoglioDoveCerchi(context),
            child: const Text(TestiCitta.doveCerchi),
          ),
        ],
      ),
    ];
  }
  if (stato.caricamentoIniziale && stato.voci.isEmpty) {
    return [
      Semantics(
        label: TestiEventi.caricamento,
        child: const Column(
          key: Key('eventi_scheletri'),
          children: [ScheletroEvento(), ScheletroEvento(), ScheletroEvento()],
        ),
      ),
    ];
  }
  if (stato.limiteAreaRicerca && stato.voci.isEmpty) {
    return [
      const StatoMessaggio(
        key: Key('eventi_limite_area'),
        icona: Icons.schedule,
        titolo: TestiCitta.limiteAreaRicerca,
      ),
    ];
  }
  if (stato.errore != null && stato.voci.isEmpty) {
    return [
      StatoMessaggio(
        key: const Key('eventi_errore'),
        icona: Icons.cloud_off_outlined,
        titolo: stato.errore == ErroreEventi.nessunaRete
            ? TestiEventi.erroreRete
            : TestiEventi.erroreGenerico,
        azioni: [
          FilledButton(
            key: const Key('eventi_riprova'),
            onPressed: () => ref.read(elencoEventiProvider.notifier).riprova(),
            child: const Text(TestiEventi.riprova),
          ),
        ],
      ),
    ];
  }
  if (stato.vuoto) {
    final nome = stato.luogo == null
        ? 'qui'
        : TestiCitta.nomeLuogo(stato.luogo!);
    final conFiltri =
        filtri.periodo != PeriodoEventi.tutti ||
        filtri.gratis ||
        filtri.tipo != null;
    return [
      StatoMessaggio(
        key: const Key('eventi_vuoto'),
        icona: Icons.event_outlined,
        titolo: conFiltri
            ? TestiEventi.filtriSenzaRisultati
            : TestiEventi.vuotoTitolo(nome),
        dettaglio: conFiltri ? null : TestiEventi.vuotoTesto,
        azioni: [
          if (conFiltri)
            OutlinedButton(
              key: const Key('eventi_azzera_filtri'),
              onPressed: () => ref
                  .read(filtriEventiProvider.notifier)
                  .imposta(const FiltriEventi()),
              child: const Text(TestiEventi.azzeraFiltri),
            ),
          FilledButton.icon(
            key: const Key('eventi_vuoto_crea'),
            onPressed: () => context.push(Percorsi.eventoNuovo),
            icon: const Icon(Icons.add),
            label: const Text(TestiEventi.creaEvento),
          ),
        ],
      ),
    ];
  }
  return [
    for (final v in stato.voci)
      SchedaEvento(
        evento: v.evento,
        distanzaKm: v.distanzaKm,
        onTap: () => context.push(Percorsi.eventoDi(v.evento.id)),
      ),
    if (stato.caricandoAltri)
      Padding(
        padding: const EdgeInsets.all(SpaziatureApp.m),
        child: Center(
          child: Semantics(
            label: TestiEventi.caricamento,
            child: const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ),
        ),
      )
    else if (stato.errore != null)
      Column(
        children: [
          const SizedBox(height: SpaziatureApp.s),
          Text(
            TestiEventi.erroreRete,
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium,
          ),
          TextButton(
            key: const Key('eventi_riprova_coda'),
            onPressed: () =>
                ref.read(elencoEventiProvider.notifier).caricaAltri(),
            child: const Text(TestiEventi.riprova),
          ),
        ],
      )
    else if (!stato.finito)
      Center(
        child: TextButton(
          key: const Key('eventi_carica_altri'),
          onPressed: () =>
              ref.read(elencoEventiProvider.notifier).caricaAltri(),
          child: const Text(TestiEventi.caricaAltri),
        ),
      ),
  ];
}

/// Vista mappa della scheda "Vicino" (§3.2): segnaposto degli eventi
/// caricati, card compatta in basso al tocco. Nessun segnaposto dell'utente.
class VistaMappaEventi extends ConsumerStatefulWidget {
  const VistaMappaEventi({super.key, required this.stato});

  final StatoElencoEventi stato;

  @override
  ConsumerState<VistaMappaEventi> createState() => _VistaMappaEventiState();
}

class _VistaMappaEventiState extends ConsumerState<VistaMappaEventi> {
  String? _scelto;

  @override
  Widget build(BuildContext context) {
    final stato = widget.stato;
    final luogo = stato.luogo;
    final tema = Theme.of(context);
    if (luogo == null) {
      return const SizedBox.shrink();
    }
    VoceEvento? voce;
    for (final v in stato.voci) {
      if (v.evento.id == _scelto) voce = v;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MappaEventi(
          key: const Key('eventi_mappa'),
          centro: luogo.puntoDiPartenza,
          altezza: 360,
          segnaposti: [
            for (final v in stato.voci)
              SegnapostoEvento(
                id: v.evento.id,
                punto: v.evento.luogo,
                selezionato: v.evento.id == _scelto,
                etichetta: TestiEventi.segnaposto(
                  v.evento.titolo,
                  TestiEventi.quandoCard(v.evento.inizio),
                ),
                onTap: () => setState(() => _scelto = v.evento.id),
              ),
          ],
        ),
        if (voce != null)
          SchedaEvento(
            evento: voce.evento,
            distanzaKm: voce.distanzaKm,
            compatta: true,
            onTap: () => context.push(Percorsi.eventoDi(voce!.evento.id)),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: SpaziatureApp.s + 4),
            child: Text(
              TestiEventi.mappaSuggerimento,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (stato.voci.isEmpty && !stato.caricamentoIniziale)
          Padding(
            padding: const EdgeInsets.only(top: SpaziatureApp.s),
            child: Text(
              stato.errore == null
                  ? TestiEventi.vuotoTitolo(TestiCitta.nomeLuogo(luogo))
                  : TestiEventi.erroreRete,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium,
            ),
          ),
      ],
    );
  }
}
