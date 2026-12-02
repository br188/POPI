import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/errore_accesso.dart';
import '../../../providers/azioni_accesso_provider.dart';
import '../../../providers/stato_accesso_provider.dart';
import '../widgets/messaggio_errore.dart';
import '../widgets/pulsante_con_indicatore.dart';
import '../widgets/schermata_auth.dart';

/// Durata dell'attesa prima di poter reinviare l'email (spec §3.4).
const int secondiAttesaReinvio = 60;

/// Schermata "Verifica email" (S2, spec §3.4).
class VerificaEmailScreen extends ConsumerStatefulWidget {
  const VerificaEmailScreen({super.key});

  @override
  ConsumerState<VerificaEmailScreen> createState() =>
      _VerificaEmailScreenState();
}

class _VerificaEmailScreenState extends ConsumerState<VerificaEmailScreen> {
  Timer? _timer;
  int _secondiRimasti = 0;
  bool _nonConfermata = false;
  bool _reinviata = false;

  @override
  void initState() {
    super.initState();
    // La prima email è appena partita: l'attesa di 60 s parte all'arrivo.
    _avviaContoAllaRovescia();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _avviaContoAllaRovescia() {
    _timer?.cancel();
    setState(() => _secondiRimasti = secondiAttesaReinvio);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _secondiRimasti--);
      if (_secondiRimasti <= 0) t.cancel();
    });
  }

  Future<void> _hoConfermato() async {
    setState(() {
      _nonConfermata = false;
      _reinviata = false;
    });
    final verificata =
        await ref.read(ricaricaUtenteProvider.notifier).ricarica();
    if (!mounted || verificata) return; // se verificata, il router cambia schermata
    setState(() {
      _nonConfermata = ref.read(ricaricaUtenteProvider).errore == null;
    });
  }

  Future<void> _reinvia() async {
    setState(() {
      _nonConfermata = false;
      _reinviata = false;
    });
    final riuscito = await ref.read(reinvioVerificaProvider.notifier).invia();
    if (!mounted || !riuscito) return;
    setState(() => _reinviata = true);
    _avviaContoAllaRovescia();
  }

  Future<void> _esci() async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (contesto) => AlertDialog(
        title: const Text(TestiAuth.esciVerificaTitolo),
        content: const Text(TestiAuth.esciVerificaTesto),
        actions: [
          TextButton(
            key: const Key('verifica_esci_annulla'),
            onPressed: () => Navigator.of(contesto).pop(false),
            child: const Text(TestiAuth.annulla),
          ),
          FilledButton(
            key: const Key('verifica_esci_conferma'),
            onPressed: () => Navigator.of(contesto).pop(true),
            child: const Text(TestiAuth.esciConferma),
          ),
        ],
      ),
    );
    if (conferma == true && mounted) {
      await ref.read(uscitaProvider.notifier).esci();
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(statoAccessoProvider).email;
    final ricarica = ref.watch(ricaricaUtenteProvider);
    final reinvio = ref.watch(reinvioVerificaProvider);
    final uscita = ref.watch(uscitaProvider);
    final occupato = ricarica.inCorso || reinvio.inCorso || uscita.inCorso;
    final ErroreAccesso? errore =
        ricarica.errore ?? reinvio.errore ?? uscita.errore;
    final inAttesa = _secondiRimasti > 0;

    return SchermataAuth(
      children: [
        Semantics(
          header: true,
          child: Text(
            TestiAuth.verificaTitolo,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: SpaziatureApp.m),
        Text(
          email == null
              ? TestiAuth.verificaTestoSenzaEmail
              : TestiAuth.verificaTesto(email),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        if (errore != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('verifica_errore'),
            testo: TestiErrori.perAccesso(errore),
          ),
        ] else if (_nonConfermata) ...[
          const SizedBox(height: SpaziatureApp.m),
          const MessaggioAuth(
            chiave: Key('verifica_non_confermata'),
            testo: TestiAuth.emailNonConfermata,
          ),
        ] else if (_reinviata) ...[
          const SizedBox(height: SpaziatureApp.m),
          const MessaggioAuth(
            chiave: Key('verifica_reinviata'),
            errore: false,
            testo: TestiAuth.emailReinviata,
          ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('verifica_confermato'),
          etichetta: TestiAuth.hoConfermato,
          inCorso: ricarica.inCorso,
          onPressed: occupato ? null : _hoConfermato,
        ),
        const SizedBox(height: SpaziatureApp.m),
        PulsanteConIndicatore(
          chiave: const Key('verifica_reinvia'),
          etichetta: inAttesa
              ? TestiAuth.inviaDiNuovoConto(_secondiRimasti)
              : TestiAuth.inviaDiNuovo,
          secondario: true,
          inCorso: reinvio.inCorso,
          onPressed: (occupato || inAttesa) ? null : _reinvia,
        ),
        const SizedBox(height: SpaziatureApp.s),
        TextButton(
          key: const Key('verifica_esci'),
          onPressed: occupato ? null : _esci,
          child: const Text(TestiAuth.usaAltraEmail),
        ),
      ],
    );
  }
}
