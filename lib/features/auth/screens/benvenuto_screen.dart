import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_auth.dart';
import '../../../core/theme/spaziature_app.dart';
import '../widgets/logo_popi.dart';
import '../widgets/pulsante_con_indicatore.dart';
import '../widgets/schermata_auth.dart';

/// Schermata "Benvenuto" (S1): scopo dell'app e due strade, crea o accedi.
class BenvenutoScreen extends StatelessWidget {
  const BenvenutoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SchermataAuth(
      centraVerticalmente: true,
      children: [
        const LogoPopi(),
        const SizedBox(height: SpaziatureApp.l),
        Text(
          TestiAuth.benvenutoFrase,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: SpaziatureApp.xl),
        PulsanteConIndicatore(
          chiave: const Key('benvenuto_crea_account'),
          etichetta: TestiAuth.creaUnAccount,
          onPressed: () => context.push(Percorsi.registrati),
        ),
        const SizedBox(height: SpaziatureApp.m),
        PulsanteConIndicatore(
          chiave: const Key('benvenuto_accedi'),
          etichetta: TestiAuth.accedi,
          secondario: true,
          onPressed: () => context.push(Percorsi.accedi),
        ),
      ],
    );
  }
}
