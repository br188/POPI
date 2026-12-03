// Widget test delle schermate "Papà vicini" (M2, P2.4): elenco per fasce,
// raggio, filtri, stati, scheda del papà, pagina affidabilità, banner.
// Riferimenti: papa-vicini.md §3, §9, §12.3 (CV3, CV4, CV7, CV10, CV12, CV14,
// CV21–CV24, CV26, CV28).

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/router/percorsi.dart';
import 'package:popi/core/testi/testi_profilo.dart';
import 'package:popi/core/testi/testi_vicini.dart';
import 'package:popi/features/vicini/screens/affidabilita_screen.dart';
import 'package:popi/features/vicini/screens/scheda_papa_screen.dart';
import 'package:popi/features/vicini/widgets/scheda_papa_vicino.dart';
import 'package:popi/features/vicini/widgets/stati_elenco.dart';
import 'package:popi/models/errore_profilo.dart';

import '../providers/finti_vicini.dart';
import 'aiuti_profilo.dart';

/// Ambiente con l'utente che cerca nella cella `u0nd9` (dati di §12.1).
Future<AmbienteProfilo> apri(
  WidgetTester t, {
  RepositoryViciniFinto? vicini,
  bool conDati = true,
  bool nascosto = false,
  List<String> mieiInteressi = const ['calcio'],
  // Schermo alto: l'elenco è pigro e costruisce solo ciò che si vede.
  Vista vista = const Vista(altezza: 3000),
  bool attendi = true,
}) async {
  final repo = vicini ?? RepositoryViciniFinto();
  if (conDati && vicini == null) repo.aggiungiDatiDiProva();
  final a = AmbienteProfilo(vicini: repo);
  a.profili.imposta(
    a.uid,
    profiloVicino(nome: 'Io', interessi: mieiInteressi, visibile: !nascosto),
  );
  await avviaProfilo(t, a, vista: vista, attendi: attendi);
  return a;
}

Finder testo(String s) => find.text(s);

