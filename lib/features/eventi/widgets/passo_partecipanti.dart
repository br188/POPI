import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_evento.dart';
import '../../../models/costanti_eventi.dart';
import '../../../providers/eventi_provider.dart';
import 'campo_testo_evento.dart';

/// Passo 4 "Partecipanti e costi": massimo da 2 a 30 e costo (§3.3, §3.6).
class PassoPartecipanti extends ConsumerWidget {
  const PassoPartecipanti({super.key, required this.moduloId});

  final String? moduloId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stato = ref.watch(moduloEventoProvider(moduloId));
    final modulo = ref.read(moduloEventoProvider(moduloId).notifier);
    final errori = modulo.errori;
    final b = stato.bozza;
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final minimo = b.partecipantiAttuali > CostantiEventi.partecipantiMinimo
        ? b.partecipantiAttuali
        : CostantiEventi.partecipantiMinimo;
    final erroreMax = errori[CampoEvento.maxPartecipanti];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            TestiEventi.quantiPapa,
            style: tema.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: SpaziatureApp.s),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.outlined(
              key: const Key('max_meno'),
              tooltip: TestiEventi.meno,
              onPressed: b.maxPartecipanti > minimo
                  ? () => modulo.aggiorna(
                      (x) => x.copia(maxPartecipanti: x.maxPartecipanti - 1),
                    )
                  : null,
              icon: const Icon(Icons.remove),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: SpaziatureApp.l),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  TestiEventi.numeroPartecipanti(b.maxPartecipanti),
                  key: const Key('max_valore'),
                  style: tema.textTheme.headlineSmall,
                ),
              ),
            ),
            IconButton.outlined(
              key: const Key('max_piu'),
              tooltip: TestiEventi.piu,
              onPressed: b.maxPartecipanti < CostantiEventi.partecipantiMassimo
                  ? () => modulo.aggiorna(
                      (x) => x.copia(maxPartecipanti: x.maxPartecipanti + 1),
                    )
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        if (stato.modifica && b.partecipantiAttuali > 1)
          Padding(
            padding: const EdgeInsets.only(top: SpaziatureApp.s),
            child: Text(
              TestiEventi.minimoPartecipanti(b.partecipantiAttuali),
              key: const Key('max_minimo'),
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: erroreMax == null ? colori.onSurfaceVariant : colori.error,
              ),
            ),
          ),
        const SizedBox(height: SpaziatureApp.l),
        Semantics(
          header: true,
          child: Text(
            TestiEventi.campoCosto,
            style: tema.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: SpaziatureApp.s),
        SegmentedButton<bool>(
          key: const Key('campo_costo'),
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: true,
              label: Text(TestiEventi.costoGratis, key: Key('costo_gratis')),
            ),
            ButtonSegment(
              value: false,
              label: Text(TestiEventi.costoPaga, key: Key('costo_paga')),
            ),
          ],
          selected: {b.gratuito},
          onSelectionChanged: (s) =>
              modulo.aggiorna((x) => x.copia(gratuito: s.first)),
        ),
        if (!b.gratuito) ...[
          const SizedBox(height: SpaziatureApp.m),
          CampoTestoEvento(
            key: const Key('campo_nota_costo'),
            etichetta: TestiEventi.campoNotaCosto,
            suggerimento: TestiEventi.notaCostoSuggerimento,
            valore: b.notaCosto,
            massimo: CostantiEventi.notaCostoMassimo,
            onCambia: (t) => modulo.aggiorna((x) => x.copia(notaCosto: t)),
            errore: erroreTesto(
              errori,
              CampoEvento.notaCosto,
              b.notaCosto,
              min: 0,
              max: CostantiEventi.notaCostoMassimo,
            ),
          ),
        ],
      ],
    );
  }
}
