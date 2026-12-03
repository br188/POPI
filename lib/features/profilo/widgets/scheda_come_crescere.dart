import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/affidabilita.dart';
import '../../../models/profilo.dart';

/// Scheda privata "Come crescere" (affidabilita.md §6.3, M1): anzianità e
/// completezza del profilo. Solo presentazione, visibile solo al proprietario.
class SchedaComeCrescere extends StatelessWidget {
  const SchedaComeCrescere({
    super.key,
    required this.profilo,
    @visibleForTesting this.adesso,
  });

  final Profilo profilo;

  /// Istante di riferimento per i test; in uso normale è l'ora corrente.
  final DateTime? adesso;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ora = adesso ?? DateTime.now();
    final giorni = giorniDiProfilo(profilo, ora);
    final elementi = <(String, bool)>[
      (TestiCrescere.elementoFoto, profilo.fotoAggiornataIl != null),
      (TestiCrescere.elementoPresentazione, haPresentazione(profilo)),
      (TestiCrescere.elementoFigli, haFigliIndicati(profilo)),
    ];
    final fatti = elementiCompletezza(profilo);
    // Soglie solo nella funzione condivisa (P1.4-R1, AFF.2).
    final attivo =
        livelloAffidabilita(profilo, ora) == LivelloAffidabilita.attivo;
    return Card(
      key: const Key('scheda_come_crescere'),
      child: Padding(
        padding: const EdgeInsets.all(SpaziatureApp.m),
        child: Semantics(
          container: true,
          label: TestiCrescere.titolo,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(TestiCrescere.titolo, style: tema.textTheme.titleMedium),
              const SizedBox(height: SpaziatureApp.s),
              Text(
                TestiCrescere.nota,
                style: tema.textTheme.bodySmall?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: SpaziatureApp.m),
              Text(
                TestiCrescere.anzianitaTitolo,
                style: tema.textTheme.titleSmall,
              ),
              Text(
                giorni < 1 ? TestiCrescere.oggi : TestiCrescere.giorni(giorni),
                key: const Key('crescere_anzianita'),
              ),
              Text(
                TestiCrescere.anzianitaSoglia,
                style: tema.textTheme.bodySmall,
              ),
              const SizedBox(height: SpaziatureApp.m),
              Text(
                TestiCrescere.completezzaTitolo,
                style: tema.textTheme.titleSmall,
              ),
              Text(
                TestiCrescere.completezza(fatti),
                key: const Key('crescere_completezza'),
              ),
              for (final e in elementi)
                Row(
                  children: [
                    Icon(
                      e.$2 ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 18,
                      semanticLabel: e.$2 ? 'fatto' : 'da fare',
                    ),
                    const SizedBox(width: SpaziatureApp.s),
                    Expanded(child: Text(e.$1)),
                  ],
                ),
              if (!attivo) ...[
                const SizedBox(height: SpaziatureApp.s),
                Text(
                  TestiCrescere.livelloNuovo,
                  key: const Key('crescere_livello'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
