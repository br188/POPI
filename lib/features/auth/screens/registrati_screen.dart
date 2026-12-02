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
import '../widgets/caselle_consensi.dart';
import '../widgets/messaggio_errore.dart';
import '../widgets/pulsante_con_indicatore.dart';
import '../widgets/schermata_auth.dart';

/// Schermata "Registrati" (S1, spec §3.3).
class RegistratiScreen extends ConsumerStatefulWidget {
  const RegistratiScreen({super.key});

  @override
  ConsumerState<RegistratiScreen> createState() => _RegistratiScreenState();
}

class _RegistratiScreenState extends ConsumerState<RegistratiScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _conferma = TextEditingController();
  bool _maggiorenne = false;
  bool _consensi = false;

  ErroreCampo? _erroreEmail;
  ErroreCampo? _errorePassword;
  ErroreCampo? _erroreConferma;
  ErroreCampo? _erroreMaggiorenne;
  ErroreCampo? _erroreConsensi;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _conferma.dispose();
    super.dispose();
  }

  /// Nasconde l'errore del servizio quando l'utente modifica qualcosa.
  void _pulisciErroreServizio() {
    if (ref.read(registrazioneProvider).errore != null) {
      ref.read(registrazioneProvider.notifier).reimposta();
    }
  }

  Future<void> _invia() async {
    final email = pulisciEmail(_email.text);
    final erroreEmail = validaEmail(email);
    final errorePassword = validaPasswordNuova(_password.text);
    final erroreConferma =
        validaConfermaPassword(_password.text, _conferma.text);
    final erroreMaggiorenne = validaMaggiorenne(_maggiorenne);
    final erroreConsensi = validaConsensi(_consensi);
    setState(() {
      _erroreEmail = erroreEmail;
      _errorePassword = errorePassword;
      _erroreConferma = erroreConferma;
      _erroreMaggiorenne = erroreMaggiorenne;
      _erroreConsensi = erroreConsensi;
    });
    if ([
      erroreEmail,
      errorePassword,
      erroreConferma,
      erroreMaggiorenne,
      erroreConsensi,
    ].any((e) => e != null)) {
      return;
    }
    await ref.read(registrazioneProvider.notifier).registra(
          email: email,
          password: _password.text,
          maggiorenne: _maggiorenne,
          consensiAccettati: _consensi,
        );
    // In caso di successo ci pensa il router a cambiare schermata.
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(registrazioneProvider);
    final errore = stato.errore;

    // Errori del servizio che appartengono a un campo.
    final String? erroreEmailTesto = _erroreEmail != null
        ? TestiErrori.perCampo(_erroreEmail!)
        : (errore == ErroreAccesso.emailGiaRegistrata ||
                errore == ErroreAccesso.emailNonValida)
            ? TestiErrori.perAccesso(errore!)
            : null;
    final String? errorePasswordTesto = _errorePassword != null
        ? TestiErrori.perCampo(_errorePassword!)
        : errore == ErroreAccesso.passwordDebole
            ? TestiErrori.perAccesso(errore!)
            : null;
    final erroreGenerale = switch (errore) {
      null ||
      ErroreAccesso.emailGiaRegistrata ||
      ErroreAccesso.emailNonValida ||
      ErroreAccesso.passwordDebole =>
        null,
      _ => TestiErrori.perAccesso(errore),
    };

    return SchermataAuth(
      mostraIndietro: true,
      children: [
        Semantics(
          header: true,
          child: Text(
            TestiAuth.registratiTitolo,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: SpaziatureApp.l),
        CampoEmail(
          chiave: const Key('registrati_email'),
          controller: _email,
          errore: erroreEmailTesto,
          onChanged: (_) {
            _pulisciErroreServizio();
            if (_erroreEmail != null) setState(() => _erroreEmail = null);
          },
        ),
        const SizedBox(height: SpaziatureApp.m),
        CampoPassword(
          chiave: const Key('registrati_password'),
          controller: _password,
          nuova: true,
          errore: errorePasswordTesto,
          aiuto: TestiAuth.suggerimentoPassword,
          onChanged: (_) {
            _pulisciErroreServizio();
            if (_errorePassword != null) setState(() => _errorePassword = null);
          },
        ),
        const SizedBox(height: SpaziatureApp.m),
        CampoPassword(
          chiave: const Key('registrati_conferma'),
          controller: _conferma,
          nuova: true,
          etichetta: TestiAuth.campoConferma,
          azioneTastiera: TextInputAction.done,
          errore: _erroreConferma != null
              ? TestiErrori.perCampo(_erroreConferma!)
              : null,
          onChanged: (_) {
            if (_erroreConferma != null) setState(() => _erroreConferma = null);
          },
        ),
        const SizedBox(height: SpaziatureApp.m),
        CaselleConsensi(
          chiaveMaggiorenne: const Key('registrati_maggiorenne'),
          chiaveConsensi: const Key('registrati_consensi'),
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
        if (erroreGenerale != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('registrati_errore'),
            testo: erroreGenerale,
          ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('registrati_invia'),
          etichetta: TestiAuth.creaAccount,
          inCorso: stato.inCorso,
          onPressed: _invia,
        ),
        const SizedBox(height: SpaziatureApp.s),
        TextButton(
          onPressed: stato.inCorso
              ? null
              : () => context.pushReplacement(Percorsi.accedi),
          child: const Text(TestiAuth.haiGiaUnAccount),
        ),
      ],
    );
  }
}
