import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/azioni_accesso_provider.dart';
import '../../../providers/profilo_provider.dart';
import '../../auth/widgets/logo_popi.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import '../../auth/widgets/schermata_auth.dart';

/// Schermata "Home" (S4): segnaposto con saluto e "Esci" con conferma.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _esci(BuildContext context, WidgetRef ref) async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (contesto) => AlertDialog(
        title: const Text(TestiAuth.esciTitolo),
        actions: [
          TextButton(
            key: const Key('home_esci_annulla'),
            onPressed: () => Navigator.of(contesto).pop(false),
            child: const Text(TestiAuth.annulla),
          ),
          FilledButton(
            key: const Key('home_esci_conferma'),
            onPressed: () => Navigator.of(contesto).pop(true),
            child: const Text(TestiAuth.esciConferma),
          ),
        ],
      ),
    );
    if (conferma == true) {
      await ref.read(uscitaProvider.notifier).esci();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uscita = ref.watch(uscitaProvider);
    final nome = ref.watch(profiloUtenteProvider).value?.nomeVisualizzato;
    return SchermataAuth(
      centraVerticalmente: true,
      children: [
        const LogoPopi(grande: false),
        const SizedBox(height: SpaziatureApp.l),
        Semantics(
          header: true,
          child: Text(
            nome == null || nome.isEmpty
                ? TestiAuth.homeSaluto
                : TestiProfilo.saluto(nome),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: SpaziatureApp.m),
        Text(
          TestiAuth.homeTesto,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        if (uscita.errore != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(testo: TestiErrori.perAccesso(uscita.errore!)),
        ],
        const SizedBox(height: SpaziatureApp.xl),
        PulsanteConIndicatore(
          chiave: const Key('home_profilo'),
          etichetta: TestiProfilo.vaiAlProfilo,
          onPressed: () => context.push(Percorsi.profilo),
        ),
        const SizedBox(height: SpaziatureApp.s),
        PulsanteConIndicatore(
          chiave: const Key('home_esci'),
          etichetta: TestiAuth.esci,
          secondario: true,
          inCorso: uscita.inCorso,
          onPressed: () => _esci(context, ref),
        ),
      ],
    );
  }
}