void main() {
  group('Elenco per fasce (CV3, CV4, CV7)', () {
    testWidgets(
      'CV4: raggio predefinito 10 km, sezioni in ordine e senza vuote',
      (t) async {
        await apri(t);
        expect(testo(TestiVicini.titolo), findsOneWidget);
        expect(testo('Meno di 5 km'), findsOneWidget);
        expect(testo('Tra 5 e 10 km'), findsOneWidget);
        expect(testo('Tra 10 e 25 km'), findsNothing);
        final alto = t.getTopLeft(testo('Meno di 5 km')).dy;
        final basso = t.getTopLeft(testo('Tra 5 e 10 km')).dy;
        expect(alto, lessThan(basso));
      },
    );

    testWidgets('CV3, CV7: raggio 5 km mostra solo la fascia vicina e salva', (
      t,
    ) async {
      final a = await apri(t);
      await t.tap(
        find.descendant(of: chiave('vicini_raggio'), matching: testo('5 km')),
      );
      await t.pumpAndSettle();
      expect(testo('Meno di 5 km'), findsOneWidget);
      expect(testo('Tra 5 e 10 km'), findsNothing);
      expect(a.vicini.raggiSalvati.last.$2, 5);
      expect(find.textContaining('entro 5 km'), findsWidgets);
    });

    testWidgets('CV3, CV7: raggio 25 km mostra tre sezioni e salva', (t) async {
      final a = await apri(t);
      await t.tap(
        find.descendant(of: chiave('vicini_raggio'), matching: testo('25 km')),
      );
      await t.pumpAndSettle();
      expect(testo('Meno di 5 km'), findsOneWidget);
      expect(testo('Tra 5 e 10 km'), findsOneWidget);
      expect(testo('Tra 10 e 25 km'), findsOneWidget);
      expect(a.vicini.raggiSalvati.last.$2, 25);
    });

    testWidgets('CV7: il raggio salvato in utenti viene mostrato all\'avvio', (
      t,
    ) async {
      // Il documento di prova ha raggio assente: vale 10.
      await apri(t);
      final selettore = t.widget<SegmentedButton<int>>(chiave('vicini_raggio'));
      expect(selettore.selected, {10});
    });

    testWidgets(
      'CV10: P0 e P1 hanno lo stesso testo di fascia, nessun km numerico',
      (t) async {
        await apri(t);
        // Nessuna distanza numerica diversa dalle soglie 5/10/25 (CV9).
        final testi = t
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
            .toList();
        final km = RegExp(r'(\d+[,.]?\d*)\s*km');
        for (final s in testi) {
          for (final m in km.allMatches(s)) {
            expect(
              ['5', '10', '25'],
              contains(m.group(1)),
              reason: 'testo con distanza non ammessa: "$s"',
            );
          }
        }
      },
    );

    testWidgets(
      'CV12: con la posizione negata l\'elenco funziona e non parla di permessi',
      (t) async {
        final a = AmbienteProfilo(
          vicini: RepositoryViciniFinto()..aggiungiDatiDiProva(),
          posizione: ServizioPosizioneFinto(),
        );
        a.profili.imposta(a.uid, profiloVicino(nome: 'Io'));
        await avviaProfilo(t, a);
        expect(testo('Meno di 5 km'), findsOneWidget);
        expect(a.posizione.richiestePermesso, 0);
        expect(a.posizione.letture, 0);
        expect(find.textContaining('permesso'), findsNothing);
        expect(find.textContaining('posizione'), findsNothing);
      },
    );

    testWidgets('CV18: il proprio profilo non compare nell\'elenco', (t) async {
      // Il proprio profilo sta nella stessa cella (u0nd9) dei dati di prova:
      // la query lo restituirebbe, quindi è il filtro del provider a escluderlo.
      final repo = RepositoryViciniFinto()..aggiungiDatiDiProva();
      final a = AmbienteProfilo(vicini: repo);
      repo.profili[a.uid] = profiloVicino(nome: 'SonoIo');
      a.profili.imposta(a.uid, repo.profili[a.uid]);
      await avviaProfilo(t, a);
      // Le card degli altri papà ci sono (non è un elenco vuoto).
      expect(
        find.descendant(
          of: chiave('vicini_scroll'),
          matching: find.byType(SchedaPapaVicino),
        ),
        findsWidgets,
      );
      expect(find.byKey(ValueKey(a.uid)), findsNothing);
      // Dentro le card il nome non compare; il saluto in intestazione sì.
      expect(
        find.descendant(
          of: find.byType(SchedaPapaVicino),
          matching: find.textContaining('SonoIo'),
        ),
        findsNothing,
      );
      expect(testo(TestiProfilo.saluto('SonoIo')), findsOneWidget);
    });
  });

  group('Filtri (CV14)', () {
    Future<void> apriFoglio(WidgetTester t) async {
      await tocca(t, 'vicini_filtri');
      await t.pumpAndSettle();
    }

    testWidgets('CV14: filtro per fascia: numero sul pulsante, chip e elenco', (
      t,
    ) async {
      await apri(t);
      await apriFoglio(t);
      await t.tap(find.widgetWithText(FilterChip, TestiProfilo.fascia('0-2')));
      await t.pump();
      await tocca(t, 'filtri_applica');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.filtriConNumero(1)), findsOneWidget);
      expect(find.byType(InputChip), findsOneWidget);
      // F1 e F4 hanno 0-2: l'elenco si accorcia ma c'è ancora una sezione.
      expect(testo('Meno di 5 km'), findsOneWidget);
    });

    testWidgets(
      'CV14: togliere un chip aggiorna subito l\'elenco e il numero',
      (t) async {
        await apri(t);
        await apriFoglio(t);
        await t.tap(
          find.widgetWithText(FilterChip, TestiProfilo.fascia('15-17')),
        );
        await t.pump();
        await tocca(t, 'filtri_applica');
        await t.pumpAndSettle();
        expect(testo(TestiVicini.vuotoConFiltri), findsOneWidget);
        expect(testo(TestiVicini.filtriConNumero(1)), findsOneWidget);
        // Rimuove il chip con la X (tooltip).
        await t.tap(
          find.byTooltip(TestiVicini.togliFiltro(TestiProfilo.fascia('15-17'))),
        );
        await t.pumpAndSettle();
        expect(find.byType(InputChip), findsNothing);
        expect(testo(TestiVicini.filtriConNumero(0)), findsOneWidget);
        expect(testo('Meno di 5 km'), findsOneWidget);
      },
    );

    testWidgets('CV14: "Azzera" nel foglio toglie tutti i filtri', (t) async {
      await apri(t);
      await apriFoglio(t);
      await t.tap(
        find.widgetWithText(FilterChip, TestiProfilo.interesse('calcio')),
      );
      await t.tap(find.widgetWithText(FilterChip, TestiProfilo.fascia('0-2')));
      await t.pump();
      await tocca(t, 'filtri_applica');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.filtriConNumero(2)), findsOneWidget);
      await apriFoglio(t);
      await tocca(t, 'filtri_azzera');
      await tocca(t, 'filtri_applica');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.filtriConNumero(0)), findsOneWidget);
      expect(find.byType(InputChip), findsNothing);
    });

    testWidgets('CV14: "I miei interessi" seleziona i miei interessi', (
      t,
    ) async {
      await apri(t, mieiInteressi: ['calcio', 'parchi']);
      await apriFoglio(t);
      await tocca(t, 'filtri_miei_interessi');
      await tocca(t, 'filtri_applica');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.filtriConNumero(2)), findsOneWidget);
    });

    testWidgets('CV15: cambiare i filtri non invia nuove query', (t) async {
      final a = await apri(t);
      final prima = a.vicini.query.length;
      await apriFoglio(t);
      await t.tap(
        find.widgetWithText(FilterChip, TestiProfilo.interesse('calcio')),
      );
      await t.pump();
      await tocca(t, 'filtri_applica');
      await t.pumpAndSettle();
      expect(a.vicini.query.length, prima);
    });

    testWidgets('CV17: i filtri non vengono scritti nel database', (t) async {
      final a = await apri(t);
      await apriFoglio(t);
      await t.tap(
        find.widgetWithText(FilterChip, TestiProfilo.interesse('calcio')),
      );
      await t.pump();
      await tocca(t, 'filtri_applica');
      await t.pumpAndSettle();
      expect(a.vicini.raggiSalvati, isEmpty);
      expect(
        a.utenti.documenti.values.every(
          (d) => !d.toMap().containsKey('filtri'),
        ),
        isTrue,
      );
    });
  });

  group('Stati dell\'elenco (CV28)', () {
    testWidgets('scheletri durante il primo caricamento, poi l\'elenco', (
      t,
    ) async {
      final repo = RepositoryViciniFinto()..aggiungiDatiDiProva();
      repo.attesa = Completer<void>();
      await apri(t, vicini: repo, attendi: false);
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(ScheletroScheda), findsWidgets);
      repo.attesa!.complete();
      await t.pumpAndSettle();
      expect(find.byType(ScheletroScheda), findsNothing);
      expect(testo('Meno di 5 km'), findsOneWidget);
    });

    testWidgets('vuoto senza filtri a 10 km: testo e "Cerca entro 25 km"', (
      t,
    ) async {
      final a = await apri(t, conDati: false);
      expect(testo(TestiVicini.vuotoSenzaFiltri(10)), findsOneWidget);
      await tocca(t, 'vicini_cerca_25');
      await t.pumpAndSettle();
      expect(a.vicini.raggiSalvati.last.$2, 25);
      expect(testo(TestiVicini.vuotoSenzaFiltri(25)), findsOneWidget);
      // A 25 km non c'è più il pulsante e compare il testo dedicato.
      expect(chiave('vicini_cerca_25'), findsNothing);
      expect(testo(TestiVicini.vuotoA25), findsOneWidget);
    });

    testWidgets('vuoto con filtri: "Azzera filtri" ripristina l\'elenco', (
      t,
    ) async {
      await apri(t);
      await tocca(t, 'vicini_filtri');
      await t.pumpAndSettle();
      await t.tap(
        find.widgetWithText(FilterChip, TestiProfilo.fascia('15-17')),
      );
      await t.pump();
      await tocca(t, 'filtri_applica');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.vuotoConFiltri), findsOneWidget);
      await tocca(t, 'vicini_azzera_filtri');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.vuotoConFiltri), findsNothing);
      expect(testo('Meno di 5 km'), findsOneWidget);
    });

    testWidgets('nessuna rete: messaggio e "Riprova" che funziona', (t) async {
      final repo = RepositoryViciniFinto()
        ..aggiungiDatiDiProva()
        ..prossimoErrore = ErroreProfilo.nessunaRete;
      await apri(t, vicini: repo);
      expect(testo(TestiVicini.nessunaRete), findsOneWidget);
      await tocca(t, 'vicini_riprova');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.nessunaRete), findsNothing);
      expect(testo('Meno di 5 km'), findsOneWidget);
    });

    testWidgets('errore generico: messaggio e "Riprova"', (t) async {
      final repo = RepositoryViciniFinto()
        ..aggiungiDatiDiProva()
        ..prossimoErrore = ErroreProfilo.sconosciuto;
      await apri(t, vicini: repo);
      expect(testo(TestiVicini.erroreGenerico), findsOneWidget);
      await tocca(t, 'vicini_riprova');
      await t.pumpAndSettle();
      expect(testo('Meno di 5 km'), findsOneWidget);
    });

    testWidgets('offline con cache: elenco visibile e banner offline', (
      t,
    ) async {
      final repo = RepositoryViciniFinto()
        ..aggiungiDatiDiProva()
        ..daCache = true;
      await apri(t, vicini: repo);
      expect(testo('Meno di 5 km'), findsOneWidget);
      expect(find.textContaining(TestiVicini.offline), findsOneWidget);
    });

    testWidgets(
      'profilo proprio nascosto: riquadro con "Modifica profilo", elenco attivo',
      (t) async {
        await apri(t, nascosto: true);
        expect(
          find.textContaining(TestiVicini.profiloNascosto),
          findsOneWidget,
        );
        expect(chiave('vicini_modifica_profilo'), findsOneWidget);
        expect(testo('Meno di 5 km'), findsOneWidget);
      },
    );

    testWidgets('profilo visibile: nessun riquadro del profilo nascosto', (
      t,
    ) async {
      await apri(t);
      expect(find.textContaining(TestiVicini.profiloNascosto), findsNothing);
    });

    testWidgets('"Come calcoliamo le distanze" apre il foglio e si chiude', (
      t,
    ) async {
      await apri(t);
      await tocca(t, 'vicini_come_calcoliamo');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.comeCalcoliamoTesto), findsOneWidget);
      await tocca(t, 'foglio_ho_capito');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.comeCalcoliamoTesto), findsNothing);
    });
  });

  group('Scheda del papà e affidabilità (CV21–CV24, CV26)', () {
    testWidgets(
      'CV21, CV24: tocco sulla scheda, dettaglio e indietro all\'elenco',
      (t) async {
        final repo = RepositoryViciniFinto()..aggiungiDatiDiProva();
        repo.profili['P0'] = profiloVicino(
          nome: 'Luca',
          interessi: ['calcio', 'cucina'],
          figliFasce: ['0-2'],
          presentazione: 'Ciao a tutti',
        );
        await apri(t, vicini: repo);
        await t.tap(find.textContaining('Luca').first);
        await t.pumpAndSettle();
        expect(find.byType(SchedaPapaScreen), findsOneWidget);
        expect(testo('Ciao a tutti'), findsOneWidget);
        expect(testo(TestiVicini.chiSono), findsOneWidget);
        expect(find.textContaining('u0nd9'), findsNothing); // niente geohash
        expect(find.textContaining('Milano'), findsWidgets);
        expect(find.textContaining('meno di 5 km'), findsWidgets);
        await tocca(t, 'scheda_indietro');
        await t.pumpAndSettle();
        expect(find.byType(SchedaPapaScreen), findsNothing);
        expect(testo('Meno di 5 km'), findsOneWidget);
      },
    );

    testWidgets('CV24: tornando indietro raggio e filtri restano invariati', (
      t,
    ) async {
      await apri(t);
      await t.tap(
        find.descendant(of: chiave('vicini_raggio'), matching: testo('25 km')),
      );
      await t.pumpAndSettle();
      await tocca(t, 'vicini_filtri');
      await t.pumpAndSettle();
      await t.tap(
        find.widgetWithText(FilterChip, TestiProfilo.interesse('calcio')),
      );
      await t.pump();
      await tocca(t, 'filtri_applica');
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('F1')));
      await t.tap(find.byKey(const ValueKey('F1')));
      await t.pumpAndSettle();
      expect(find.byType(SchedaPapaScreen), findsOneWidget);
      await tocca(t, 'scheda_indietro');
      await t.pumpAndSettle();
      expect(t.widget<SegmentedButton<int>>(chiave('vicini_raggio')).selected, {
        25,
      });
      expect(testo(TestiVicini.filtriConNumero(1)), findsOneWidget);
    });

    testWidgets(
      'CV22: profilo diventato nascosto: "non più disponibile" e sparisce dall\'elenco',
      (t) async {
        final repo = RepositoryViciniFinto()..aggiungiDatiDiProva();
        repo.profili['P0'] = profiloVicino(nome: 'Marco');
        await apri(t, vicini: repo);
        repo.profili['P0'] = profiloVicino(nome: 'Marco', visibile: false);
        await t.tap(find.textContaining('Marco').first);
        await t.pumpAndSettle();
        expect(testo(TestiVicini.nonDisponibile), findsOneWidget);
        await tocca(t, 'scheda_torna');
        await t.pumpAndSettle();
        expect(find.textContaining('Marco'), findsNothing);
      },
    );

    testWidgets('CV23: uid inesistente mostra "non più disponibile"', (
      t,
    ) async {
      final a = await apri(t);
      vaiA(t, Percorsi.papaDi('inesistente'));
      await t.pumpAndSettle();
      expect(testo(TestiVicini.nonDisponibile), findsOneWidget);
      expect(a.vicini.letture, contains('inesistente'));
    });

    testWidgets(
      'CV23: il proprio uid porta a /profilo senza leggere la scheda',
      (t) async {
        final a = await apri(t);
        vaiA(t, Percorsi.papaDi(a.uid));
        await t.pumpAndSettle();
        expect(find.byType(SchedaPapaScreen), findsNothing);
        expect(a.vicini.letture, isNot(contains(a.uid)));
        expect(find.byKey(const Key('home_esci')), findsOneWidget);
      },
    );

    testWidgets('errore nella scheda: messaggio e "Riprova"', (t) async {
      final a = await apri(t);
      a.vicini.prossimoErrore = ErroreProfilo.sconosciuto;
      vaiA(t, Percorsi.papaDi('P0'));
      await t.pumpAndSettle();
      expect(testo(TestiVicini.erroreGenerico), findsOneWidget);
      await tocca(t, 'scheda_riprova');
      await t.pumpAndSettle();
      expect(testo(TestiVicini.erroreGenerico), findsNothing);
      expect(find.byType(SchedaPapaScreen), findsOneWidget);
    });

    testWidgets(
      'CV26: ogni scheda dell\'elenco mostra il chip del livello con testo',
      (t) async {
        await apri(t);
        // P0, P1, P2, P3, P4 (profili di 1 mese, senza foto né presentazione).
        expect(find.text('Nuovo'), findsWidgets);
      },
    );

    testWidgets(
      'CV26: nella scheda di dettaglio il tocco sul chip apre /affidabilita',
      (t) async {
        await apri(t);
        vaiA(t, Percorsi.papaDi('P0'));
        await t.pumpAndSettle();
        await t.tap(find.text('Nuovo').first);
        await t.pumpAndSettle();
        expect(find.byType(AffidabilitaScreen), findsOneWidget);
        expect(testo(TestiVicini.livelloNuovoTitolo), findsOneWidget);
        expect(testo(TestiVicini.livelloAttivoTitolo), findsOneWidget);
        await tocca(t, 'affidabilita_indietro');
        await t.pumpAndSettle();
        expect(find.byType(AffidabilitaScreen), findsNothing);
      },
    );

    testWidgets(
      'CV26: nell\'elenco il chip non è toccabile, il tocco apre la scheda del papà',
      (t) async {
        await apri(t);
        await t.tap(find.text('Nuovo').first);
        await t.pumpAndSettle();
        expect(find.byType(AffidabilitaScreen), findsNothing);
        expect(find.byType(SchedaPapaScreen), findsOneWidget);
      },
    );

    testWidgets('CV27: nessun numero, stella o percentuale di affidabilità', (
      t,
    ) async {
      await apri(t);
      vaiA(t, Percorsi.affidabilita);
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.star), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      expect(find.textContaining(RegExp(r'\d+/\d+')), findsNothing);
    });
  });
}
