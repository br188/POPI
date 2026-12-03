import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/screens/accedi_screen.dart';
import '../../features/auth/screens/avvio_screen.dart';
import '../../features/auth/screens/benvenuto_screen.dart';
import '../../features/auth/screens/consensi_screen.dart';
import '../../features/auth/screens/recupero_password_screen.dart';
import '../../features/auth/screens/registrati_screen.dart';
import '../../features/auth/screens/testo_legale_screen.dart';
import '../../features/auth/screens/verifica_email_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/vicini/screens/affidabilita_screen.dart';
import '../../features/vicini/screens/scheda_papa_screen.dart';
import '../../features/profilo/screens/modifica_profilo_screen.dart';
import '../../features/profilo/screens/onboarding_screen.dart';
import '../../features/profilo/screens/profilo_screen.dart';
import '../../models/stato_accesso.dart';
import '../../models/tipo_testo_legale.dart';
import '../../providers/stato_accesso_provider.dart';
import 'percorsi.dart';
import 'reindirizzamento.dart';

/// Router dell'app, creato una sola volta e collegato allo stato di accesso.
///
/// Quando `statoAccessoProvider` cambia (accesso, uscita, email verificata,
/// consensi salvati...) il router ricontrolla il percorso corrente con
/// [reindirizzamento] e porta l'utente alla schermata giusta.
final routerProvider = Provider<GoRouter>((ref) {
  // ValueNotifier: avvisa go_router (refreshListenable) a ogni cambio di stato.
  final stato = ValueNotifier<StatoAccesso>(ref.read(statoAccessoProvider));
  ref.listen<StatoAccesso>(
    statoAccessoProvider,
    (_, nuovo) => stato.value = nuovo,
  );

  final router = GoRouter(
    initialLocation: Percorsi.avvio,
    refreshListenable: stato,
    redirect: (context, state) => reindirizzamento(stato.value, state.uri.path),
    routes: [
      GoRoute(
        path: Percorsi.avvio,
        builder: (context, state) => const AvvioScreen(),
      ),
      GoRoute(
        path: Percorsi.benvenuto,
        builder: (context, state) => const BenvenutoScreen(),
      ),
      GoRoute(
        path: Percorsi.accedi,
        builder: (context, state) => const AccediScreen(),
      ),
      GoRoute(
        path: Percorsi.registrati,
        builder: (context, state) => const RegistratiScreen(),
      ),
      GoRoute(
        path: Percorsi.recuperoPassword,
        builder: (context, state) => RecuperoPasswordScreen(
          emailIniziale: state.extra is String ? state.extra! as String : null,
        ),
      ),
      GoRoute(
        path: Percorsi.verificaEmail,
        builder: (context, state) => const VerificaEmailScreen(),
      ),
      GoRoute(
        path: Percorsi.consensi,
        builder: (context, state) => const ConsensiScreen(),
      ),
      GoRoute(
        path: Percorsi.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: Percorsi.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: Percorsi.profilo,
        builder: (context, state) => const ProfiloScreen(),
        routes: [
          GoRoute(
            // Percorso relativo: diventa /profilo/modifica (Percorsi.profiloModifica).
            path: 'modifica',
            builder: (context, state) => const ModificaProfiloScreen(),
          ),
        ],
      ),
      GoRoute(
        path: Percorsi.papa,
        // Il proprio uid porta al proprio profilo, prima di ogni lettura.
        redirect: (context, state) =>
            state.pathParameters['uid'] == ref.read(statoAccessoProvider).uid
            ? Percorsi.profilo
            : null,
        builder: (context, state) =>
            SchedaPapaScreen(uid: state.pathParameters['uid']!),
      ),
      GoRoute(
        path: Percorsi.affidabilita,
        builder: (context, state) => const AffidabilitaScreen(),
      ),
      GoRoute(
        path: Percorsi.informativa,
        builder: (context, state) =>
            const TestoLegaleScreen(tipo: TipoTestoLegale.informativa),
      ),
      GoRoute(
        path: Percorsi.termini,
        builder: (context, state) =>
            const TestoLegaleScreen(tipo: TipoTestoLegale.termini),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    stato.dispose();
  });
  return router;
});
