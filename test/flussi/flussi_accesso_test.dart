// Flussi di accesso con servizi finti (CA7-CA10, CA14-CA16, CA20, CA21) e
// sessione "beta tester" (doppio tocco, uscita a metà, rete assente, ecc.).

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:popi/core/app/popi_app.dart';
import 'package:popi/core/router/router_app.dart';
import 'package:popi/core/testi/testi_auth.dart';
import 'package:popi/core/testi/testi_errori.dart';
import 'package:popi/features/auth/screens/accedi_screen.dart';
import 'package:popi/features/auth/screens/avvio_screen.dart';
import 'package:popi/features/auth/screens/benvenuto_screen.dart';
import 'package:popi/features/auth/screens/consensi_screen.dart';
import 'package:popi/features/auth/screens/verifica_email_screen.dart';
import 'package:popi/features/home/screens/home_screen.dart';
import 'package:popi/features/profilo/screens/profilo_screen.dart';
import 'package:popi/models/errore_accesso.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/models/versioni_consensi.dart';

import '../schermate/aiuti_schermate.dart';

void main() {
  const percorsiInterni = ['/home', '/consensi', '/verifica-email', '/avvio'];

  /// Naviga al percorso come farebbe un link diretto.
  void vai(WidgetTester tester, String percorso) {
    final contenitore = ProviderScope.containerOf(
      tester.element(find.byType(PopiApp)),
    );
    contenitore.read(routerProvider).go(percorso);
  }

  testWidgets('CA15: da ospite ogni percorso interno porta a Benvenuto', (
    tester,
  ) async {
    await avviaApp(tester, ServizioAccessoFinto(), RepositoryUtentiFinto());
    for (final p in percorsiInterni) {
      vai(tester, p);
      await tester.pumpAndSettle();
      expect(find.byType(BenvenutoScreen), findsOneWidget, reason: p);
    }
  });

  testWidgets(
    'CA7: utente non verificato vede solo Verifica email, comunque navighi',
    (tester) async {
      final servizio = ServizioAccessoFinto(
        utenteIniziale: utenteNonVerificato,
      );
      await avviaApp(tester, servizio, RepositoryUtentiFinto());
      expect(find.byType(VerificaEmailScreen), findsOneWidget);
      for (final p in [
        '/home',
        '/consensi',
        '/accedi',
        '/registrati',
        '/benvenuto',
        '/avvio',
      ]) {
        vai(tester, p);
        await tester.pumpAndSettle();
        expect(find.byType(VerificaEmailScreen), findsOneWidget, reason: p);
      }
    },
  );

  testWidgets('CA9: "Ho confermato" senza verifica mostra il messaggio', (
    tester,
  ) async {
    final servizio = ServizioAccessoFinto(utenteIniziale: utenteNonVerificato);
    await avviaApp(tester, servizio, RepositoryUtentiFinto());
    await tocca(tester, 'verifica_confermato');
    await tester.pumpAndSettle();
    expect(find.text(TestiAuth.emailNonConfermata), findsOneWidget);
    expect(find.byType(VerificaEmailScreen), findsOneWidget);
  });

  testWidgets(
    'CA8: dopo la verifica "Ho confermato" porta a Home (consensi presenti)',
    (tester) async {
      final servizio = ServizioAccessoFinto(
        utenteIniziale: utenteNonVerificato,
      );
      final repo = RepositoryUtentiFinto()
        ..imposta('uid-a@b.it', documentoCorrente());
      await avviaApp(tester, servizio, repo);
      servizio.emailVerificataSulServer = true;
      await tocca(tester, 'verifica_confermato');
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'CA8: dopo la verifica "Ho confermato" porta a Consensi (consensi assenti)',
    (tester) async {
      final servizio = ServizioAccessoFinto(
        utenteIniziale: utenteNonVerificato,
      );
      await avviaApp(tester, servizio, RepositoryUtentiFinto());
      servizio.emailVerificataSulServer = true;
      await tocca(tester, 'verifica_confermato');
      await tester.pumpAndSettle();
      expect(find.byType(ConsensiScreen), findsOneWidget);
    },
  );

  testWidgets(
    'CA10: il conto alla rovescia di 60 s parte all\'arrivo e "Invia di nuovo" resta disattivato',
    (tester) async {
      final servizio = ServizioAccessoFinto(
        utenteIniziale: utenteNonVerificato,
      );
      await avviaApp(tester, servizio, RepositoryUtentiFinto());
      expect(find.textContaining('60'), findsWidgets);
      // tocco durante l'attesa: ignorato
      await tester.tap(chiave('verifica_reinvia'), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));
      expect(servizio.chiamateVerifica, 0);
      expect(find.textContaining('59'), findsWidgets);
      await tester.pump(const Duration(seconds: 59));
      await tester.pump();
      expect(find.text(TestiAuth.inviaDiNuovo), findsOneWidget);
      await tocca(tester, 'verifica_reinvia');
      await tester.pump();
      expect(servizio.chiamateVerifica, 1);
      // dopo il reinvio l'attesa riparte
      expect(find.textContaining('60'), findsWidgets);
      await tester.pump(const Duration(seconds: 61));
    },
  );

  testWidgets(
    'CA14: "Esci" con conferma porta a Benvenuto e indietro/home restano fuori',
    (tester) async {
      final servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato);
      final repo = RepositoryUtentiFinto()
        ..imposta('uid-a@b.it', documentoCorrente());
      await avviaApp(tester, servizio, repo);
      expect(find.byType(HomeScreen), findsOneWidget);
      await tocca(tester, 'home_profilo');
      await tester.pumpAndSettle();
      await tocca(tester, 'home_esci');
      await tester.pumpAndSettle();
      expect(find.text(TestiAuth.esciTitolo), findsOneWidget);
      await tocca(tester, 'home_esci_conferma');
      await tester.pumpAndSettle();
      expect(find.byType(BenvenutoScreen), findsOneWidget);
      expect(servizio.chiamateEsci, 1);
      // tasto indietro
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsNothing);
      vai(tester, '/home');
      await tester.pumpAndSettle();
      expect(find.byType(BenvenutoScreen), findsOneWidget);
    },
  );

  testWidgets('CA14: "Annulla" nel dialogo non esce', (tester) async {
    final servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato);
    final repo = RepositoryUtentiFinto()
      ..imposta('uid-a@b.it', documentoCorrente());
    await avviaApp(tester, servizio, repo);
    await tocca(tester, 'home_profilo');
    await tester.pumpAndSettle();
    await tocca(tester, 'home_esci');
    await tester.pumpAndSettle();
    await tocca(tester, 'home_esci_annulla');
    await tester.pumpAndSettle();
    expect(
      find.byType(ProfiloScreen),
      findsOneWidget,
    ); // resta nel profilo, non esce
    expect(servizio.chiamateEsci, 0);
  });

  testWidgets(
    'CA16: utente già dentro con consensi correnti: da Avvio a Home senza Accedi',
    (tester) async {
      final servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato);
      final repo = RepositoryUtentiFinto()
        ..imposta('uid-a@b.it', documentoCorrente());
      await avviaApp(tester, servizio, repo, attendi: false);
      expect(find.byType(AvvioScreen), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(AccediScreen), findsNothing);
    },
  );

  testWidgets(
    'Avvio: senza risposta per 10 s compare l\'errore di rete con "Riprova"',
    (tester) async {
      final servizio = _ServizioMuto();
      await avviaApp(tester, servizio, RepositoryUtentiFinto(), attendi: false);
      await tester.pump(const Duration(seconds: 11));
      expect(find.text(TestiAuth.avvioNonConnesso), findsOneWidget);
      expect(chiave('avvio_riprova'), findsOneWidget);
    },
  );

  group('Consensi', () {
    testWidgets(
      'CA20: verificato senza documento -> Consensi; Home solo con entrambe le caselle',
      (tester) async {
        final servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato);
        final repo = RepositoryUtentiFinto();
        await avviaApp(tester, servizio, repo);
        expect(find.byType(ConsensiScreen), findsOneWidget);
        vai(tester, '/home');
        await tester.pumpAndSettle();
        expect(find.byType(ConsensiScreen), findsOneWidget);

        await tocca(tester, 'consensi_continua');
        expect(find.text(TestiErrori.maggiorenneMancante), findsOneWidget);
        expect(find.text(TestiErrori.consensiMancanti), findsOneWidget);
        expect(repo.chiamateSalva, 0);

        await tocca(tester, 'consensi_maggiorenne');
        await tocca(tester, 'consensi_continua');
        expect(repo.chiamateSalva, 0);
        await tocca(tester, 'consensi_accetto');
        await tocca(tester, 'consensi_continua');
        await tester.pumpAndSettle();
        expect(repo.chiamateSalva, 1);
        expect(repo.documenti['uid-a@b.it']!.consensiCorrenti, isTrue);
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'CA21: versione informativa vecchia -> Consensi, poi versione aggiornata',
      (tester) async {
        final servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato);
        final repo = RepositoryUtentiFinto()
          ..imposta('uid-a@b.it', documentoCorrente(informativa: 'vecchia'));
        await avviaApp(tester, servizio, repo);
        expect(find.byType(ConsensiScreen), findsOneWidget);
        await tocca(tester, 'consensi_maggiorenne');
        await tocca(tester, 'consensi_accetto');
        await tocca(tester, 'consensi_continua');
        await tester.pumpAndSettle();
        expect(
          repo.documenti['uid-a@b.it']!.informativaVersione,
          VersioniConsensi.informativa,
        );
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Consensi: errore di rete nel salvataggio mostra il messaggio e non entra',
      (tester) async {
        final servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato);
        final repo = RepositoryUtentiFinto();
        await avviaApp(tester, servizio, repo);
        repo.prossimoErrore = ErroreAccesso.nessunaRete;
        await tocca(tester, 'consensi_maggiorenne');
        await tocca(tester, 'consensi_accetto');
        await tocca(tester, 'consensi_continua');
        await tester.pumpAndSettle();
        expect(find.text(TestiErrori.nessunaRete), findsOneWidget);
        expect(find.byType(ConsensiScreen), findsOneWidget);
      },
    );

    testWidgets('Consensi: "Esci" riporta a Benvenuto', (tester) async {
      final servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato);
      await avviaApp(tester, servizio, RepositoryUtentiFinto());
      await tocca(tester, 'consensi_esci');
      await tester.pumpAndSettle();
      expect(find.byType(BenvenutoScreen), findsOneWidget);
    });
  });

  group('Sessione beta tester', () {
    testWidgets(
      'registrazione completa: Registrati -> Verifica -> Consensi -> Home',
      (tester) async {
        final servizio = ServizioAccessoFinto();
        final repo = RepositoryUtentiFinto();
        await avviaApp(tester, servizio, repo);
        await apriRegistrazione(tester);
        await compilaRegistrazione(tester);
        await tocca(tester, 'registrati_invia');
        await tester.pumpAndSettle();
        // registrazione salva già i consensi (spec §3.3): dopo la verifica -> Home
        expect(find.byType(VerificaEmailScreen), findsOneWidget);
        servizio.emailVerificataSulServer = true;
        await tocca(tester, 'verifica_confermato');
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(repo.documenti['uid-papa@esempio.it']?.consensiCorrenti, isTrue);
      },
    );

    testWidgets(
      'uscita a metà registrazione: indietro torna a Benvenuto senza chiamate',
      (tester) async {
        final servizio = ServizioAccessoFinto();
        await avviaApp(tester, servizio, RepositoryUtentiFinto());
        await apriRegistrazione(tester);
        await scrivi(tester, 'registrati_email', 'papa@esempio.it');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(BenvenutoScreen), findsOneWidget);
        expect(servizio.chiamateRegistra, 0);
      },
    );

    testWidgets(
      'errore di battitura nell\'email poi correzione: registra con quella corretta',
      (tester) async {
        final servizio = ServizioAccessoFinto();
        await avviaApp(tester, servizio, RepositoryUtentiFinto());
        await apriRegistrazione(tester);
        await compilaRegistrazione(tester, email: 'papa@esempio');
        await tocca(tester, 'registrati_invia');
        expect(find.text(TestiErrori.emailNonValida), findsWidgets);
        await scrivi(tester, 'registrati_email', 'papa@esempio.it');
        await tocca(tester, 'registrati_invia');
        await tester.pumpAndSettle();
        expect(servizio.chiamateRegistra, 1);
        expect(find.byType(VerificaEmailScreen), findsOneWidget);
      },
    );

    testWidgets(
      'reinvio verifica senza rete: errore visibile e nessun nuovo conto alla rovescia',
      (tester) async {
        final servizio = ServizioAccessoFinto(
          utenteIniziale: utenteNonVerificato,
        );
        await avviaApp(tester, servizio, RepositoryUtentiFinto());
        await tester.pump(const Duration(seconds: 61));
        servizio.prossimoErrore = ErroreAccesso.nessunaRete;
        await tocca(tester, 'verifica_reinvia');
        await tester.pumpAndSettle();
        expect(find.text(TestiErrori.nessunaRete), findsOneWidget);
        expect(find.text(TestiAuth.inviaDiNuovo), findsOneWidget);
      },
    );

    testWidgets(
      '"Esci per usare un\'altra email": Conferma riporta a Benvenuto',
      (tester) async {
        final servizio = ServizioAccessoFinto(
          utenteIniziale: utenteNonVerificato,
        );
        await avviaApp(tester, servizio, RepositoryUtentiFinto());
        await tocca(tester, 'verifica_esci');
        await tester.pumpAndSettle();
        expect(find.text(TestiAuth.esciVerificaTitolo), findsOneWidget);
        await tocca(tester, 'verifica_esci_conferma');
        await tester.pumpAndSettle();
        expect(find.byType(BenvenutoScreen), findsOneWidget);
      },
    );

    testWidgets('"Esci per usare un\'altra email": Annulla resta in Verifica', (
      tester,
    ) async {
      final servizio = ServizioAccessoFinto(
        utenteIniziale: utenteNonVerificato,
      );
      await avviaApp(tester, servizio, RepositoryUtentiFinto());
      await tocca(tester, 'verifica_esci');
      await tester.pumpAndSettle();
      await tocca(tester, 'verifica_esci_annulla');
      await tester.pumpAndSettle();
      expect(find.text(TestiAuth.esciVerificaTitolo), findsNothing);
      expect(find.byType(VerificaEmailScreen), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
    });

    testWidgets(
      'account eliminato mentre l\'utente è in Verifica: lo stato torna a Benvenuto',
      (tester) async {
        final servizio = ServizioAccessoFinto(
          utenteIniziale: utenteNonVerificato,
        );
        await avviaApp(tester, servizio, RepositoryUtentiFinto());
        // Il servizio reale (FirebaseServizioAccesso.ricaricaUtente) esce da solo
        // se l'account non esiste più; qui si simula l'effetto: utente = null.
        await servizio.esci();
        await tester.pumpAndSettle();
        // spec §4: utente eliminato/disattivato -> torna a Benvenuto
        expect(find.byType(BenvenutoScreen), findsOneWidget);
      },
    );
  });
}

/// Servizio che non emette mai lo stato iniziale (simula rete assente all'avvio).
class _ServizioMuto extends ServizioAccessoFinto {
  @override
  Stream<UtenteAuth?> cambiamentiUtente() => const Stream.empty();
}
