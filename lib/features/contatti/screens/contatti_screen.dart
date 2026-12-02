import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/contatti_provider.dart';
import '../widgets/scheletro_riga.dart';
import '../../vicini/widgets/stati_elenco.dart';
import '../widgets/righe_contatti.dart';
import '../widgets/scheda_richiesta.dart';

/// I miei contatti (`/contatti`, contatti.md §3.4): richieste ricevute,
/// richieste inviate e contatti, ciascuna sezione nascosta se vuota.
class ContattiScreen extends ConsumerWidget {
  const ContattiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final ricevute = ref.watch(richiesteRicevuteProvider);
    final inviate = ref.watch(richiesteInviateProvider);
    final contatti = ref.watch(contattiProvider);
    final tutte = [ricevute, inviate, contatti];
    final errore = tutte.any((a) => a.hasError && !a.hasValue);
    final caricamento = tutte.any((a) => a.isLoading && !a.hasValue);
    final vuoto =
        !caricamento &&
        !errore &&
        tutte.every((a) => (a.value ?? const []).isEmpty);

    Widget sezione(String titolo, List<Widget> righe) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: SpaziatureApp.l),
        Semantics(
          header: true,
          child: Text(titolo, style: tema.textTheme.titleMedium),
        ),
        ...righe,
      ],
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('contatti_indietro'),
          tooltip: TestiProfilo.indietro,
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Percorsi.messaggi),
        ),
        title: Text(
          TestiContatti.contattiTitolo,
          style: tema.textTheme.titleLarge,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SpaziatureApp.larghezzaMassima,
            ),
            child: ListView(
              key: const Key('contatti_lista'),
              padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
              children: [
                Text(
                  TestiContatti.contattiRiga,
                  key: const Key('contatti_riga'),
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (caricamento)
                  for (var i = 0; i < 3; i++) const ScheletroRiga()
                else if (errore)
                  StatoMessaggio(
                    icona: Icons.error_outline,
                    titolo: TestiErrori.sconosciuto,
                    azioni: [
                      FilledButton(
                        key: const Key('contatti_riprova'),
                        onPressed: () {
                          ref.invalidate(richiesteRicevuteProvider);
                          ref.invalidate(richiesteInviateProvider);
                          ref.invalidate(contattiProvider);
                        },
                        child: const Text(TestiProfilo.riprova),
                      ),
                    ],
                  )
                else if (vuoto)
                  StatoMessaggio(
                    icona: Icons.group_outlined,
                    titolo: TestiContatti.contattiVuoto,
                    azioni: [
                      FilledButton(
                        key: const Key('contatti_cerca'),
                        onPressed: () => context.go(Percorsi.home),
                        child: const Text(TestiContatti.cercaPapa),
                      ),
                    ],
                  )
                else ...[
                  if ((ricevute.value ?? const []).isNotEmpty)
                    sezione(TestiContatti.sezioneRicevute, [
                      for (final v in ricevute.value!) SchedaRichiesta(voce: v),
                    ]),
                  if ((inviate.value ?? const []).isNotEmpty)
                    sezione(TestiContatti.sezioneInviate, [
                      for (final v in inviate.value!)
                        RigaRichiestaInviata(voce: v),
                    ]),
                  if ((contatti.value ?? const []).isNotEmpty)
                    sezione(TestiContatti.sezioneContatti, [
                      for (final v in contatti.value!) RigaContatto(voce: v),
                    ]),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
