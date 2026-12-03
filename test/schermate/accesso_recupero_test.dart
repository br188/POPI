// Widget test di Accedi e Recupero password (CA12, CA13, CA17 W, CA18 W).

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/testi/testi_auth.dart';
import 'package:popi/core/testi/testi_errori.dart';
import 'package:popi/features/home/screens/home_screen.dart';
import 'package:popi/models/errore_accesso.dart';

import 'aiuti_schermate.dart';

String? testoCampo(WidgetTester t, String k) =>
    t.widget<TextField>(chiave(k)).controller?.text;

void main() {
  Future<(ServizioAccessoFinto, RepositoryUtentiFinto)> apriAccedi(
    WidgetTester tester,
  ) async {
    final servizio = ServizioAccessoFinto()..account['a@b.it'] = 'Password1';
    final repo = RepositoryUtentiFinto();
    await avviaApp(tester, servizio, repo);
    await apriAccesso(tester);
    return (servizio, repo);
  }

  testWidgets(
    'CA12: password sbagliata -> messaggio unico e password svuotata',
    (tester) async {
      final (servizio, _) = await apriAccedi(tester);
      await scrivi(tester, 'accedi_email', 'a@b.it');
      await scrivi(tester, 'accedi_password', 'Sbagliata1');
      await tocca(tester, 'accedi_invia');
      await tester.pumpAndSettle();
      expect(find.text(TestiErrori.credenzialiErrate), findsOneWidget);
      expect(testoCampo(tester, 'accedi_password'), isEmpty);
      expect(testoCampo(tester, 'accedi_email'), 'a@b.it');
      expect(servizio.chiamateAccedi, 1);
    },
  );

  testWidgets('CA12: email inesistente produce lo stesso identico messaggio', (
    tester,
  ) async {
    await apriAccedi(tester);
    await scrivi(tester, 'accedi_email', 'nessuno@b.it');
    await scrivi(tester, 'accedi_password', 'Password1');
    await tocca(tester, 'accedi_invia');
    await tester.pumpAndSettle();
    expect(find.text(TestiErrori.credenzialiErrate), findsOneWidget);
    expect(testoCampo(tester, 'accedi_password'), isEmpty);
  });

  testWidgets('CA13: senza rete messaggio di connessione e campi compilati', (
    tester,
  ) async {
    final (servizio, _) = await apriAccedi(tester);
    servizio.prossimoErrore = ErroreAccesso.nessunaRete;
    await scrivi(tester, 'accedi_email', 'a@b.it');
    await scrivi(tester, 'accedi_password', 'Password1');
    await tocca(tester, 'accedi_invia');
    await tester.pumpAndSettle();
    expect(find.text(TestiErrori.nessunaRete), findsOneWidget);
    expect(testoCampo(tester, 'accedi_email'), 'a@b.it');
    expect(testoCampo(tester, 'accedi_password'), 'Password1');
  });

  testWidgets(
    'Accedi: email vuota e password vuota senza chiamare il servizio',
    (tester) async {
      final (servizio, _) = await apriAccedi(tester);
      await tocca(tester, 'accedi_invia');
      await tester.pump();
      expect(find.text(TestiErrori.emailVuota), findsOneWidget);
      expect(find.text(TestiErrori.passwordVuota), findsOneWidget);
      expect(servizio.chiamateAccedi, 0);
    },
  );

  testWidgets(
    'Accedi: account disattivato e troppi tentativi hanno il loro testo',
    (tester) async {
      final (servizio, _) = await apriAccedi(tester);
      await scrivi(tester, 'accedi_email', 'a@b.it');
      await scrivi(tester, 'accedi_password', 'Password1');
      servizio.prossimoErrore = ErroreAccesso.accountDisattivato;
      await tocca(tester, 'accedi_invia');
      await tester.pumpAndSettle();
      expect(find.text(TestiErrori.accountDisattivato), findsOneWidget);
      servizio.prossimoErrore = ErroreAccesso.troppiTentativi;
      await tocca(tester, 'accedi_invia');
      await tester.pumpAndSettle();
      expect(find.text(TestiErrori.troppiTentativi), findsOneWidget);
    },
  );

  testWidgets('Accedi: doppio tocco produce una sola chiamata', (tester) async {
    final (servizio, _) = await apriAccedi(tester);
    servizio.attesa = Completer<void>();
    await scrivi(tester, 'accedi_email', 'a@b.it');
    await scrivi(tester, 'accedi_password', 'Password1');
    await tocca(tester, 'accedi_invia');
    await tester.tap(chiave('accedi_invia'), warnIfMissed: false);
    await tester.pump();
    expect(servizio.chiamateAccedi, 1);
    servizio.attesa!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('CA11 (W): credenziali corrette di utente verificato -> Home', (
    tester,
  ) async {
    final (servizio, repo) = await apriAccedi(tester);
    servizio.emailVerificataSulServer = true;
    repo.imposta('uid-a@b.it', documentoCorrente());
    await scrivi(tester, 'accedi_email', 'a@b.it');
    await scrivi(tester, 'accedi_password', 'Password1');
    await tocca(tester, 'accedi_invia');
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Accedi: email con spazi e maiuscole è accettata', (
    tester,
  ) async {
    final (servizio, repo) = await apriAccedi(tester);
    servizio.emailVerificataSulServer = true;
    repo.imposta('uid-a@b.it', documentoCorrente());
    await scrivi(tester, 'accedi_email', '  A@B.it ');
    await scrivi(tester, 'accedi_password', 'Password1');
    await tocca(tester, 'accedi_invia');
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets(
    '"Password dimenticata?" porta a Recupero con l\'email già scritta',
    (tester) async {
      await apriAccedi(tester);
      await scrivi(tester, 'accedi_email', 'a@b.it');
      await tocca(tester, 'accedi_password_dimenticata');
      await tester.pumpAndSettle();
      expect(chiave('recupero_email'), findsOneWidget);
      expect(testoCampo(tester, 'recupero_email'), 'a@b.it');
    },
  );

  group('Recupero password', () {
    Future<ServizioAccessoFinto> apriRecupero(WidgetTester tester) async {
      final (servizio, _) = await apriAccedi(tester);
      await tocca(tester, 'accedi_password_dimenticata');
      await tester.pumpAndSettle();
      return servizio;
    }

    testWidgets(
      'CA17/CA18 (W): stesso messaggio per email nota e sconosciuta',
      (tester) async {
        final servizio = await apriRecupero(tester);
        await scrivi(tester, 'recupero_email', 'a@b.it');
        await tocca(tester, 'recupero_invia');
        await tester.pumpAndSettle();
        final primo = tester
            .widget<Text>(
              find.descendant(
                of: chiave('recupero_esito'),
                matching: find.byType(Text),
              ),
            )
            .data;
        expect(primo, TestiAuth.recuperoEsito);

        await scrivi(tester, 'recupero_email', 'sconosciuta@b.it');
        await tocca(tester, 'recupero_invia');
        await tester.pumpAndSettle();
        expect(find.text(TestiAuth.recuperoEsito), findsOneWidget);
        expect(find.byKey(const Key('recupero_errore')), findsNothing);
        expect(servizio.emailRecupero, ['a@b.it', 'sconosciuta@b.it']);
      },
    );

    testWidgets('Recupero: email vuota o non valida non chiama il servizio', (
      tester,
    ) async {
      final servizio = await apriRecupero(tester);
      await scrivi(tester, 'recupero_email', '');
      await tocca(tester, 'recupero_invia');
      expect(find.text(TestiErrori.emailVuota), findsOneWidget);
      await scrivi(tester, 'recupero_email', 'xx');
      await tocca(tester, 'recupero_invia');
      expect(find.text(TestiErrori.emailNonValida), findsOneWidget);
      expect(servizio.chiamateRecupero, 0);
    });

    testWidgets('Recupero senza rete mostra l\'errore di connessione', (
      tester,
    ) async {
      final servizio = await apriRecupero(tester);
      await scrivi(tester, 'recupero_email', 'a@b.it');
      servizio.prossimoErrore = ErroreAccesso.nessunaRete;
      await tocca(tester, 'recupero_invia');
      await tester.pumpAndSettle();
      expect(find.text(TestiErrori.nessunaRete), findsOneWidget);
    });
  });
}
