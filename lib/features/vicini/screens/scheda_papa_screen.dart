import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_citta.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/papa_vicino.dart';
import '../../../providers/citta_provider.dart';
import '../../../providers/profilo_provider.dart';
import '../../../providers/servizi_provider.dart';
import '../../../providers/vicini_provider.dart';
import '../../contatti/widgets/area_azioni_contatto.dart';
import '../../contatti/widgets/menu_scheda_papa.dart';
import '../widgets/avatar_papa.dart';
import '../widgets/chip_livello.dart';
import '../widgets/etichetta_interesse.dart';
import '../widgets/stati_elenco.dart';

/// Scheda di un altro papà (`/papa/:uid`, papa-vicini.md §3.2).
///
/// Si apre subito con i dati già letti dall'elenco; intanto il provider
/// rilegge il profilo dal server. Nessun dato privato, nessuna distanza
/// numerica. Lo spazio sotto il contenuto è libero per le azioni di M3
/// ("Chiedi il contatto", "Segnala / Blocca").
class SchedaPapaScreen extends ConsumerWidget {
  const SchedaPapaScreen({super.key, required this.uid});

  final String uid;

  void _indietro(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Percorsi.home);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheda = ref.watch(schedaPapaProvider(uid));
    // Dati già in memoria dall'elenco, per aprire la scheda senza attese.
    final inMemoria = ref
        .watch(elencoViciniProvider.select((s) => s.papa))
        .where((p) => p.uid == uid)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('scheda_indietro'),
          tooltip: TestiProfilo.indietro,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _indietro(context),
        ),
        title: Text(
          TestiVicini.schedaTitolo,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        actions: [
          // Menu ⋯ (contatti.md §3.1): solo con la scheda letta.
          if (scheda.value != null || inMemoria != null)
            MenuSchedaPapa(
              uid: uid,
              nome: (scheda.value ?? inMemoria)!.profilo.nomeVisualizzato,
            ),
        ],
      ),
      body: SafeArea(
        child: scheda.when(
          data: (papa) => papa == null
              ? _NonDisponibile(onTorna: () => _indietro(context))
              : _Corpo(papa: papa),
          error: (_, _) => _ContenutoCentratoScorrevole(
            child: StatoMessaggio(
              icona: Icons.error_outline,
              titolo: TestiVicini.erroreGenerico,
              azioni: [
                FilledButton(
                  key: const Key('scheda_riprova'),
                  onPressed: () => ref.invalidate(schedaPapaProvider(uid)),
                  child: const Text(TestiVicini.riprova),
                ),
              ],
            ),
          ),
          loading: () => inMemoria != null
              ? _Corpo(papa: inMemoria)
              : Center(
                  child: Semantics(
                    label: TestiVicini.caricamento,
                    child: const CircularProgressIndicator(),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Contenuto centrato in verticale che scorre quando non ci sta (testo al
/// 200%, schermi piccoli): niente overflow.
class _ContenutoCentratoScorrevole extends StatelessWidget {
  const _ContenutoCentratoScorrevole({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, vincoli) {
        final altezzaMinima = vincoli.hasBoundedHeight
            ? (vincoli.maxHeight - 2 * SpaziatureApp.margineSchermata).clamp(
                0.0,
                double.infinity,
              )
            : 0.0;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: altezzaMinima),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _NonDisponibile extends StatelessWidget {
  const _NonDisponibile({required this.onTorna});

  final VoidCallback onTorna;

  @override
  Widget build(BuildContext context) {
    return _ContenutoCentratoScorrevole(
      child: StatoMessaggio(
        icona: Icons.person_off_outlined,
        titolo: TestiVicini.nonDisponibile,
        azioni: [
          FilledButton(
            key: const Key('scheda_torna'),
            onPressed: onTorna,
            child: const Text(TestiVicini.tornaElenco),
          ),
        ],
      ),
    );
  }
}

class _Corpo extends ConsumerWidget {
  const _Corpo({required this.papa});

  final PapaVicino papa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final luogo = ref.watch(luogoAttivoProvider.select((a) => a.value?.luogo));
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final p = papa.profilo;
    final miei = ref.watch(profiloUtenteProvider).value?.interessi ?? const [];
    final comuni = papa.interessiInComune(miei);
    final ordinati = [
      ...comuni,
      ...p.interessi.where((i) => !comuni.contains(i)),
    ];
    final figli = TestiProfilo.riepilogoFigli(p.figliNumero, p.figliFasce);
    final presentazione = p.presentazione.trim();
    final livello = papa.livello(ref.read(orologioProvider)());
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SpaziatureApp.larghezzaMassima,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: AvatarPapa(papa: papa, diametro: 112)),
              const SizedBox(height: SpaziatureApp.m),
              Semantics(
                header: true,
                child: Text(
                  p.nomeVisualizzato,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.headlineMedium,
                ),
              ),
              Center(
                child: ChipLivello(
                  livello: livello,
                  onTap: () => context.push(Percorsi.affidabilita),
                ),
              ),
              Text(
                TestiVicini.zona(p.cittaCasa ?? '', p.quartiere),
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyLarge?.copyWith(
                  color: colori.onSurfaceVariant,
                ),
              ),
              if (papa.fascia != null) ...[
                const SizedBox(height: SpaziatureApp.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.place_outlined, size: 18, color: colori.primary),
                    const SizedBox(width: SpaziatureApp.xs),
                    Flexible(
                      child: Text(
                        TestiCitta.distanzaScheda(papa.fascia!, luogo),
                        textAlign: TextAlign.center,
                        style: tema.textTheme.bodyLarge?.copyWith(
                          color: colori.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              // Area azioni di M3 (contatti.md §3.1): subito sotto nome, livello
              // e zona, così si vede senza scorrere anche a 360x640.
              AreaAzioniContatto(uid: papa.uid, nome: p.nomeVisualizzato),
              if (presentazione.isNotEmpty)
                _Sezione(
                  titolo: TestiVicini.chiSono,
                  figlio: Text(presentazione, style: tema.textTheme.bodyLarge),
                ),
              if (ordinati.isNotEmpty)
                _Sezione(
                  titolo: TestiVicini.interessi,
                  figlio: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: SpaziatureApp.s,
                        runSpacing: SpaziatureApp.s,
                        children: [
                          for (final i in ordinati)
                            EtichettaInteresse(
                              testo: TestiProfilo.interesse(i),
                              inComune: comuni.contains(i),
                            ),
                        ],
                      ),
                      if (comuni.isNotEmpty) ...[
                        const SizedBox(height: SpaziatureApp.s),
                        Text(
                          TestiVicini.interessiConTe(comuni.length),
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: colori.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              if (figli != null)
                _Sezione(
                  titolo: TestiVicini.figliTitolo,
                  figlio: Text(figli, style: tema.textTheme.bodyLarge),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sezione extends StatelessWidget {
  const _Sezione({required this.titolo, required this.figlio});

  final String titolo;
  final Widget figlio;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: SpaziatureApp.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: tema.colorScheme.outline.withValues(alpha: 0.35)),
          const SizedBox(height: SpaziatureApp.s),
          Semantics(
            header: true,
            child: Text(titolo, style: tema.textTheme.titleMedium),
          ),
          const SizedBox(height: SpaziatureApp.s),
          figlio,
        ],
      ),
    );
  }
}
