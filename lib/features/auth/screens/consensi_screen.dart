import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../core/validazione/validatori_accesso.dart';
import '../../../models/errore_campo.dart';
import '../../../providers/azioni_accesso_provider.dart';
import '../widgets/caselle_consensi.dart';
import '../widgets/messaggio_errore.dart';
import '../widgets/pulsante_con_indicatore.dart';
import '../widgets/schermata_auth.dart';

/// Schermata "Consensi" (S3, spec §3.7).
class ConsensiScreen extends ConsumerStatefulWidget {
  const ConsensiScreen({super.key});

  @override
  ConsumerState<ConsensiScreen> createState() => _ConsensiScreenState();
}

class _ConsensiScreenState extends ConsumerState<ConsensiScreen> {
  bool _maggiorenne = false;
  bool _consensi = false;
  ErroreCampo? _erroreMaggiorenne;
  ErroreCampo? _erroreConsensi;

  Future<void> _continua() async {
    final erroreMaggiorenne = validaMaggiorenne(_maggiorenne);
    final erroreConsensi = validaConsensi(_consensi);
    setState(() {
      _erroreMaggiorenne = erroreMaggiorenne;
      _erroreConsensi = erroreConsensi;
    });
    if (erroreMaggiorenne != null || erroreConsensi != null) return;
    await ref.read(consensiProvider.notifier).salva(
          maggiorenne: _maggiorenne,
          consensiAccettati: _consensi,
        );
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(consensiProvider);
    final uscita = ref.watch(uscitaProvider);
    final occupato = stato.inCorso || uscita.inCorso;
    final errore = stato.errore ?? uscita.errore;

    return SchermataAuth(
      children: [
        Semantics(
          header: true,
          child: Text(
            TestiAuth.consensiTitolo,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: SpaziatureApp.m),
        Text(
          TestiAuth.consensiIntro,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: SpaziatureApp.m),
        CaselleConsensi(
          chiaveMaggiorenne: const Key('consensi_maggiorenne'),
          chiaveConsensi: const Key('consensi_accetto'),
          maggiorenne: _maggiorenne,
          consensi: _consensi,
          erroreMaggiorenne: _erroreMaggiorenne,
          erroreConsensi: _erroreConsensi,
          onMaggiorenne: (v) => setState(() {
            _maggiorenne = v;
            _erroreMaggiorenne = null;
          }),
          onConsensi: (v) => setState(() {
            _consensi = v;
            _erroreConsensi = null;
          }),
        ),
        if (errore != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('consensi_errore'),
            testo: TestiErrori.perAccesso(errore),
          ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('consensi_continua'),
          etichetta: TestiAuth.continua,
          inCorso: stato.inCorso,
          onPressed: occupato ? null : _continua,
        ),
        const SizedBox(height: SpaziatureApp.s),
        TextButton(
          key: const Key('consensi_esci'),
          onPressed: occupato
              ? null
              : () => ref.read(uscitaProvider.notifier).esci(),
          child: const Text(TestiAuth.esci),
        ),
      ],
    );
  }
}
