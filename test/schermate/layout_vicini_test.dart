// Layout delle schermate di "Papà vicini" (CV28): nessun overflow a 360x640 dp,
// tema chiaro e scuro, testo al 100%, 130% e 200%.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:popi/core/router/percorsi.dart';
import 'package:popi/core/testi/testi_profilo.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';

import '../providers/finti_vicini.dart';
import 'aiuti_profilo.dart';

typedef _Prep = Future<AmbienteProfilo> Function(WidgetTester t, Vista v);

Profilo _papaLungo(String nome) => profiloVicino(
  nome: nome,
  geohash: 'u0ndd',
  interessi: ['calcio', 'cucina', 'parchi', 'lettura', 'musica'],
  figliFasce: ['0-2', '3-5', '6-10'],
  presentazione:
      'Papà di tre bambini, appassionato di calcio, bici e '
      'cucina. Cerco altri papà per uscire il sabato mattina al parco.',
  creatoIl: DateTime.now().subtract(const Duration(days: 60)),
  fotoAggiornataIl: DateTime.now().subtract(const Duration(days: 30)),
);

Future<AmbienteProfilo> _avvia(
  WidgetTester t,
  Vista v, {
  RepositoryViciniFinto? vicini,
  bool nascosto = false,
  bool lunghi = true,
  bool attendi = true,
}) async {
  final repo = vicini ?? (RepositoryViciniFinto()..aggiungiDatiDiProva());
  if (lunghi && vicini == null) {
    repo.profili['P0'] = _papaLungo('Gian Luca Maria Esposito Bianchi');
    repo.profili['P3'] = _papaLungo('Alessandro Maria Rossi De Luca');
  }
  final a = AmbienteProfilo(vicini: repo);
  a.profili.imposta(
    a.uid,
    profiloVicino(
      nome: 'Io',
      interessi: ['calcio', 'cucina'],
      visibile: !nascosto,
    ),
  );
  await avviaProfilo(t, a, vista: v, attendi: attendi);
  return a;
}

void main() {
  final schermate = <(String, _Prep)>[
    ('Elenco con schede lunghe', (t, v) => _avvia(t, v)),
    (
      'Elenco a 25 km',
      (t, v) async {
        final a = await _avvia(t, v);
        await t.tap(
          find.descendant(
            of: find.byKey(const Key('vicini_raggio')),
            matching: find.text('25 km'),
          ),
        );
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Elenco con filtri attivi',
      (t, v) async {
        final a = await _avvia(t, v);
        await tocca(t, 'vicini_filtri');
        await t.pumpAndSettle();
        await t.tap(
          find.widgetWithText(FilterChip, TestiProfilo.fascia('0-2')),
        );
        await t.tap(
          find.widgetWithText(FilterChip, TestiProfilo.interesse('calcio')),
        );
        await t.pump();
        await tocca(t, 'filtri_applica');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Foglio filtri',
      (t, v) async {
        final a = await _avvia(t, v);
        await tocca(t, 'vicini_filtri');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Foglio "Come calcoliamo le distanze"',
      (t, v) async {
        final a = await _avvia(t, v);
        await tocca(t, 'vicini_come_calcoliamo');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Scheletri',
      (t, v) async {
        final repo = RepositoryViciniFinto()..aggiungiDatiDiProva();
        repo.attesa = Completer<void>();
        final a = await _avvia(t, v, vicini: repo, attendi: false);
        await t.pump(const Duration(milliseconds: 500));
        return a;
      },
    ),
    (
      'Vuoto senza filtri (10 km)',
      (t, v) => _avvia(t, v, vicini: RepositoryViciniFinto()),
    ),
    (
      'Vuoto con filtri',
      (t, v) async {
        final a = await _avvia(t, v);
        await tocca(t, 'vicini_filtri');
        await t.pumpAndSettle();
        await t.tap(
          find.widgetWithText(FilterChip, TestiProfilo.fascia('15-17')),
        );
        await t.pump();
        await tocca(t, 'filtri_applica');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Vuoto a 25 km',
      (t, v) async {
        final a = await _avvia(t, v, vicini: RepositoryViciniFinto());
        await t.scrollUntilVisible(
          find.byKey(const Key('vicini_cerca_25')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tocca(t, 'vicini_cerca_25');
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Nessuna rete',
      (t, v) => _avvia(
        t,
        v,
        vicini: RepositoryViciniFinto()
          ..prossimoErrore = ErroreProfilo.nessunaRete,
      ),
    ),
    (
      'Errore generico',
      (t, v) => _avvia(
        t,
        v,
        vicini: RepositoryViciniFinto()
          ..prossimoErrore = ErroreProfilo.sconosciuto,
      ),
    ),
    (
      'Offline con cache',
      (t, v) => _avvia(
        t,
        v,
        vicini: RepositoryViciniFinto()
          ..aggiungiDatiDiProva()
          ..daCache = true,
      ),
    ),
    ('Profilo proprio nascosto', (t, v) => _avvia(t, v, nascosto: true)),
    (
      'Nascosto e offline insieme',
      (t, v) => _avvia(
        t,
        v,
        nascosto: true,
        vicini: RepositoryViciniFinto()
          ..aggiungiDatiDiProva()
          ..daCache = true,
      ),
    ),
    (
      'Scheda del papà (Attivo)',
      (t, v) async {
        final a = await _avvia(t, v);
        vaiA(t, Percorsi.papaDi('P0'));
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Scheda del papà non disponibile',
      (t, v) async {
        final a = await _avvia(t, v);
        vaiA(t, Percorsi.papaDi('inesistente'));
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Scheda del papà in errore',
      (t, v) async {
        final a = await _avvia(t, v);
        a.vicini.prossimoErrore = ErroreProfilo.sconosciuto;
        vaiA(t, Percorsi.papaDi('P0'));
        await t.pumpAndSettle();
        return a;
      },
    ),
    (
      'Come funziona l\'affidabilità',
      (t, v) async {
        final a = await _avvia(t, v);
        vaiA(t, Percorsi.affidabilita);
        await t.pumpAndSettle();
        return a;
      },
    ),
  ];

  for (final scala in [1.0, 1.3, 2.0]) {
    for (final scuro in [false, true]) {
      for (final s in schermate) {
        testWidgets(
          'CV28: ${s.$1} senza overflow a 360x640, testo ${(scala * 100).round()}%, tema ${scuro ? 'scuro' : 'chiaro'}',
          (t) async {
            await s.$2(t, Vista(testo: scala, scuro: scuro));
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  }
}
