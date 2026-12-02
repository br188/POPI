import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../core/validazione/validatori_accesso.dart';
import '../../../models/errore_accesso.dart';
import '../../../models/errore_campo.dart';
import '../../../providers/azioni_accesso_provider.dart';
import '../widgets/campi_auth.dart';
import '../widgets/messaggio_errore.dart';
import '../widgets/pulsante_con_indicatore.dart';
import '../widgets/schermata_auth.dart';

/// Schermata "Accedi" (S1, spec §3.5).
class AccediScreen extends ConsumerStatefulWidget {
  const AccediScreen({super.key});

  @override
  ConsumerState<AccediScreen> createState() => _AccediScreenState();
}

class _AccediScreenState extends ConsumerState<AccediScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  ErroreCampo? _erroreEmail;
  ErroreCampo? _errorePassword;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _pulisciErroreServizio() {
    if (ref.read(accessoProvider).errore != null) {
      ref.read(accessoProvider.notifier).reimposta();
    }
  }

  Future<void> _accedi() async {
    final email = pulisciEmail(_email.text);
    final erroreEmail = validaEmail(email);
    final errorePassword = validaPasswordAccesso(_password.text);
    setState(() {
      _erroreEmail = erroreEmail;
      _errorePassword = errorePassword;
    });
    if (erroreEmail != null || errorePassword != null) return;

    final riuscito = await ref
        .read(accessoProvider.notifier)
        .accedi(email: email, password: _password.text);
    if (!mounted || riuscito) return;
    // Credenziali errate: la password si svuota, l'email resta (spec §4).
    if (ref.read(accessoProvider).errore == ErroreAccesso.credenzialiErrate) {
      _password.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(accessoProvider);
    final errore = stato.errore;
    final String? erroreEmailTesto = _erroreEmail != null
        ? TestiErrori.perCampo(_erroreEmail!)
        : errore == ErroreAccesso.emailNonValida
            ? TestiErrori.perAccesso(errore!)
            : null;

    return SchermataAuth(
      mostraIndietro: true,
      children: [
        Semantics(
          header: true,
          child: Text(
            TestiAuth.accediTitolo,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: SpaziatureApp.l),
        CampoEmail(
          chiave: const Key('accedi_email'),
          controller: _email,
          errore: erroreEmailTesto,
          onChanged: (_) {
            _pulisciErroreServizio();
            if (_erroreEmail != null) setState(() => _erroreEmail = null);
          },
        ),
        const SizedBox(height: SpaziatureApp.m),
        CampoPassword(
          chiave: const Key('accedi_password'),
          controller: _password,
          azioneTastiera: TextInputAction.done,
          errore: _errorePassword != null
              ? TestiErrori.perCampo(_errorePassword!)
              : null,
          onChanged: (_) {
            _pulisciErroreServizio();
            if (_errorePassword != null) setState(() => _errorePassword = null);
          },
          onSubmitted: (_) => _accedi(),
        ),
        if (errore != null && errore != ErroreAccesso.emailNonValida) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('accedi_errore'),
            testo: TestiErrori.perAccesso(errore),
          ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('accedi_invia'),
          etichetta: TestiAuth.accedi,
          inCorso: stato.inCorso,
          onPressed: _accedi,
        ),
        const SizedBox(height: SpaziatureApp.s),
        TextButton(
          key: const Key('accedi_password_dimenticata'),
          onPressed: stato.inCorso
              ? null
              : () {
                  final email = pulisciEmail(_email.text);
                  context.push(
                    Percorsi.recuperoPassword,
                    extra: email.isEmpty ? null : email,
                  );
                },
          child: const Text(TestiAuth.passwordDimenticata),
        ),
        TextButton(
          onPressed: stato.inCorso
              ? null
              : () => context.pushReplacement(Percorsi.registrati),
          child: const Text(TestiAuth.nonHaiUnAccount),
        ),
      ],
    );
  }
}
