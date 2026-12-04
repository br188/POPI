// Widget test della barra della città, del foglio "Dove cerchi?", della
// zona di casa e dell'onboarding a 4 passi (P5.0c).
// Riferimenti: citta-ricerca.md §3 e §8 (CR1–CR14, CR18–CR22).

import 'package:material_ui/material_ui.dart';
import 'package:popi/models/profilo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/app/popi_app.dart';
import 'package:popi/core/testi/testi_citta.dart';
import 'package:popi/core/geo/vicinanza.dart';
import 'package:popi/core/testi/testi_profilo.dart';
import 'package:popi/core/testi/testi_vicini.dart';
import 'package:popi/models/luogo_attivo.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/services/servizio_posizione.dart';

import '../providers/finti_m3_m4.dart';
import 'aiuti_profilo.dart';

/// Ambiente con i finti della città accessibili dal test.
class _Amb {
  _Amb({
    Profilo? profilo,
    ServizioPosizioneFinto? posizione,
    this.adesso,
    bool senzaProfilo = false,
  }) : ambiente = AmbienteProfilo(posizione: posizione) {
    if (!senzaProfilo) {
      ambiente.profili.imposta(ambiente.uid, profilo ?? profiloCompleto());
    }
    ambiente.vicini.aggiungiDatiDiProva();
  }

  final AmbienteProfilo ambiente;
  final DateTime Function()? adesso;
  final FintiM3M4 finti = FintiM3M4();

  ServizioPosizioneFinto get posizione => ambiente.posizione;
  RepositoryProfiliFinto get profili => ambiente.profili;

