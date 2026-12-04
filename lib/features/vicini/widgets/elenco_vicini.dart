import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_citta.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/errore_profilo.dart';
import '../../../providers/profilo_provider.dart';
import '../../../providers/servizi_provider.dart';
import '../../../providers/vicini_provider.dart';
import 'intestazione_vicini.dart';
import 'inviti_citta.dart';
import 'scheda_papa_vicino.dart';
import 'stati_elenco.dart';

/// Elenco scorrevole dei papà vicini: intestazione, sezioni per fascia,
/// scheletri, stati vuoti, errori, caricamento progressivo e aggiornamento
/// con trascinamento (§3.1, §9).
class ElencoVicini extends ConsumerWidget {
  const ElencoVicini({super.key});

  /// Quanto manca alla fine (in pixel) per caricare la pagina successiva.
  static const double _sogliaCaricamento = 600;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stato = ref.watch(elencoViciniProvider);
    final elenco = ref.read(elencoViciniProvider.notifier);
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        final s = ref.read(elencoViciniProvider);
        if (n.metrics.extentAfter < _sogliaCaricamento &&
            !s.finito &&
            !s.serveCaricaAltri &&
            !s.caricandoAltri &&
            s.errore == null &&
            !s.caricamentoIniziale) {
          elenco.caricaAltri();
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () async => elenco.ricomincia(),
        child: LayoutBuilder(
          builder: (context, vincoli) {
            final laterale =
                ((vincoli.maxWidth - SpaziatureApp.larghezzaMassima) / 2).clamp(
                  SpaziatureApp.margineSchermata,
                  double.infinity,
                );
            return CustomScrollView(
              key: const Key('vicini_scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    laterale,
                    SpaziatureApp.m,
                    laterale,
                    SpaziatureApp.xl,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const IntestazioneVicini(),
                      ..._corpo(context, ref, stato),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _corpo(
    BuildContext context,
    WidgetRef ref,
    StatoElencoVicini stato,
  ) {
    final elenco = ref.read(elencoViciniProvider.notifier);
    if (stato.senzaLuogo) return const [SchedaDoveVuoiCercare()];
    if (stato.caricamentoIniziale) {
      return [
        Semantics(
          liveRegion: true,
          label: TestiVicini.caricamento,
          child: const SizedBox(height: 1),
        ),
        for (var i = 0; i < 4; i++) const ScheletroScheda(),
      ];
    }
    if (stato.erroreSchermoIntero && stato.limiteAreaRicerca) {
      return [
        const StatoMessaggio(
          key: Key('vicini_limite_area'),
          icona: Icons.schedule,
          titolo: TestiCitta.limiteAreaRicerca,
        ),
      ];
    }
    if (stato.erroreSchermoIntero) {
      final rete = stato.errore == ErroreProfilo.nessunaRete;
      return [
        StatoMessaggio(
          icona: rete ? Icons.wifi_off : Icons.error_outline,
          titolo: rete ? TestiVicini.nessunaRete : TestiVicini.erroreGenerico,
          azioni: [
            FilledButton(
              key: const Key('vicini_riprova'),
              onPressed: elenco.riprova,
              child: const Text(TestiVicini.riprova),
            ),
          ],
        ),
      ];
    }
    if (stato.vuoto) return [_vuoto(ref, stato)];

    final ora = ref.read(orologioProvider)();
    final miei = ref.watch(profiloUtenteProvider).value?.interessi ?? const [];
    final righe = <Widget>[];
    for (final voce in stato.sezioni.entries) {
      righe.add(
        Padding(
          padding: const EdgeInsets.only(top: SpaziatureApp.l),
          child: Semantics(
            header: true,
            child: Text(
              TestiVicini.sezione(voce.key),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.secondary),
            ),
          ),
        ),
      );
      for (final p in voce.value) {
        righe.add(
          SchedaPapaVicino(
            key: ValueKey(p.uid),
            papa: p,
            livello: p.livello(ora),
            mieiInteressi: miei,
            onTap: () => context.push(Percorsi.papaDi(p.uid)),
          ),
        );
      }
    }
    righe.add(_coda(context, stato, elenco));
    return righe;
  }

  Widget _vuoto(WidgetRef ref, StatoElencoVicini stato) {
    final notifierRaggio = ref.read(raggioViciniProvider.notifier);
    final cerca25 = FilledButton(
      key: const Key('vicini_cerca_25'),
      onPressed: () => notifierRaggio.imposta(25),
      child: const Text(TestiVicini.cerca25),
    );
    if (stato.vuotoConFiltri) {
      return StatoMessaggio(
        icona: Icons.filter_alt_off_outlined,
        titolo: TestiVicini.vuotoConFiltri,
        azioni: [
          FilledButton(
            key: const Key('vicini_azzera_filtri'),
            onPressed: () => ref.read(filtriViciniProvider.notifier).azzera(),
            child: const Text(TestiVicini.azzeraFiltri),
          ),
          if (stato.puoAllargare) cerca25,
        ],
      );
    }
    return StatoMessaggio(
      icona: Icons.groups_outlined,
      titolo: TestiVicini.vuotoSenzaFiltri(stato.raggioKm),
      dettaglio: stato.puoAllargare ? null : TestiVicini.vuotoA25,
      azioni: [if (stato.puoAllargare) cerca25],
    );
  }

  Widget _coda(
    BuildContext context,
    StatoElencoVicini stato,
    ElencoViciniNotifier elenco,
  ) {
    final tema = Theme.of(context);
    Widget contenuto;
    if (stato.caricandoAltri) {
      contenuto = Semantics(
        label: TestiVicini.caricamento,
        child: const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
      );
    } else if (stato.erroreInCoda) {
      contenuto = Column(
        children: [
          Text(
            TestiVicini.erroreInCoda,
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium,
          ),
          TextButton(
            key: const Key('vicini_riprova_coda'),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, SpaziatureApp.areaMinima),
            ),
            onPressed: elenco.riprova,
            child: const Text(TestiVicini.riprova),
          ),
        ],
      );
    } else if (stato.serveCaricaAltri) {
      contenuto = OutlinedButton(
        key: const Key('vicini_carica_altri'),
        onPressed: elenco.caricaAltri,
        child: const Text(TestiVicini.caricaAltri),
      );
    } else if (stato.finito) {
      contenuto = Text(
        TestiVicini.fineElenco(stato.raggioKm),
        textAlign: TextAlign.center,
        style: tema.textTheme.bodyMedium?.copyWith(
          color: tema.colorScheme.onSurfaceVariant,
        ),
      );
    } else {
      contenuto = const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: SpaziatureApp.l),
      child: Center(child: contenuto),
    );
  }
}
