import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_evento.dart';
import '../../../models/errore_eventi.dart';
import '../../../models/evento.dart';
import '../../../providers/eventi_provider.dart';
import '../../../providers/servizi_provider.dart';
import 'scheda_evento.dart';

/// Passo 5 "Riepilogo": la card come apparirà nell'elenco e le sezioni con
/// "Modifica" che riporta al passo (§3.3).
class PassoRiepilogo extends ConsumerWidget {
  const PassoRiepilogo({super.key, required this.moduloId});

  final String? moduloId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stato = ref.watch(moduloEventoProvider(moduloId));
    final modulo = ref.read(moduloEventoProvider(moduloId).notifier);
    final adesso = ref.watch(orologioProvider)();
    final b = stato.bozza;
    final dati = b.dati(adesso);
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final anteprima = dati == null
        ? null
        : Evento(
            id: 'anteprima',
            organizzatore: '',
            titolo: dati.titolo,
            descrizione: dati.descrizione,
            conBambini: dati.conBambini,
            fasceBambini: dati.fasceBambini,
            inizio: dati.inizio,
            fine: dati.fine,
            luogoNome: dati.luogoNome,
            indirizzo: dati.indirizzo,
            comune: dati.comune,
            luogo: dati.luogo,
            geohash4: dati.geohash4,
            maxPartecipanti: dati.maxPartecipanti,
            numeroPartecipanti: b.partecipantiAttuali,
            gratuito: dati.gratuito,
            notaCosto: dati.notaCosto,
            stato: StatoEvento.attivo,
          );
    Widget sezione(PassoEvento passo, List<Widget> contenuto) => Padding(
      padding: const EdgeInsets.only(top: SpaziatureApp.m),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(SpaziatureApp.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        TestiEventi.nomePasso(passo),
                        style: tema.textTheme.titleMedium,
                      ),
                    ),
                  ),
                  TextButton(
                    key: Key('riepilogo_modifica_${passo.name}'),
                    onPressed: () => modulo.vaiA(passo),
                    child: Semantics(
                      label: TestiEventi.modificaSezione(
                        TestiEventi.nomePasso(passo),
                      ),
                      excludeSemantics: true,
                      child: const Text(TestiEventi.modifica),
                    ),
                  ),
                ],
              ),
              ...contenuto,
            ],
          ),
        ),
      ),
    );
    Text riga(String t, {bool secondaria = false}) => Text(
      t,
      style: tema.textTheme.bodyLarge?.copyWith(
        color: secondaria ? colori.onSurfaceVariant : null,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (anteprima != null) ...[
          Text(
            TestiEventi.comeApparira,
            style: tema.textTheme.titleSmall?.copyWith(
              color: colori.onSurfaceVariant,
            ),
          ),
          SchedaEvento(evento: anteprima),
        ],
        sezione(PassoEvento.cosa, [
          riga(b.titolo.trim()),
          const SizedBox(height: SpaziatureApp.xs),
          riga(
            b.conBambini == true
                ? TestiEventi.conBambiniFasce(b.fasceBambini)
                : TestiEventi.soloPapa,
            secondaria: true,
          ),
          const SizedBox(height: SpaziatureApp.xs),
          riga(b.descrizione.trim(), secondaria: true),
        ]),
        sezione(PassoEvento.quando, [
          if (b.inizio != null && b.fine != null)
            riga(TestiEventi.quandoDettaglio(b.inizio!, b.fine!)),
        ]),
        sezione(PassoEvento.dove, [
          riga(b.luogoNome.trim()),
          if (b.indirizzo.trim().isNotEmpty)
            riga(b.indirizzo.trim(), secondaria: true),
          if (b.comune.isNotEmpty) riga(b.comune, secondaria: true),
        ]),
        sezione(PassoEvento.partecipanti, [
          riga(
            TestiEventi.postiOccupati(b.partecipantiAttuali, b.maxPartecipanti),
          ),
          riga(
            b.gratuito
                ? TestiEventi.gratis
                : (b.notaCosto.trim().isEmpty
                      ? TestiEventi.costoPaga
                      : b.notaCosto.trim()),
            secondaria: true,
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: SpaziatureApp.m),
          child: Row(
            key: const Key('avviso_visibilita'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.visibility_outlined, size: 20, color: colori.primary),
              const SizedBox(width: SpaziatureApp.s + 2),
              Expanded(
                child: Text(
                  TestiEventi.avvisoVisibilitaEvento,
                  style: tema.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        if (stato.errore != null)
          Padding(
            padding: const EdgeInsets.only(top: SpaziatureApp.m),
            child: Semantics(
              liveRegion: true,
              child: Container(
                key: const Key('modulo_errore'),
                padding: const EdgeInsets.all(SpaziatureApp.s + 4),
                decoration: BoxDecoration(
                  color: colori.error.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
                  border: Border.all(color: colori.error),
                ),
                child: Text(
                  stato.errore == ErroreEventi.nessunaRete
                      ? TestiEventi.serveRetePubblicare
                      : TestiEventi.perErrore(stato.errore!),
                  style: tema.textTheme.bodyMedium,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
