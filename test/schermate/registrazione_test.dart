// Widget test della schermata Registrati (CA3, CA4, CA6, CA27 per Registrati).

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_accesso.dart';
import 'package:popi/core/testi/testi_errori.dart';
import 'package:popi/features/auth/screens/registrati_screen.dart';

import 'aiuti_schermate.dart';

void main() {
  Future<ServizioAccessoFinto> apri(WidgetTester tester) async {
    final servizio = ServizioAccessoFinto();
    await avviaApp(tester, servizio, RepositoryUtentiFinto());
    await apriRegistrazione(tester);
    expect(find.byType(RegistratiScreen), findsOneWidget);
    return servizio;
  }

  group('CA3: validazione sul dispositivo, nessuna chiamata al servizio', () {
    final casi = <String, (Future<void> Function(WidgetTester), String)>{
      'email vuota': (
        (t) => compilaRegistrazione(t, email: ''),
        TestiErrori.emailVuota,
      ),
      'email non valida': (
        (t) => compilaRegistrazione(t, email: 'papa@'),
        TestiErrori.emailNonValida,
      ),
      'password vuota': (
        (t) => compilaRegistrazione(t, password: '', conferma: ''),
        TestiErrori.passwordVuota,
      ),
      'password troppo corta': (
        (t) => compilaRegistrazione(t, password: 'abc1'),
        TestiErrori.passwordNonConforme,
      ),
      'password senza numero': (
        (t) => compilaRegistrazione(t, password: 'soloLettere'),
        TestiErrori.passwordNonConforme,
      ),
      'password senza lettera': (
        (t) => compilaRegistrazione(t, password: '12345678'),
        TestiErrori.passwordNonConforme,
      ),
      'password oltre 128 caratteri': (
        (t) => compilaRegistrazione(t, password: 'a1${'x' * 130}'),
        TestiErrori.passwordTroppoLunga,
      ),
      'conferma diversa': (
        (t) => compilaRegistrazione(t, conferma: 'Password2'),
        TestiErrori.passwordDiverse,
      ),
      'casella 18+ non spuntata': (
        (t) => compilaRegistrazione(t, maggiorenne: false),
        TestiErrori.maggiorenneMancante,
      ),
      'casella consensi non spuntata': (
        (t) => compilaRegistrazione(t, consensi: false),
        TestiErrori.consensiMancanti,
      ),
    };
    casi.forEach((nome, caso) {
      testWidgets('$nome mostra il messaggio e non chiama il servizio', (
        tester,
      ) async {
        final servizio = await apri(tester);
        await caso.$1(tester);
        await tocca(tester, 'registrati_invia');
        await tester.pump();
        expect(find.text(caso.$2), findsWidgets);
        expect(servizio.chiamateRegistra, 0);
      });
    });
  });

  testWidgets('CA4: email già registrata mostra il messaggio dedicato', (
    tester,
  ) async {
    final servizio = await apri(tester);
    servizio.account['papa@esempio.it'] = 'Altra1234';
    await compilaRegistrazione(tester);
    await tocca(tester, 'registrati_invia');
    await tester.pumpAndSettle();
    expect(find.text(TestiErrori.emailGiaRegistrata), findsWidgets);
    expect(
      find.text('papa@esempio.it'),
      findsOneWidget,
      reason: 'campi restano compilati',
    );
  });

  testWidgets('CA6: doppio tocco rapido produce una sola registrazione', (
    tester,
  ) async {
    final servizio = await apri(tester);
    servizio.attesa = Completer<void>();
    await compilaRegistrazione(tester);
    await tester.ensureVisible(chiave('registrati_invia'));
    await tester.tap(chiave('registrati_invia'));
    await tester.pump();
    await tester.tap(chiave('registrati_invia'), warnIfMissed: false);
    await tester.pump();
    expect(servizio.chiamateRegistra, 1);
    servizio.attesa!.complete();
    await tester.pumpAndSettle();
    expect(servizio.chiamateRegistra, 1);
  });

  testWidgets('registrazione senza rete: errore chiaro e campi compilati', (
    tester,
  ) async {
    final servizio = await apri(tester);
    servizio.prossimoErrore = ErroreAccesso.nessunaRete;
    await compilaRegistrazione(tester);
    await tocca(tester, 'registrati_invia');
    await tester.pumpAndSettle();
    expect(find.text(TestiErrori.nessunaRete), findsWidgets);
    expect(find.text('papa@esempio.it'), findsOneWidget);
  });

  testWidgets(
    'registrazione riuscita: si arriva a Verifica email con l\'email pulita',
    (tester) async {
      final servizio = await apri(tester);
      await compilaRegistrazione(tester, email: '  Papa@Esempio.IT ');
      await tocca(tester, 'registrati_invia');
      await tester.pumpAndSettle();
      expect(servizio.account.keys, contains('papa@esempio.it'));
      expect(servizio.chiamateVerifica, 1);
      expect(find.textContaining('papa@esempio.it'), findsWidgets);
      expect(chiave('verifica_confermato'), findsOneWidget);
    },
  );
}
