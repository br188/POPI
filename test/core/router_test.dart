import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:popi/core/router/percorsi.dart';
import 'package:popi/core/router/reindirizzamento.dart';
import 'package:popi/core/router/router_app.dart';
import 'package:popi/features/auth/screens/avvio_screen.dart';
import 'package:popi/features/auth/screens/benvenuto_screen.dart';
import 'package:popi/features/auth/screens/consensi_screen.dart';
import 'package:popi/features/auth/screens/recupero_password_screen.dart';
import 'package:popi/features/auth/screens/testo_legale_screen.dart';
import 'package:popi/features/auth/screens/verifica_email_screen.dart';
import 'package:popi/features/home/screens/home_screen.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/models/tipo_testo_legale.dart';
import 'package:popi/providers/stato_accesso_provider.dart';

const _tuttiIPercorsi = [
  Percorsi.avvio,
  Percorsi.benvenuto,
  Percorsi.accedi,
  Percorsi.registrati,
  Percorsi.recuperoPassword,
  Percorsi.verificaEmail,
  Percorsi.consensi,
  Percorsi.home,
  Percorsi.informativa,
  Percorsi.termini,
  '/',
  '/inesistente',
];

StatoAccesso _stato(FaseAccesso fase) => StatoAccesso(fase: fase);

void main() {
  group('reindirizzamento (funzione pura)', () {
    test('da ospite ogni percorso interno porta a /benvenuto (CA15)', () {
      final ospite = _stato(FaseAccesso.ospite);
      for (final p in [
        Percorsi.home,
        Percorsi.consensi,
        Percorsi.verificaEmail,
        Percorsi.avvio,
        '/inesistente',
      ]) {
        expect(reindirizzamento(ospite, p), Percorsi.benvenuto, reason: p);
      }
      for (final p in [
        Percorsi.benvenuto,
        Percorsi.accedi,
        Percorsi.registrati,
        Percorsi.recuperoPassword,
        Percorsi.informativa,
        Percorsi.termini,
      ]) {
        expect(reindirizzamento(ospite, p), isNull, reason: p);
      }
    });

    test('ogni fase consente solo le sue schermate (tabella §2)', () {
      const attesi = {
        FaseAccesso.caricamento: Percorsi.avvio,
        FaseAccesso.daVerificare: Percorsi.verificaEmail,
        FaseAccesso.senzaConsensi: Percorsi.consensi,
        FaseAccesso.attivo: Percorsi.home,
      };
      attesi.forEach((fase, casa) {
        for (final p in _tuttiIPercorsi) {
          final esito = reindirizzamento(_stato(fase), p);
          final consentito =
              p == casa ||
              (fase != FaseAccesso.caricamento &&
                  (p == Percorsi.informativa || p == Percorsi.termini));
          expect(esito, consentito ? isNull : casa, reason: '${fase.name} $p');
        }
      });
    });
  });

  group('router con lo stato sostituito (widget test)', () {
    Future<(GoRouter, ProviderContainer)> avvia(
      WidgetTester tester,
      StatoAccesso stato,
    ) async {
      final container = ProviderContainer.test(
        overrides: [statoAccessoProvider.overrideWithValue(stato)],
      );
      // In Riverpod 3 un provider solo "letto" viene messo in pausa:
      // lo ascoltiamo, come fa PopiApp con ref.watch.
      container.listen(routerProvider, (_, _) {});
      final router = container.read(routerProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return (router, container);
    }

    testWidgets('S0 mostra Avvio', (tester) async {
      await avvia(tester, const StatoAccesso.caricamento());
      expect(find.byType(AvvioScreen), findsOneWidget);
    });

    testWidgets('da ospite /home porta a Benvenuto', (tester) async {
      final (router, _) = await avvia(tester, const StatoAccesso.ospite());
      expect(find.byType(BenvenutoScreen), findsOneWidget);
      router.go(Percorsi.home);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsNothing);
      expect(find.byType(BenvenutoScreen), findsOneWidget);
    });

    testWidgets('S2 mostra Verifica email anche chiedendo /home', (
      tester,
    ) async {
      final (router, _) = await avvia(tester, _stato(FaseAccesso.daVerificare));
      router.go(Percorsi.home);
      await tester.pumpAndSettle();
      expect(find.byType(VerificaEmailScreen), findsOneWidget);
    });

    testWidgets('S3 mostra Consensi e consente l\'informativa', (tester) async {
      final (router, _) = await avvia(
        tester,
        _stato(FaseAccesso.senzaConsensi),
      );
      expect(find.byType(ConsensiScreen), findsOneWidget);
      router.push(Percorsi.informativa);
      await tester.pumpAndSettle();
      final schermata = tester.widget<TestoLegaleScreen>(
        find.byType(TestoLegaleScreen),
      );
      expect(schermata.tipo, TipoTestoLegale.informativa);
    });

    testWidgets('S4 mostra Home', (tester) async {
      await avvia(tester, _stato(FaseAccesso.attivo));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('recupero password riceve l\'email come extra', (tester) async {
      final (router, _) = await avvia(tester, const StatoAccesso.ospite());
      router.push(Percorsi.recuperoPassword, extra: 'papa@esempio.it');
      await tester.pumpAndSettle();
      final schermata = tester.widget<RecuperoPasswordScreen>(
        find.byType(RecuperoPasswordScreen),
      );
      expect(schermata.emailIniziale, 'papa@esempio.it');
    });
  });

  testWidgets('cambio di stato: da S4 a S1 porta a Benvenuto (uscita)', (
    tester,
  ) async {
    // Il flusso degli stati è sostituito da uno StreamController controllato dal test.
    final flusso = StreamController<StatoAccesso>();
    addTearDown(flusso.close);
    final container = ProviderContainer.test(
      overrides: [
        flussoStatoAccessoProvider.overrideWith((ref) => flusso.stream),
      ],
    );
    container.listen(routerProvider, (_, _) {});
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: container.read(routerProvider)),
      ),
    );
    flusso.add(_stato(FaseAccesso.attivo));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    flusso.add(const StatoAccesso.ospite());
    await tester.pumpAndSettle();
    expect(find.byType(BenvenutoScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });
}
