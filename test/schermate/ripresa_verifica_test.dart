// P0.15-O3: ricontrollo automatico di emailVerified alla ripresa dell'app in S2.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/features/auth/screens/verifica_email_screen.dart';
import 'package:popi/features/home/screens/home_screen.dart';
import 'package:popi/models/errore_accesso.dart';

import 'aiuti_schermate.dart';

Future<void> _inBackgroundEOra(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
}

void main() {
  testWidgets(
    'Ripresa dell\'app in Verifica email con email confermata: si avanza alla Home',
    (tester) async {
      final servizio = ServizioAccessoFinto(
        utenteIniziale: utenteNonVerificato,
      );
      final repo = RepositoryUtentiFinto()
        ..imposta('uid-a@b.it', documentoCorrente());
      await avviaApp(tester, servizio, repo);
      expect(find.byType(VerificaEmailScreen), findsOneWidget);

      servizio.emailVerificataSulServer = true;
      await _inBackgroundEOra(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(servizio.chiamateRicarica, 1);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(VerificaEmailScreen), findsNothing);
    },
  );

  testWidgets(
    'Ripresa dell\'app senza rete: resta in Verifica email senza errori visibili',
    (tester) async {
      final servizio = ServizioAccessoFinto(
        utenteIniziale: utenteNonVerificato,
      );
      await avviaApp(tester, servizio, RepositoryUtentiFinto());

      servizio.prossimoErrore = ErroreAccesso.nessunaRete;
      await _inBackgroundEOra(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(servizio.chiamateRicarica, 1);
      expect(find.byType(VerificaEmailScreen), findsOneWidget);
      expect(chiave('verifica_errore'), findsNothing);
      expect(chiave('verifica_non_confermata'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Due riprese ravvicinate in Verifica email: una sola chiamata di ricarica',
    (tester) async {
      final servizio = ServizioAccessoFinto(
        utenteIniziale: utenteNonVerificato,
      );
      await avviaApp(tester, servizio, RepositoryUtentiFinto());

      servizio.attesa = Completer<void>();
      await _inBackgroundEOra(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(servizio.chiamateRicarica, 1);

      servizio.attesa!.complete();
      await tester.pumpAndSettle();
      expect(servizio.chiamateRicarica, 1);
      expect(find.byType(VerificaEmailScreen), findsOneWidget);
    },
  );

  testWidgets('Ripresa dell\'app da utente già attivo: nessuna ricarica', (
    tester,
  ) async {
    final servizio = ServizioAccessoFinto(utenteIniziale: utenteVerificato);
    final repo = RepositoryUtentiFinto()
      ..imposta('uid-a@b.it', documentoCorrente());
    await avviaApp(tester, servizio, repo);

    await _inBackgroundEOra(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(servizio.chiamateRicarica, 0);
  });
}