  Future<void> avvia(
    WidgetTester tester, {
    Vista vista = const Vista(altezza: 3000),
  }) async {
    tester.view.physicalSize = Size(vista.larghezza, vista.altezza);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = vista.testo;
    tester.platformDispatcher.platformBrightnessTestValue = vista.scuro
        ? Brightness.dark
        : Brightness.light;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servizioAccessoProvider.overrideWithValue(ambiente.servizio),
          repositoryUtentiProvider.overrideWithValue(ambiente.utenti),
          repositoryProfiliProvider.overrideWithValue(ambiente.profili),
          repositoryViciniProvider.overrideWithValue(ambiente.vicini),
          servizioPosizioneProvider.overrideWithValue(ambiente.posizione),
          servizioGeocodificaProvider.overrideWithValue(ambiente.geocoder),
          selettoreImmaginiProvider.overrideWithValue(ambiente.selettore),
          if (adesso != null) orologioProvider.overrideWithValue(adesso!),
          ...finti.override,
        ],
        child: const PopiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Finder _testo(String s) => find.text(s);

Future<void> _apriFoglio(WidgetTester t) async {
  await tocca(t, 'barra_citta');
  await t.pumpAndSettle();
}

Future<void> _cerca(WidgetTester t, String testo) async {
  await t.enterText(chiave('campo_comune'), testo);
  await t.pumpAndSettle();
}

String _nomeBarra(WidgetTester t) =>
    (t.widget(chiave('barra_citta_nome')) as Text).data!;

void main() {
  group('Barra della città (CR1–CR4)', () {
    testWidgets(
      'CR1: zona di casa -> "Milano · Brera" e "La tua zona", con etichetta per il lettore',
      (t) async {
        await _Amb().avvia(t);
        expect(_nomeBarra(t), 'Milano · Brera');
        expect(_testo(TestiCitta.latuaZona), findsOneWidget);
        expect(
          find.bySemanticsLabel('Città: Milano · Brera. Tocca per cambiare.'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Distanze approssimate da Milano · Brera'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'CR2, CR3: ricerca dalla seconda lettera, scelta, barra e recenti',
      (t) async {
        final a = _Amb();
        await a.avvia(t);
        await _apriFoglio(t);
        await _cerca(t, 'r');
        expect(chiave('comune_058091'), findsNothing); // meno di 2 caratteri
        await _cerca(t, 'rom');
        expect(chiave('comune_058091'), findsOneWidget); // Roma (RM)
        expect(_testo('Roma (RM)'), findsOneWidget);
        await tocca(t, 'comune_058091');
        await t.pumpAndSettle();
        expect(chiave('campo_comune'), findsNothing, reason: 'foglio chiuso');
        expect(_nomeBarra(t), 'Roma');
        expect(find.textContaining('da il centro di Roma'), findsNothing);
        expect(
          find.textContaining('Distanze approssimate dal centro di Roma'),
          findsOneWidget,
        );
        // Recenti: Roma c'è; "x" la toglie
        await _apriFoglio(t);
        expect(chiave('recente_058091'), findsOneWidget);
        await tocca(t, 'recente_togli_058091');
        await t.pumpAndSettle();
        expect(chiave('recente_058091'), findsNothing);
      },
    );

    testWidgets('CR4: omonimi con la sigla, "Cancella recenti"', (t) async {
      await _Amb().avvia(t);
      await _apriFoglio(t);
      await _cerca(t, 'calliano');
      await tocca(t, 'comune_022035');
      await t.pumpAndSettle();
      expect(_nomeBarra(t), 'Calliano (TN)');
      await _apriFoglio(t);
      await tocca(t, 'cancella_recenti');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('cancella_recenti')), findsNothing);
    });

    testWidgets('Nessun comune trovato e "La mia zona di casa"', (t) async {
      await _Amb().avvia(t);
      await _apriFoglio(t);
      await _cerca(t, 'zzzz');
      expect(_testo(TestiCitta.nessunComune), findsOneWidget);
      expect(_testo(TestiCitta.soloItalia), findsOneWidget);
      await _cerca(t, '');
      expect(chiave('scegli_casa'), findsOneWidget);
      await tocca(t, 'foglio_citta_chiudi');
      await t.pumpAndSettle();
      expect(_nomeBarra(t), 'Milano · Brera');
    });
  });

  group('Usa la mia posizione (CR10–CR12)', () {
    testWidgets(
      'CR10: la posizione si legge solo al tocco; barra "Vicino a te · Milano"',
      (t) async {
        final a = _Amb();
        await a.avvia(t);
        expect(a.posizione.letture, 0);
        await _apriFoglio(t);
        expect(a.posizione.letture, 0);
        expect(_testo(TestiCitta.spiegazionePosizione), findsOneWidget);
        await tocca(t, 'usa_posizione');
        await t.pumpAndSettle();
        expect(a.posizione.letture, 1);
        expect(_nomeBarra(t), 'Vicino a te · Milano');
        expect(
          find.textContaining('Distanze approssimate dalla tua posizione'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'CR12: negato per sempre -> messaggio, "Apri impostazioni", la ricerca resta',
      (t) async {
        final a = _Amb(
          posizione: ServizioPosizioneFinto(
            permesso: PermessoPosizione.negatoPerSempre,
            dopoRichiesta: PermessoPosizione.negatoPerSempre,
          ),
        );
        await a.avvia(t);
        await _apriFoglio(t);
        await tocca(t, 'usa_posizione');
        await t.pumpAndSettle();
        expect(chiave('posizione_errore'), findsOneWidget);
        expect(chiave('posizione_impostazioni'), findsOneWidget);
        await tocca(t, 'posizione_impostazioni');
        expect(a.posizione.impostazioniApp, 1);
        expect(chiave('campo_comune'), findsOneWidget);
        expect(_nomeBarra(t), 'Milano · Brera');
      },
    );

    testWidgets(
      'Posizione non trovata in tempo: messaggio e campo di ricerca',
      (t) async {
        final a = _Amb(posizione: ServizioPosizioneFinto(scadeIlTempo: true));
        await a.avvia(t);
        await _apriFoglio(t);
        await tocca(t, 'usa_posizione');
        await t.pumpAndSettle();
        expect(
          find.textContaining('Non riusciamo a trovare la tua posizione'),
          findsOneWidget,
        );
        expect(chiave('campo_comune'), findsOneWidget);
      },
    );
  });

  group('Senza zona di casa (CR14, CR18)', () {
    testWidgets('invito e "Dove vuoi cercare papà?", nessun permesso chiesto', (
      t,
    ) async {
      final a = _Amb(profilo: profiloCompleto(senzaZona: true));
      await a.avvia(t);
      expect(chiave('invito_zona_casa'), findsOneWidget);
      expect(chiave('dove_vuoi_cercare'), findsOneWidget);
      expect(_testo(TestiCitta.doveVuoiCercare), findsOneWidget);
      expect(_nomeBarra(t), TestiCitta.scegliCitta);
      expect(a.posizione.richiestePermesso, 0);
      expect(a.posizione.letture, 0);
      // La ricerca in linea porta all'elenco
      await _cerca(t, 'Milano');
      await tocca(t, 'comune_015146');
      await t.pumpAndSettle();
      expect(chiave('dove_vuoi_cercare'), findsNothing);
      expect(_nomeBarra(t), 'Milano');
      expect(chiave('invito_zona_casa'), findsOneWidget);
    });

    testWidgets('l\'invito porta alla zona di casa', (t) async {
      final a = _Amb(profilo: profiloCompleto(senzaZona: true));
      await a.avvia(t);
      await tocca(t, 'invito_zona_azione');
      await t.pumpAndSettle();
      expect(_testo(TestiCitta.zonaTitolo), findsWidgets);
      expect(_testo(TestiCitta.zonaNonIndicata), findsOneWidget);
      expect(chiave('zona_togli'), findsNothing);
    });
  });

  group('Zona di casa (CR19–CR22)', () {
    Future<void> apriZona(WidgetTester t) async {
      vaiA(t, '/zona-casa');
      await t.pumpAndSettle();
    }

    testWidgets('dalla posizione: conferma con il quartiere e salvataggio', (
      t,
    ) async {
      final a = _Amb(profilo: profiloCompleto(senzaZona: true));
      await a.avvia(t);
      await apriZona(t);
      expect(a.posizione.letture, 0);
      await tocca(t, 'zona_usa_posizione');
      await t.pumpAndSettle();
      expect(chiave('zona_conferma_testo'), findsOneWidget);
      expect(find.textContaining('Milano'), findsWidgets);
      await tocca(t, 'zona_conferma');
      await t.pumpAndSettle();
      expect(a.profili.chiamate, contains('impostaZona'));
      expect(a.profili.ultimaCittaManuale, isFalse);
      expect(_testo(TestiCitta.zonaAggiornata), findsOneWidget);
      expect(a.profili.profili[a.ambiente.uid]!.cittaCasa, 'Milano');
    });

    testWidgets('cerca il tuo comune: salva come scelta da te', (t) async {
      final a = _Amb(profilo: profiloCompleto(senzaZona: true));
      await a.avvia(t);
      await apriZona(t);
      await tocca(t, 'zona_cerca_comune');
      await t.pumpAndSettle();
      var b = t.widget(chiave('citta_conferma')) as dynamic;
      expect(b.onPressed, isNull);
      await scrivi(t, 'campo_citta', 'Roma');
      await t.pumpAndSettle();
      await tocca(t, 'citta_Roma_RM');
      await tocca(t, 'citta_conferma');
      await t.pumpAndSettle();
      expect(a.profili.ultimaCittaManuale, isTrue);
      expect(a.posizione.letture, 0);
    });

    testWidgets('togli la zona di casa: conferma e scrittura', (t) async {
      final a = _Amb();
      await a.avvia(t);
      await apriZona(t);
      expect(find.textContaining('Milano · Brera'), findsWidgets);
      await tocca(t, 'zona_togli');
      await t.pumpAndSettle();
      expect(_testo(TestiCitta.togliTesto), findsOneWidget);
      await tocca(t, 'zona_togli_annulla');
      await t.pumpAndSettle();
      expect(a.profili.chiamate, isNot(contains('togliZona')));
      await tocca(t, 'zona_togli');
      await t.pumpAndSettle();
      await tocca(t, 'zona_togli_conferma');
      await t.pumpAndSettle();
      expect(a.profili.chiamate, contains('togliZona'));
      expect(a.profili.profili[a.ambiente.uid]!.haZona, isFalse);
    });

    testWidgets(
      'CR21: cambio entro 24 ore -> pulsanti disattivati con la data, togliere resta possibile',
      (t) async {
        final adesso = DateTime(2026, 12, 3, 12);
        final a = _Amb(
          adesso: () => adesso,
          profilo: profiloCompleto(
            adesso: adesso.subtract(const Duration(days: 30)),
            zonaCambiataIl: adesso.subtract(const Duration(hours: 1)),
          ),
        );
        await a.avvia(t);
        await apriZona(t);
        expect(chiave('zona_bloccata'), findsOneWidget);
        expect(
          find.textContaining('Potrai cambiare la zona dopo il'),
          findsOneWidget,
        );
        expect(
          (t.widget(chiave('zona_usa_posizione')) as dynamic).onPressed,
          isNull,
        );
        expect(
          (t.widget(chiave('zona_cerca_comune')) as dynamic).onPressed,
          isNull,
        );
        expect(chiave('zona_togli'), findsOneWidget);
      },
    );

    testWidgets('Il mio profilo e Modifica profilo: riga "Zona di casa"', (
      t,
    ) async {
      final a = _Amb(profilo: profiloCompleto(senzaZona: true));
      await a.avvia(t);
      await tocca(t, 'home_profilo');
      await t.pumpAndSettle();
      expect(chiave('profilo_zona_casa'), findsOneWidget);
      expect(_testo(TestiCitta.zonaNonIndicata), findsOneWidget);
      // Nessuna riga della città nella scheda senza zona
      expect(find.byIcon(Icons.place_outlined), findsNothing);
      await tocca(t, 'profilo_zona_casa');
      await t.pumpAndSettle();
      expect(chiave('zona_cerca_comune'), findsOneWidget);
    });
  });

  group('Onboarding a 4 passi (CR15)', () {
    testWidgets('quattro passi senza zona e anteprima senza città', (t) async {
      final a = _Amb(senzaProfilo: true);
      await a.avvia(t);
      expect(_testo(TestiProfilo.passoDi(1)), findsOneWidget);
      expect(TestiProfilo.passoDi(1), 'Passo 1 di 4');
      await passoNome(t, 'Luca');
      expect(_testo('Passo 2 di 4'), findsOneWidget);
      await passoInteressi(t);
      expect(_testo('Passo 3 di 4'), findsOneWidget);
      await tocca(t, 'onboarding_salta');
      await t.pumpAndSettle();
      expect(_testo('Passo 4 di 4'), findsOneWidget);
      expect(find.byIcon(Icons.place_outlined), findsNothing);
      expect(a.posizione.richiestePermesso, 0);
    });
  });

  group('Layout: 360 dp, testo al 200%, chiaro e scuro', () {
    final schermate = <(String, Future<void> Function(WidgetTester, _Amb))>[
      ('Papà vicini con la barra', (t, a) async {}),
      (
        'Foglio "Dove cerchi?"',
        (t, a) async {
          await _apriFoglio(t);
        },
      ),
      (
        'Foglio con ricerca',
        (t, a) async {
          await _apriFoglio(t);
          await _cerca(t, 'cal');
        },
      ),
      (
        'Foglio con errore di posizione',
        (t, a) async {
          await _apriFoglio(t);
          await tocca(t, 'usa_posizione');
          await t.pumpAndSettle();
        },
      ),
      (
        'Zona di casa',
        (t, a) async {
          vaiA(t, '/zona-casa');
          await t.pumpAndSettle();
        },
      ),
      (
        'Zona di casa, conferma',
        (t, a) async {
          vaiA(t, '/zona-casa');
          await t.pumpAndSettle();
          await tocca(t, 'zona_usa_posizione');
          await t.pumpAndSettle();
        },
      ),
    ];
    for (final scala in [1.0, 2.0]) {
      for (final scuro in [false, true]) {
        for (final s in schermate) {
          testWidgets(
            '${s.$1}, testo ${(scala * 100).round()}%, ${scuro ? 'scuro' : 'chiaro'}',
            (t) async {
              final a = _Amb(
                posizione: s.$1.contains('errore')
                    ? ServizioPosizioneFinto(
                        permesso: PermessoPosizione.negatoPerSempre,
                        dopoRichiesta: PermessoPosizione.negatoPerSempre,
                      )
                    : null,
              );
              await a.avvia(
                t,
                vista: Vista(testo: scala, scuro: scuro),
              );
              await s.$2(t, a);
              expect(t.takeException(), isNull);
            },
          );
        }
      }
    }
    for (final scuro in [false, true]) {
      testWidgets(
        'Senza luogo e senza zona, testo 200%, ${scuro ? 'scuro' : 'chiaro'}',
        (t) async {
          final a = _Amb(profilo: profiloCompleto(senzaZona: true));
          await a.avvia(t, vista: Vista(testo: 2.0, scuro: scuro));
          await t.scrollUntilVisible(
            chiave('dove_vuoi_cercare'),
            300,
            scrollable: find.descendant(
              of: chiave('vicini_scroll'),
              matching: find.byType(Scrollable),
            ),
          );
          expect(chiave('dove_vuoi_cercare'), findsOneWidget);
          expect(t.takeException(), isNull);
        },
      );
    }
  });

  group('Verifica P5.0d: criteri senza test dedicato', () {
    testWidgets(
      'CR17: con la zona impostata non c\'è l\'invito in cima all\'elenco',
      (t) async {
        await _Amb().avvia(t);
        expect(chiave('invito_zona_casa'), findsNothing);
        expect(chiave('dove_vuoi_cercare'), findsNothing);
      },
    );

    testWidgets('CR23: la scheda pubblica con la zona mostra la città', (
      t,
    ) async {
      await _Amb().avvia(t);
      vaiA(t, '/papa/P0');
      await t.pumpAndSettle();
      expect(_testo('Milano'), findsWidgets);
    });

    test('CR24: la scheda dice "a meno di 5 km dal centro di Roma" e "da te" negli altri casi', () {
      final roma = LuogoComune(
        comune: comuniDiProva.firstWhere((c) => c.nome == 'Roma'),
        omonimo: false,
      );
      expect(
        TestiCitta.distanzaScheda(FasciaDistanza.entro5, roma),
        'a meno di 5 km dal centro di Roma',
      );
      expect(
        TestiCitta.distanzaScheda(FasciaDistanza.da5a10, null),
        'tra 5 e 10 km da te',
      );
    });

    test('CR23: senza città il testo della zona è vuoto, con quartiere "Milano · Brera"', () {
      expect(TestiVicini.zona('', null), '');
      expect(TestiVicini.zona('Milano', 'Brera'), 'Milano · Brera');
    });
  });
}
