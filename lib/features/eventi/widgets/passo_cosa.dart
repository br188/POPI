import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_eventi.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_evento.dart';
import '../../../models/costanti_eventi.dart';
import '../../../models/costanti_profilo.dart';
import '../../../providers/eventi_provider.dart';
import 'campo_testo_evento.dart';

/// Passo 1 "Cosa": titolo, descrizione, tipo e fasce d'età (eventi.md §3.3).
class PassoCosa extends ConsumerWidget {
  const PassoCosa({super.key, required this.moduloId});

  final String? moduloId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stato = ref.watch(moduloEventoProvider(moduloId));
    final modulo = ref.read(moduloEventoProvider(moduloId).notifier);
    final errori = modulo.errori;
    final b = stato.bozza;
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CampoTestoEvento(
          key: const Key('campo_titolo'),
          etichetta: TestiEventi.campoTitolo,
          suggerimento: TestiEventi.titoloSuggerimento,
          valore: b.titolo,
          massimo: CostantiEventi.titoloMassimo,
          onCambia: (t) => modulo.aggiorna((x) => x.copia(titolo: t)),
          errore: erroreTesto(
            errori,
            CampoEvento.titolo,
            b.titolo,
            min: CostantiEventi.titoloMinimo,
            max: CostantiEventi.titoloMassimo,
          ),
        ),
        const SizedBox(height: SpaziatureApp.m),
        CampoTestoEvento(
          key: const Key('campo_descrizione'),
          etichetta: TestiEventi.campoDescrizione,
          aiuto: TestiEventi.descrizioneAiuto,
          valore: b.descrizione,
          massimo: CostantiEventi.descrizioneMassimo,
          minLines: 4,
          maxLines: 8,
          contatoreDa: CostantiEventi.contatoreDescrizioneDa,
          onCambia: (t) => modulo.aggiorna((x) => x.copia(descrizione: t)),
          errore: erroreTesto(
            errori,
            CampoEvento.descrizione,
            b.descrizione,
            min: CostantiEventi.descrizioneMinimo,
            max: CostantiEventi.descrizioneMassimo,
          ),
        ),
        const SizedBox(height: SpaziatureApp.m),
        Semantics(
          header: true,
          child: Text(
            TestiEventi.campoTipo,
            style: tema.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: SpaziatureApp.s),
        // Nessun valore predefinito: il tipo va scelto (CE2).
        SegmentedButton<bool>(
          key: const Key('campo_tipo'),
          emptySelectionAllowed: true,
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: true,
              icon: Icon(Icons.child_care_outlined),
              label: Text(TestiEventi.conBambini, key: Key('tipo_bambini')),
            ),
            ButtonSegment(
              value: false,
              icon: Icon(Icons.groups_outlined),
              label: Text(TestiEventi.soloPapa, key: Key('tipo_papa')),
            ),
          ],
          selected: {?b.conBambini},
          onSelectionChanged: (s) => modulo.aggiorna(
            (x) => s.isEmpty
                ? x
                : x.copia(
                    conBambini: s.first,
                    fasceBambini: s.first ? null : const [],
                  ),
          ),
        ),
        if (b.conBambini == true) ...[
          const SizedBox(height: SpaziatureApp.m),
          Semantics(
            header: true,
            child: Text(
              TestiEventi.fasceDomanda,
              style: tema.textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: SpaziatureApp.xs),
          Text(
            TestiEventi.fasceAiuto,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: SpaziatureApp.s),
          Wrap(
            spacing: SpaziatureApp.s,
            runSpacing: SpaziatureApp.xs,
            children: [
              for (final f in CostantiProfilo.fasceFigli)
                FilterChip(
                  key: Key('fascia_$f'),
                  label: Text(TestiProfilo.fascia(f)),
                  selected: b.fasceBambini.contains(f),
                  onSelected: (on) => modulo.aggiorna(
                    (x) => x.copia(
                      fasceBambini: on
                          ? [...x.fasceBambini, f]
                          : [...x.fasceBambini]..remove(f),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
