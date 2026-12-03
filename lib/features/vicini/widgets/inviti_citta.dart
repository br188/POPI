import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_citta.dart';
import '../../../core/theme/spaziature_app.dart';
import 'foglio_dove_cerchi.dart';

/// Scheda compatta in cima all'elenco quando il papà non ha la zona di casa
/// (citta-ricerca.md §3.4). Non si può eliminare, ma è piccola.
class InvitoZonaCasa extends StatelessWidget {
  const InvitoZonaCasa({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    return Container(
      key: const Key('invito_zona_casa'),
      margin: const EdgeInsets.only(top: SpaziatureApp.s + 4),
      padding: const EdgeInsets.all(SpaziatureApp.s + 4),
      decoration: BoxDecoration(
        color: colori.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        border: Border.all(color: colori.primary.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.home_outlined, size: 20, color: colori.primary),
          ),
          const SizedBox(width: SpaziatureApp.s + 2),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${TestiCitta.invitoZona} ',
                  style: tema.textTheme.bodyMedium,
                ),
                TextButton(
                  key: const Key('invito_zona_azione'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, SpaziatureApp.areaMinima),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  onPressed: () => context.push(Percorsi.zonaCasa),
                  child: const Text(TestiCitta.invitoZonaAzione),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Stato "Dove vuoi cercare papà?" (§3.3): al posto dell'elenco, con lo
/// stesso contenuto del foglio aperto in linea. Nessun permesso richiesto
/// finché il papà non tocca "Usa la mia posizione".
class SchedaDoveVuoiCercare extends StatelessWidget {
  const SchedaDoveVuoiCercare({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      key: const Key('dove_vuoi_cercare'),
      padding: const EdgeInsets.only(top: SpaziatureApp.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ExcludeSemantics(
              child: Icon(
                Icons.travel_explore,
                size: 56,
                color: tema.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: SpaziatureApp.m),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              TestiCitta.doveVuoiCercare,
              textAlign: TextAlign.center,
              style: tema.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: SpaziatureApp.m),
          ContenutoDoveCerchi(
            scorrevole: false,
            onFatto: () {},
          ),
        ],
      ),
    );
  }
}
