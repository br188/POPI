// CA27: nessun overflow a 360x640 dp, tema chiaro e scuro, testo al 130%
// (e, come prova da beta tester, anche al 200%).

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/app/popi_app.dart';
import 'package:popi/core/router/router_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'aiuti_schermate.dart';

void main() {
  // (nome, percorso, utente iniziale, documento presente?)
  final schermate = <(String, String, UtenteAuthOpt)>[
    ('Benvenuto', '/benvenuto', UtenteAuthOpt.ospite),
    ('Accedi', '/accedi', UtenteAuthOpt.ospite),
    ('Registrati', '/registrati', UtenteAuthOpt.ospite),
    ('Recupero password', '/recupero-password', UtenteAuthOpt.ospite),
    ('Informativa', '/informativa', UtenteAuthOpt.ospite),
    ('Termini', '/termini', UtenteAuthOpt.ospite),
    ('Verifica email', '/verifica-email', UtenteAuthOpt.nonVerificato),
    ('Consensi', '/consensi', UtenteAuthOpt.senzaConsensi),
    ('Home', '/home', UtenteAuthOpt.attivo),
  ];

  for (final scala in [1.3, 2.0]) {
    for (final scuro in [false, true]) {
      for (final s in schermate) {
        testWidgets(
          'CA27: ${s.$1} senza overflow a 360x640, testo ${(scala * 100).round()}%, tema ${scuro ? 'scuro' : 'chiaro'}',
          (tester) async {
            final servizio = switch (s.$3) {
              UtenteAuthOpt.ospite => ServizioAccessoFinto(),
              UtenteAuthOpt.nonVerificato => ServizioAccessoFinto(
                utenteIniziale: utenteNonVerificato,
              ),
              _ => ServizioAccessoFinto(utenteIniziale: utenteVerificato),
            };
            final repo = RepositoryUtentiFinto();
            if (s.$3 == UtenteAuthOpt.attivo) {
              repo.imposta('uid-a@b.it', documentoCorrente());
            }
            await avviaApp(
              tester,
              servizio,
              repo,
              vista: Vista(testo: scala, scuro: scuro),
            );
            final c = ProviderScope.containerOf(
              tester.element(find.byType(PopiApp)),
            );
            c.read(routerProvider).go(s.$2);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}

enum UtenteAuthOpt { ospite, nonVerificato, senzaConsensi, attivo }
