import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_citta.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/zona.dart';
import '../../../providers/zona_provider.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';

/// Ricerca della città a mano (profilo.md §3.3): si sceglie un risultato
/// della lista, mai un testo libero.
class RicercaCitta extends ConsumerWidget {
  const RicercaCitta({
    super.key,
    required this.scelta,
    required this.onScelta,
  });

  final Zona? scelta;
  final ValueChanged<Zona> onScelta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ricerca = ref.watch(ricercaCittaProvider);
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('campo_citta'),
          autofocus: false,
          textInputAction: TextInputAction.search,
          textCapitalization: TextCapitalization.words,
          onChanged: ref.read(ricercaCittaProvider.notifier).aggiornaTesto,
          decoration: const InputDecoration(
            labelText: TestiCitta.cercaTuoComune,
            helperText: TestiCitta.soloItalia,
            helperMaxLines: 2,
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: SpaziatureApp.s),
        if (ricerca.inCorso)
          const Padding(
            padding: EdgeInsets.all(SpaziatureApp.m),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (ricerca.errore != null) ...[
          MessaggioAuth(
            chiave: const Key('ricerca_errore'),
            testo: TestiProfilo.perErrore(ricerca.errore!),
          ),
          const SizedBox(height: SpaziatureApp.s),
          PulsanteConIndicatore(
            chiave: const Key('ricerca_riprova'),
            etichetta: TestiProfilo.riprova,
            secondario: true,
            onPressed: ref.read(ricercaCittaProvider.notifier).riprova,
          ),
        ] else if (ricerca.nessunRisultato)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.s),
            child: Text(
              TestiCitta.nessunComune,
              key: const Key('ricerca_nessuna'),
              style: tema.textTheme.bodyMedium,
            ),
          )
        else
          for (final zona in ricerca.risultati)
            ListTile(
              key: Key('citta_${zona.citta}_${zona.provincia}'),
              minTileHeight: SpaziatureApp.areaMinima,
              selected: zona == scelta,
              selectedColor: tema.colorScheme.primary,
              leading: const Icon(Icons.place_outlined),
              title: Text(TestiProfilo.cittaProvincia(zona.citta, zona.provincia)),
              trailing: zona == scelta ? const Icon(Icons.check) : null,
              onTap: () => onScelta(zona),
            ),
      ],
    );
  }
}
