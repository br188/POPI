import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_auth.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/stato_accesso_provider.dart';
import '../widgets/logo_popi.dart';
import '../widgets/pulsante_con_indicatore.dart';
import '../widgets/schermata_auth.dart';

/// Schermata "Avvio" (S0): logo e caricamento; dopo 10 s senza stato mostra
/// il messaggio di rete e "Riprova" (spec §3.1).
class AvvioScreen extends ConsumerWidget {
  const AvvioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final errore = ref.watch(statoAccessoProvider).errore;
    return SchermataAuth(
      centraVerticalmente: true,
      children: [
        const LogoPopi(),
        const SizedBox(height: SpaziatureApp.xl),
        if (errore == null)
          // Testo fisso e non uno spinner animato: il test del router (S0) usa
          // pumpAndSettle, che non terminerebbe con un'animazione infinita.
          Semantics(
            liveRegion: true,
            child: Text(
              TestiAuth.avvioCaricamento,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          )
        else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              TestiAuth.avvioNonConnesso,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          const SizedBox(height: SpaziatureApp.l),
          PulsanteConIndicatore(
            chiave: const Key('avvio_riprova'),
            etichetta: TestiAuth.riprova,
            onPressed: () => ref.invalidate(flussoStatoAccessoProvider),
          ),
        ],
      ],
    );
  }
}
