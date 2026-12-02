import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../core/validazione/validatori_accesso.dart';
import '../../../models/errore_campo.dart';
import '../../../providers/azioni_accesso_provider.dart';
import '../widgets/campi_auth.dart';
import '../widgets/messaggio_errore.dart';
import '../widgets/pulsante_con_indicatore.dart';
import '../widgets/schermata_auth.dart';

/// Schermata "Recupero password" (S1, spec §3.6).
///
/// [emailIniziale] è l'email già scritta in Accedi, se presente.
class RecuperoPasswordScreen extends ConsumerStatefulWidget {
  const RecuperoPasswordScreen({super.key, this.emailIniziale});

  final String? emailIniziale;

  @override
  ConsumerState<RecuperoPasswordScreen> createState() =>
      _RecuperoPasswordScreenState();
}

class _RecuperoPasswordScreenState
    extends ConsumerState<RecuperoPasswordScreen> {
  late final TextEditingController _email =
      TextEditingController(text: widget.emailIniziale ?? '');
  ErroreCampo? _erroreEmail;
  bool _inviato = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _invia() async {
    final email = pulisciEmail(_email.text);
    final errore = validaEmail(email);
    setState(() => _erroreEmail = errore);
    if (errore != null) return;
    final riuscito =
        await ref.read(recuperoPasswordProvider.notifier).invia(email);
    if (mounted) setState(() => _inviato = riuscito);
  }

  void _tornaAllAccesso() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Percorsi.accedi);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(recuperoPasswordProvider);
    final errore = stato.errore;
    return SchermataAuth(
      mostraIndietro: true,
      children: [
        Semantics(
          header: true,
          child: Text(
            TestiAuth.recuperoTitolo,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: SpaziatureApp.m),
        Text(
          TestiAuth.recuperoIntro,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: SpaziatureApp.l),
        CampoEmail(
          chiave: const Key('recupero_email'),
          controller: _email,
          azioneTastiera: TextInputAction.done,
          errore: _erroreEmail != null
              ? TestiErrori.perCampo(_erroreEmail!)
              : null,
          onChanged: (_) {
            if (_erroreEmail != null) setState(() => _erroreEmail = null);
            if (_inviato) setState(() => _inviato = false);
          },
          onSubmitted: (_) => _invia(),
        ),
        if (errore != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('recupero_errore'),
            testo: TestiErrori.perAccesso(errore),
          ),
        ] else if (_inviato) ...[
          const SizedBox(height: SpaziatureApp.m),
          const MessaggioAuth(
            chiave: Key('recupero_esito'),
            errore: false,
            testo: TestiAuth.recuperoEsito,
          ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('recupero_invia'),
          etichetta: TestiAuth.inviaLink,
          inCorso: stato.inCorso,
          onPressed: _invia,
        ),
        const SizedBox(height: SpaziatureApp.s),
        TextButton(
          key: const Key('recupero_torna'),
          onPressed: _tornaAllAccesso,
          child: const Text(TestiAuth.tornaAllAccesso),
        ),
      ],
    );
  }
}
