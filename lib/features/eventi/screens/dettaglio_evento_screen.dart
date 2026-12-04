import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/errore_eventi.dart';
import '../../../providers/eventi_provider.dart';
import '../../vicini/widgets/stati_elenco.dart';
import '../widgets/azioni_dettaglio.dart';
import '../widgets/scheda_evento.dart';
import '../widgets/sezioni_dettaglio.dart';

/// Dettaglio dell'evento (`/evento/:id`, eventi.md §3.4). Con
/// [messaggioIniziale] mostra l'avviso di esito ("Evento pubblicato.").
class DettaglioEventoScreen extends ConsumerWidget {
  const DettaglioEventoScreen({
    super.key,
    required this.id,
    this.messaggioIniziale,
  });

  final String id;
  final String? messaggioIniziale;

  void _indietro(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Percorsi.eventi);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stato = ref.watch(dettaglioEventoProvider(id));
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('dettaglio_indietro'),
          tooltip: TestiProfilo.indietro,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _indietro(context),
        ),
        title: Semantics(
          header: true,
          child: const Text(TestiEventi.dettaglioTitolo),
        ),
        actions: [MenuEvento(stato: stato)],
      ),
      bottomNavigationBar: AzioniDettaglio(id: id, stato: stato),
      body: SafeArea(
        bottom: false,
        child: switch (stato.azione) {
          AzioneEvento.attesa when stato.evento == null =>
            stato.errore == null
                ? Semantics(
                    label: TestiEventi.caricamentoDettaglio,
                    child: const Center(child: CircularProgressIndicator()),
                  )
                : _Messaggio(
                    icona: Icons.cloud_off_outlined,
                    testo: stato.errore == ErroreEventi.nessunaRete
                        ? TestiEventi.erroreRete
                        : TestiEventi.erroreGenerico,
                    azione: FilledButton(
                      key: const Key('dettaglio_riprova'),
                      onPressed: () => ref.invalidate(eventoProvider(id)),
                      child: const Text(TestiEventi.riprova),
                    ),
                  ),
          AzioneEvento.nonDisponibile => _Messaggio(
            icona: Icons.event_busy_outlined,
            testo: stato.tolto
                ? TestiEventi.nonPartecipiPiu
                : TestiEventi.nonDisponibile,
            azione: FilledButton(
              key: const Key('dettaglio_torna'),
              onPressed: () => context.go(Percorsi.eventi),
              child: const Text(TestiEventi.tornaEventi),
            ),
          ),
          _ => _Corpo(
            id: id,
            stato: stato,
            messaggioIniziale: messaggioIniziale,
            tema: tema,
          ),
        },
      ),
    );
  }
}

class _Messaggio extends StatelessWidget {
  const _Messaggio({
    required this.icona,
    required this.testo,
    required this.azione,
  });

  final IconData icona;
  final String testo;
  final Widget azione;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, vincoli) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: vincoli.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
              child: StatoMessaggio(
                key: const Key('dettaglio_messaggio'),
                icona: icona,
                titolo: testo,
                azioni: [azione],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Corpo extends StatelessWidget {
  const _Corpo({
    required this.id,
    required this.stato,
    required this.messaggioIniziale,
    required this.tema,
  });

  final String id;
  final StatoDettaglioEvento stato;
  final String? messaggioIniziale;
  final ThemeData tema;

  @override
  Widget build(BuildContext context) {
    final e = stato.evento!;
    final colori = tema.colorScheme;
    final annullato = stato.azione == AzioneEvento.annullato;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: SpaziatureApp.larghezzaMassima,
        ),
        child: ListView(
          key: const Key('dettaglio_lista'),
          padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
          children: [
            if (messaggioIniziale != null)
              Semantics(
                liveRegion: true,
                child: BannerInfo(
                  icona: Icons.check_circle_outline,
                  testo: messaggioIniziale!,
                ),
              ),
            if (annullato)
              Semantics(
                liveRegion: true,
                container: true,
                child: Container(
                  key: const Key('dettaglio_annullato_banner'),
                  margin: const EdgeInsets.only(bottom: SpaziatureApp.s),
                  padding: const EdgeInsets.all(SpaziatureApp.s + 4),
                  decoration: BoxDecoration(
                    color: colori.error.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
                    border: Border.all(color: colori.error),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.cancel_outlined, color: colori.error),
                      const SizedBox(width: SpaziatureApp.s),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: TestiEventi.eventoAnnullato,
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              if (e.motivoAnnullamento.isNotEmpty)
                                TextSpan(text: ' ${e.motivoAnnullamento}'),
                            ],
                          ),
                          style: tema.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (stato.cambiato)
              Semantics(
                liveRegion: true,
                child: BannerInfo(
                  icona: Icons.edit_calendar_outlined,
                  testo: TestiEventi.bannerCambiato(e.cambioImportanteIl),
                ),
              ),
            const SizedBox(height: SpaziatureApp.s),
            Wrap(
              spacing: SpaziatureApp.s,
              runSpacing: SpaziatureApp.s,
              children: [
                ChipEvento(
                  testo: e.conBambini
                      ? TestiEventi.conBambiniFasce(e.fasceBambini)
                      : TestiEventi.soloPapa,
                  icona: e.conBambini
                      ? Icons.child_care_outlined
                      : Icons.groups_outlined,
                ),
                if (annullato)
                  const ChipEvento(
                    testo: TestiEventi.annullato,
                    icona: Icons.cancel_outlined,
                    errore: true,
                  ),
              ],
            ),
            const SizedBox(height: SpaziatureApp.s),
            Semantics(
              header: true,
              child: Text(e.titolo, style: tema.textTheme.headlineSmall),
            ),
            const SizedBox(height: SpaziatureApp.m),
            RigaOrganizzatore(stato: stato),
            const TitoloSezione(TestiEventi.quando),
            RigaInfo(
              icona: Icons.event_outlined,
              testo: TestiEventi.quandoDettaglio(e.inizio, e.fine),
            ),
            const TitoloSezione(TestiEventi.dove),
            SezioneLuogo(evento: e, distanzaKm: stato.distanzaKm),
            const SizedBox(height: SpaziatureApp.s),
            RigaInfo(
              icona: Icons.payments_outlined,
              testo: e.gratuito
                  ? TestiEventi.gratis
                  : (e.notaCosto.isEmpty ? TestiEventi.costoPaga : e.notaCosto),
            ),
            RigaInfo(
              icona: Icons.groups_outlined,
              testo: TestiEventi.postiOccupati(
                e.numeroPartecipanti,
                e.maxPartecipanti,
              ),
            ),
            if (e.descrizione.isNotEmpty) ...[
              const TitoloSezione(TestiEventi.descrizione),
              Text(e.descrizione, style: tema.textTheme.bodyLarge),
            ],
            const TitoloSezione(TestiEventi.partecipanti),
            SezionePartecipanti(id: id, stato: stato),
            const SizedBox(height: SpaziatureApp.l),
          ],
        ),
      ),
    );
  }
}
