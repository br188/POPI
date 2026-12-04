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
import '../../features/chat/screens/conversazione_evento_screen.dart';
import '../../features/chat/screens/conversazione_screen.dart';
import '../../features/chat/screens/messaggi_screen.dart';
import '../../features/contatti/screens/contatti_screen.dart';
import '../../features/eventi/screens/dettaglio_evento_screen.dart';
import '../../features/eventi/screens/eventi_screen.dart';
import '../../features/eventi/screens/modulo_evento_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/home/widgets/guscio_app.dart';
import '../../features/sicurezza/screens/bloccati_screen.dart';
import '../../features/vicini/screens/affidabilita_screen.dart';
import '../../features/profilo/screens/zona_casa_screen.dart';
import '../../features/vicini/screens/scheda_papa_screen.dart';
import '../../features/profilo/screens/modifica_profilo_screen.dart';
import '../../features/profilo/screens/onboarding_screen.dart';
import '../../features/profilo/screens/profilo_screen.dart';
import '../../models/evento.dart' show prefissoChatEvento;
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
      // Le tre voci della barra di navigazione (M3): Papà vicini, Messaggi e
      // Profilo condividono il guscio con la barra in basso.
      ShellRoute(
        builder: (context, state, child) =>
            GuscioApp(percorso: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: Percorsi.home,
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: Percorsi.eventi,
            builder: (context, state) => const EventiScreen(),
          ),
          GoRoute(
            path: Percorsi.messaggi,
            builder: (context, state) => const MessaggiScreen(),
          ),
          GoRoute(
            path: Percorsi.profilo,
            builder: (context, state) => const ProfiloScreen(),
          ),
        ],
      ),
      GoRoute(
        path: Percorsi.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      // Modifica profilo: a tutto schermo, sopra il guscio. Il tasto
      // indietro torna a Il mio profilo.
      GoRoute(
        path: Percorsi.profiloModifica,
        builder: (context, state) => const ModificaProfiloScreen(),
      ),
      GoRoute(
        path: Percorsi.zonaCasa,
        builder: (context, state) => const ZonaCasaScreen(),
      ),
      GoRoute(
        path: Percorsi.contatti,
        builder: (context, state) => const ContattiScreen(),
      ),
      GoRoute(
        path: Percorsi.bloccati,
        builder: (context, state) => const BloccatiScreen(),
      ),
      // Creazione dell'evento (M5): a tutto schermo, sopra il guscio.
      GoRoute(
        path: Percorsi.eventoNuovo,
        builder: (context, state) => const ModuloEventoScreen(),
      ),
      GoRoute(
        path: Percorsi.evento,
        builder: (context, state) => DettaglioEventoScreen(
          id: state.pathParameters['id']!,
          messaggioIniziale: state.extra is String
              ? state.extra! as String
              : null,
        ),
      ),
      GoRoute(
        path: Percorsi.eventoModifica,
        builder: (context, state) =>
            ModuloEventoScreen(id: state.pathParameters['id']),
      ),
      GoRoute(
        path: Percorsi.chat,
        builder: (context, state) {
          final id = state.pathParameters['chatId']!;
          // La chat di un evento (`evento_{id}`) usa la stessa struttura di
          // quella 1:1, con i nomi degli autori sopra le bolle.
          return id.startsWith(prefissoChatEvento)
              ? ConversazioneEventoScreen(chatId: id)
              : ConversazioneScreen(chatId: id);
        },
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
