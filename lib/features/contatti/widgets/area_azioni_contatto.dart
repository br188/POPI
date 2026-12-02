import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/relazione_contatto.dart';
import '../../../providers/chat_provider.dart';
import '../../../providers/contatti_provider.dart';
import '../../../providers/sicurezza_provider.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import '../../sicurezza/widgets/banner_sospeso.dart';
import '../../vicini/widgets/stati_elenco.dart';
import 'azioni_contatti.dart';

/// Area azioni della scheda di un papà (contatti.md §3.1): il pulsante
/// principale dipende da `relazioneProvider(uid)` e si aggiorna in tempo
/// reale (CC6).
class AreaAzioniContatto extends ConsumerWidget {
  const AreaAzioniContatto({super.key, required this.uid, required this.nome});

  final String uid;
  final String nome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final relazione = ref.watch(relazioneProvider(uid));
    final azione = ref.watch(azioneContattoProvider(uid));
    final sospeso = ref.watch(profiloSospesoProvider);
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final occupato = azione.inCorso != null;

    Widget contenuto(RelazioneContatto r) {
      switch (r.stato) {
        case StatoRelazione.nessuno:
          if (sospeso) return const BannerSospeso();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PulsanteConIndicatore(
                chiave: const Key('contatto_chiedi'),
                etichetta: TestiContatti.chiediContatto,
                inCorso: azione.inCorso == AzioneContatto.chiedi,
                onPressed: occupato
                    ? null
                    : () => chiediContatto(context, ref, uid: uid, nome: nome),
              ),
              const SizedBox(height: SpaziatureApp.xs),
              Text(
                TestiContatti.chiediContattoNota,
                key: const Key('contatto_chiedi_nota'),
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: colori.onSurfaceVariant,
                ),
              ),
            ],
          );
        case StatoRelazione.inviata:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatoNonToccabile(
                chiave: const Key('contatto_inviata'),
                icona: Icons.check_circle_outline,
                testo: TestiContatti.richiestaInviata,
              ),
              TextButton(
                key: const Key('contatto_ritira'),
                onPressed: occupato
                    ? null
                    : () => ritiraRichiesta(context, ref, uid: uid, nome: nome),
                child: const Text(TestiContatti.ritira),
              ),
            ],
          );
        case StatoRelazione.ricevuta:
          if (sospeso) return const BannerSospeso();
          return Container(
            key: const Key('contatto_ricevuta'),
            padding: const EdgeInsets.all(SpaziatureApp.m),
            decoration: BoxDecoration(
              color: colori.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
              border: Border.all(color: colori.primary.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    TestiContatti.vorrebbeContatto(nome),
                    style: tema.textTheme.titleMedium,
                  ),
                ),
                if (r.saluto.trim().isNotEmpty) ...[
                  const SizedBox(height: SpaziatureApp.s),
                  Text(
                    TestiContatti.saluto(r.saluto),
                    key: const Key('contatto_saluto'),
                    style: tema.textTheme.bodyLarge?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: SpaziatureApp.m),
                PulsanteConIndicatore(
                  chiave: const Key('contatto_accetta'),
                  etichetta: TestiContatti.accetta,
                  inCorso: azione.inCorso == AzioneContatto.accetta,
                  onPressed: occupato
                      ? null
                      : () => accettaRichiesta(
                          context,
                          ref,
                          uid: uid,
                          nome: nome,
                        ),
                ),
                const SizedBox(height: SpaziatureApp.s),
                PulsanteConIndicatore(
                  chiave: const Key('contatto_rifiuta'),
                  etichetta: TestiContatti.rifiuta,
                  secondario: true,
                  inCorso: azione.inCorso == AzioneContatto.rifiuta,
                  onPressed: occupato
                      ? null
                      : () => rifiutaRichiesta(
                          context,
                          ref,
                          uid: uid,
                          nome: nome,
                        ),
                ),
              ],
            ),
          );
        case StatoRelazione.contatto:
          final chatId = ref.watch(chatDirettaConProvider(uid));
          return PulsanteConIndicatore(
            chiave: const Key('contatto_scrivi'),
            etichetta: TestiContatti.scrivi(nome),
            onPressed: chatId == null
                ? null
                : () => context.push(Percorsi.chatDi(chatId)),
          );
        case StatoRelazione.inAttesaDiRiaprire:
          final dal = r.riapribileDal;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                enabled: false,
                label: TestiContatti.chiediContatto,
                excludeSemantics: true,
                child: const FilledButton(
                  key: Key('contatto_chiedi_disattivo'),
                  onPressed: null,
                  child: Text(TestiContatti.chiediContatto),
                ),
              ),
              if (dal != null) ...[
                const SizedBox(height: SpaziatureApp.xs),
                Text(
                  TestiContatti.riapriDal(dal),
                  key: const Key('contatto_riapri'),
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: colori.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          );
        case StatoRelazione.nonDisponibile:
          return Text(
            TestiContatti.nonDisponibile,
            key: const Key('contatto_non_disponibile'),
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyLarge?.copyWith(
              color: colori.onSurfaceVariant,
            ),
          );
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: SpaziatureApp.m),
      child: relazione.when(
        data: contenuto,
        loading: () => Center(
          child: Semantics(
            label: 'Caricamento delle azioni',
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        ),
        error: (_, _) => StatoMessaggio(
          icona: Icons.cloud_off_outlined,
          titolo: TestiContatti.erroreNessunaRete,
          azioni: [
            TextButton(
              key: const Key('contatto_riprova'),
              onPressed: () => ref.invalidate(documentoContattoProvider(uid)),
              child: const Text('Riprova'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stato "Richiesta inviata": riquadro non toccabile, con segno e testo.
class _StatoNonToccabile extends StatelessWidget {
  const _StatoNonToccabile({
    required this.chiave,
    required this.icona,
    required this.testo,
  });

  final Key chiave;
  final IconData icona;
  final String testo;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: testo,
      excludeSemantics: true,
      child: Container(
        key: chiave,
        constraints: const BoxConstraints(
          minHeight: SpaziatureApp.altezzaPulsante,
        ),
        padding: const EdgeInsets.symmetric(horizontal: SpaziatureApp.m),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
          border: Border.all(color: colori.outline),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icona, color: colori.onSurfaceVariant),
            const SizedBox(width: SpaziatureApp.s),
            Flexible(
              child: Text(
                testo,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colori.onSurfaceVariant,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
