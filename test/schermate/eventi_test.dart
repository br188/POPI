// Widget test delle schermate degli eventi (P5.4): barra, elenco, filtri,
// mappa, creazione in 5 passi, dettaglio, partecipazione, annullamento,
// segnalazione, chat dell'evento e righe in Messaggi.
// Riferimenti: eventi.md §3, §9 e criteri CE1–CE3, CE5, CE11, CE14, CE16,
// CE19, CE21, CE25, CE27, CE33.

import 'package:material_ui/material_ui.dart'
    show Checkbox, FilledButton, ListTile, TextField;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/app/popi_app.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/features/eventi/widgets/mappa_eventi.dart';
import 'package:popi/features/eventi/widgets/scheda_evento.dart';
import 'package:popi/models/bozza_evento.dart';
import 'package:popi/models/chat.dart';
import 'package:popi/models/errore_eventi.dart';
import 'package:popi/models/evento.dart';
import 'package:popi/providers/eventi_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stile_mappa_provider.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart'
    show ThemeReader;

import '../providers/finti_eventi.dart';
import '../providers/finti_vicini.dart';
import 'aiuti_messaggi.dart';

/// Fornitore di tessere vuote: nessuna rete nei test.
class _TessereVuote extends VectorTileProvider {
  @override
  Future<Uint8List> provide(TileIdentity tile) async => Uint8List(0);
  @override
  int get maximumZoom => 14;
  @override
  int get minimumZoom => 0;
  @override
  TileOffset get tileOffset => TileOffset.DEFAULT;
}

/// Stile con una sola sorgente e un livello: si disegna senza rete.
Style _stileVuoto() => Style(
  theme: ThemeReader().read({
    'version': 8,
    'name': 'prova',
    'sources': {
      'openmaptiles': {'type': 'vector'},
    },
    'layers': [
      {
        'id': 'acqua',
        'type': 'fill',
        'source': 'openmaptiles',
        'source-layer': 'water',
        'paint': {'fill-color': '#9cc'},
      },
    ],
  }),
  providers: TileProviders({'openmaptiles': _TessereVuote()}),
);

class AmbienteEventi extends AmbienteMessaggi {
  AmbienteEventi({super.nascosto});

  /// Se valorizzato sostituisce lo stile vuoto (es. per simulare errori).
  Style? stileMappa;

  /// Se `true` il caricamento dello stile lancia un errore (ripiego mappa).
  bool stileInErrore = false;

  /// Quante volte è stato richiesto lo stile.
  int caricamentiStile = 0;

  final luogo = ServizioLuogoFinto();

  /// Finti con l'orologio degli eventi allineato a quello dell'app.
  final FintiM3M4 f = FintiM3M4(
    eventi: RepositoryEventiFinto(orologio: oraDiProva),
  );
  RepositoryEventiFinto get eventi => f.eventi;

  void conDatiDiProva() {
    base.vicini.profili['ORG'] = profiloVicino(nome: 'Marco');
    base.vicini.profili['ORG2'] = profiloVicino(nome: 'Paolo');
    base.vicini.profili['P1'] = profiloVicino(nome: 'Luca');
    eventi.aggiungiDatiDiProva(oraDiProva());
  }
}

Future<AmbienteEventi> apri(
  WidgetTester t, {
  void Function(AmbienteEventi a)? prepara,
  Vista vista = const Vista(altezza: 2400),
  String percorso = '/eventi',
  bool nascosto = false,
  bool dati = true,
}) async {
  final a = AmbienteEventi(nascosto: nascosto);
  if (dati) a.conDatiDiProva();
  prepara?.call(a);
  t.view.physicalSize = Size(vista.larghezza, vista.altezza);
  t.view.devicePixelRatio = 1.0;
  t.platformDispatcher.textScaleFactorTestValue = vista.testo;
  t.platformDispatcher.platformBrightnessTestValue = vista.scuro
      ? Brightness.dark
      : Brightness.light;
  addTearDown(() {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
    t.platformDispatcher.clearTextScaleFactorTestValue();
    t.platformDispatcher.clearPlatformBrightnessTestValue();
  });
  final b = a.base;
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        servizioAccessoProvider.overrideWithValue(b.servizio),
        repositoryUtentiProvider.overrideWithValue(b.utenti),
        repositoryProfiliProvider.overrideWithValue(b.profili),
        repositoryViciniProvider.overrideWithValue(b.vicini),
        servizioPosizioneProvider.overrideWithValue(b.posizione),
        servizioGeocodificaProvider.overrideWithValue(b.geocoder),
        selettoreImmaginiProvider.overrideWithValue(b.selettore),
        orologioProvider.overrideWithValue(oraDiProva),
        servizioLuogoProvider.overrideWithValue(a.luogo),
        // Nessuna rete nei test: stile vuoto (nessuna tessera da scaricare).
        costruttoreTessereProvider.overrideWithValue(
          (_) => const SizedBox.shrink(),
        ),
        caricatoreStileProvider.overrideWithValue(() async {
          a.caricamentiStile++;
          if (a.stileInErrore) throw Exception('rete assente');
          return a.stileMappa ?? _stileVuoto();
        }),
        ...a.f.override,
      ],
      child: const PopiApp(),
    ),
  );
  await t.pumpAndSettle();
  vaiA(t, percorso);
  await t.pumpAndSettle();
  return a;
}

ProviderContainer _c(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(PopiApp)));

Finder _testo(String s) => find.text(s);

/// Un evento mio (organizzatore = utente di prova) tra due giorni.
Evento _mio(AmbienteEventi a, {String id = 'mio'}) => eventoDiProva(
  id: id,
  organizzatore: a.io,
  inizio: oraDiProva().add(const Duration(days: 2)),
  titolo: 'Partita del sabato',
);

void main() {
  group('Barra e schermata Eventi', () {
    testWidgets(
      'CE1: la barra ha "Eventi", barra della città e "Crea evento"',
      (t) async {
        await apri(t, percorso: '/home');
        expect(chiave('barra_eventi'), findsOneWidget);
        await t.tap(chiave('barra_eventi'));
        await t.pumpAndSettle();
        expect(chiave('barra_citta'), findsOneWidget);
        expect(chiave('eventi_crea'), findsOneWidget);
        expect(_testo('Crea evento'), findsOneWidget);
        // Dopo lo scorrimento il pulsante resta visibile.
        await t.drag(chiave('eventi_lista'), const Offset(0, -400));
        await t.pumpAndSettle();
        expect(_testo('Crea evento'), findsOneWidget);
      },
    );

    testWidgets('CE11: la card mostra data, luogo, chip e posti', (t) async {
      await apri(t, vista: const Vista(altezza: 2400));
      expect(_testo('Calcetto e merenda al parco'), findsWidgets);
      expect(find.textContaining('Parco Sempione'), findsWidgets);
      expect(find.textContaining('a circa'), findsWidgets);
      expect(_testo('Completo'), findsOneWidget);
      expect(_testo('7 posti liberi'), findsWidgets);
      expect(_testo('Gratis'), findsWidgets);
      expect(find.textContaining('Con bambini'), findsWidgets);
      // L'evento di Roma è fuori raggio.
      expect(chiave('evento_roma'), findsNothing);
    });

    testWidgets('i filtri restringono l\'elenco e si azzerano', (t) async {
      await apri(t, vista: const Vista(altezza: 2400));
      expect(chiave('evento_e3'), findsOneWidget);
      await tocca(t, 'filtro_conBambini');
      await t.pumpAndSettle();
      expect(chiave('evento_e3'), findsNothing);
      expect(chiave('evento_e1'), findsOneWidget);
      await tocca(t, 'filtro_conBambini');
      await tocca(t, 'filtro_soloPapa');
      await t.pumpAndSettle();
      expect(chiave('evento_e1'), findsNothing);
      expect(chiave('evento_e3'), findsOneWidget);
      await tocca(t, 'filtro_gratis');
      await t.pumpAndSettle();
      expect(chiave('eventi_vuoto'), findsOneWidget);
      expect(_testo('Nessun evento corrisponde ai filtri.'), findsOneWidget);
      await t.tap(chiave('eventi_azzera_filtri'));
      await t.pumpAndSettle();
      expect(chiave('evento_e1'), findsOneWidget);
    });

    testWidgets('senza eventi: messaggio con "Proponine uno tu!"', (t) async {
      await apri(t, dati: false);
      expect(chiave('eventi_vuoto'), findsOneWidget);
      expect(_testo('Proponine uno tu!'), findsOneWidget);
      expect(chiave('eventi_vuoto_crea'), findsOneWidget);
    });

    testWidgets('CE14: la mappa ha segnaposto, attribuzione e nessun papà', (
      t,
    ) async {
      await apri(t, vista: const Vista(altezza: 1600));
      await t.tap(chiave('vista_mappa'));
      await t.pumpAndSettle();
      expect(chiave('eventi_mappa'), findsOneWidget);
      expect(chiave('segnaposto_e1'), findsOneWidget);
      expect(chiave('segnaposto_roma'), findsNothing);
      expect(chiave('mappa_attribuzione'), findsOneWidget);
      expect(find.textContaining('OpenFreeMap'), findsOneWidget);
      // Più eventi nello stesso parco: il tocco ne sceglie uno.
      await t.tap(chiave('segnaposto_e1'), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(find.byType(SchedaEvento), findsOneWidget);
    });

    testWidgets('I miei: sezioni Organizzo e Partecipo', (t) async {
      await apri(
        t,
        vista: const Vista(altezza: 2400),
        prepara: (a) {
          a.eventi.aggiungi(_mio(a));
          a.eventi.aggiungi(
            eventoDiProva(
              id: 'altro',
              inizio: oraDiProva().add(const Duration(days: 3)),
              titolo: 'Pomeriggio in piscina',
            ),
            altri: [a.io],
          );
        },
      );
      await t.tap(chiave('scheda_miei'));
      await t.pumpAndSettle();
      expect(_testo('Organizzo'), findsOneWidget);
      expect(_testo('Partecipo'), findsOneWidget);
      expect(_testo('Partita del sabato'), findsWidgets);
      expect(_testo('Pomeriggio in piscina'), findsWidgets);
    });

    testWidgets('I miei vuoto: "Cerca eventi" e "Crea evento"', (t) async {
      await apri(t, dati: false);
      await t.tap(chiave('scheda_miei'));
      await t.pumpAndSettle();
      expect(chiave('miei_vuoto'), findsOneWidget);
      await t.tap(chiave('miei_cerca'));
      await t.pumpAndSettle();
      expect(chiave('eventi_vuoto'), findsOneWidget);
    });

    testWidgets(
      'CE33: etichette per il lettore di schermo, 360 dp, testo 200%',
      (t) async {
        final sem = t.ensureSemantics();
        await apri(t, vista: const Vista(testo: 2.0, altezza: 2400));
        expect(
          find.bySemanticsLabel(RegExp('Calcetto e merenda al parco.*Gratis')),
          findsWidgets,
        );
        expect(
          find.bySemanticsLabel(RegExp('Questa settimana, filtro non attivo')),
          findsOneWidget,
        );
        expect(eccezioneTester(t), isNull);
        sem.dispose();
      },
    );

    testWidgets('tema scuro: nessun errore di layout', (t) async {
      await apri(t, vista: const Vista(scuro: true, altezza: 2400));
      expect(chiave('evento_e1'), findsOneWidget);
      expect(eccezioneTester(t), isNull);
    });
  });

  group('Crea evento', () {
    testWidgets('CE3: con il profilo nascosto compare il messaggio', (t) async {
      await apri(t, nascosto: true);
      await t.tap(chiave('eventi_crea'));
      await t.pumpAndSettle();
      expect(chiave('profilo_nascosto'), findsOneWidget);
      expect(
        find.textContaining('il tuo profilo deve essere visibile'),
        findsOneWidget,
      );
      expect(chiave('campo_titolo'), findsNothing);
      expect(chiave('rendi_visibile'), findsOneWidget);
    });

    testWidgets('CE2: "Avanti" si attiva solo con il passo valido', (t) async {
      await apri(t, percorso: '/eventi/nuovo');
      expect(_testo('Passo 1 di 5 · Cosa'), findsOneWidget);
      bool avantiAttivo() =>
          t.widget<FilledButton>(chiave('modulo_avanti')).onPressed != null;
      expect(avantiAttivo(), isFalse);
      await t.enterText(chiave('campo_titolo'), 'Calcetto al parco');
      await t.enterText(
        chiave('campo_descrizione'),
        'Partitella e merenda tutti insieme.',
      );
      await t.pump();
      expect(avantiAttivo(), isFalse, reason: 'manca il tipo');
      await t.tap(chiave('tipo_bambini'));
      await t.pump();
      expect(chiave('fascia_3-5'), findsOneWidget);
      expect(avantiAttivo(), isTrue);
      await t.tap(chiave('modulo_avanti'));
      await t.pumpAndSettle();
      expect(_testo('Passo 2 di 5 · Quando'), findsOneWidget);
      expect(avantiAttivo(), isFalse);
    });

    testWidgets('titolo troppo corto o con link: errore in linea', (t) async {
      await apri(t, percorso: '/eventi/nuovo');
      await t.enterText(chiave('campo_titolo'), 'Ciao');
      await t.pump();
      expect(find.textContaining('almeno 5'), findsOneWidget);
      await t.enterText(chiave('campo_titolo'), 'Vieni su www.esempio.it');
      await t.pump();
      expect(find.textContaining('email, link'), findsOneWidget);
    });

    testWidgets('uscire con dati chiede conferma', (t) async {
      await apri(t, percorso: '/eventi/nuovo');
      await t.enterText(chiave('campo_titolo'), 'Calcetto al parco');
      await t.pump();
      await t.tap(chiave('modulo_chiudi'));
      await t.pumpAndSettle();
      expect(_testo('Vuoi uscire?'), findsOneWidget);
      expect(_testo('L\'evento non verrà salvato.'), findsOneWidget);
      await t.tap(chiave('esci_resta'));
      await t.pumpAndSettle();
      expect(chiave('campo_titolo'), findsOneWidget);
      await t.tap(chiave('modulo_chiudi'));
      await t.pumpAndSettle();
      await t.tap(chiave('esci_conferma'));
      await t.pumpAndSettle();
      expect(chiave('campo_titolo'), findsNothing);
    });

    testWidgets('CE5/CE6: nel passo Dove "Avanti" serve spunta, nome e luogo', (
      t,
    ) async {
      final a = await apri(t, percorso: '/eventi/nuovo');
      final c = _c(t);
      final modulo = c.read(moduloEventoProvider(null).notifier);
      modulo.aggiorna(
        (b) => b.copia(
          titolo: 'Calcetto al parco',
          descrizione: 'Partitella e merenda tutti insieme.',
          conBambini: false,
          inizio: oraDiProva().add(const Duration(days: 3)),
          durata: const Duration(hours: 2),
        ),
      );
      modulo.vaiA(PassoEvento.dove);
      await t.pumpAndSettle();
      expect(chiave('mappa_luogo'), findsOneWidget);
      expect(chiave('avviso_luogo_pubblico'), findsOneWidget);
      bool avantiAttivo() =>
          t.widget<FilledButton>(chiave('modulo_avanti')).onPressed != null;
      expect(avantiAttivo(), isFalse);
      // Cerca un luogo e scegli il risultato.
      await t.enterText(chiave('campo_cerca_luogo'), 'Parco Sempione');
      await t.tap(chiave('pulsante_cerca_luogo'));
      await t.pumpAndSettle();
      await t.tap(find.byType(ListTile).first);
      await t.pumpAndSettle();
      expect(c.read(moduloEventoProvider(null)).bozza.luogo, isNotNull);
      expect(avantiAttivo(), isFalse, reason: 'manca la conferma');
      await t.ensureVisible(chiave('conferma_pubblico'));
      await t.tap(find.byType(Checkbox));
      await t.pumpAndSettle();
      expect(avantiAttivo(), isTrue);
      await t.enterText(chiave('campo_luogo_nome'), '');
      await t.pump();
      expect(avantiAttivo(), isFalse);
      // CE6: nessuna richiesta di permesso di posizione.
      expect(a.base.posizione.richiestePermesso, 0);
    });

    testWidgets('luogo senza risultati: messaggio sulla mappa', (t) async {
      final a = await apri(t, percorso: '/eventi/nuovo');
      a.luogo.risultati = const [];
      _c(t).read(moduloEventoProvider(null).notifier).vaiA(PassoEvento.dove);
      await t.pumpAndSettle();
      await t.enterText(chiave('campo_cerca_luogo'), 'xxxx');
      await t.tap(chiave('pulsante_cerca_luogo'));
      await t.pumpAndSettle();
      expect(
        _testo('Nessun luogo trovato. Sposta il segnaposto sulla mappa.'),
        findsOneWidget,
      );
    });

    testWidgets('riepilogo e pubblicazione: apre il dettaglio', (t) async {
      final a = await apri(t, percorso: '/eventi/nuovo', dati: false);
      final c = _c(t);
      final modulo = c.read(moduloEventoProvider(null).notifier);
      modulo.aggiorna(
        (b) => b.copia(
          titolo: 'Calcetto al parco',
          descrizione: 'Partitella e merenda tutti insieme.',
          conBambini: false,
          inizio: oraDiProva().add(const Duration(days: 3)),
          durata: const Duration(hours: 2),
          luogo: const Punto(45.4723, 9.1767),
          comune: 'Milano',
          luogoNome: 'Parco Sempione',
          luogoPubblicoConfermato: true,
        ),
      );
      modulo.vaiA(PassoEvento.riepilogo);
      await t.pumpAndSettle();
      expect(_testo('Passo 5 di 5 · Riepilogo'), findsOneWidget);
      expect(find.textContaining('Parco Sempione'), findsWidgets);
      // "Modifica" accanto a una sezione riporta a quel passo.
      await t.tap(chiave('riepilogo_modifica_cosa'));
      await t.pumpAndSettle();
      expect(chiave('campo_titolo'), findsOneWidget);
      modulo.vaiA(PassoEvento.riepilogo);
      await t.pumpAndSettle();
      await t.ensureVisible(chiave('modulo_pubblica'));
      await t.tap(chiave('modulo_pubblica'));
      await t.pumpAndSettle();
      expect(a.eventi.eventi.length, 1);
      // Si passa al dettaglio del proprio evento.
      expect(chiave('modulo_pubblica'), findsNothing);
      expect(chiave('dettaglio_indietro'), findsOneWidget);
      expect(find.textContaining('Evento pubblicato.'), findsOneWidget);
      expect(chiave('dettaglio_apri_chat'), findsOneWidget);
    });

    testWidgets('limite di 3 eventi al giorno: messaggio e bozza mantenuta', (
      t,
    ) async {
      final a = await apri(t, percorso: '/eventi/nuovo', dati: false);
      a.eventi.creatiOggi[a.io] = 3;
      final modulo = _c(t).read(moduloEventoProvider(null).notifier);
      modulo.aggiorna(
        (b) => b.copia(
          titolo: 'Calcetto al parco',
          descrizione: 'Partitella e merenda tutti insieme.',
          conBambini: false,
          inizio: oraDiProva().add(const Duration(days: 3)),
          durata: const Duration(hours: 2),
          luogo: const Punto(45.4723, 9.1767),
          comune: 'Milano',
          luogoNome: 'Parco Sempione',
          luogoPubblicoConfermato: true,
        ),
      );
      modulo.vaiA(PassoEvento.riepilogo);
      await t.pumpAndSettle();
      await t.ensureVisible(chiave('modulo_pubblica'));
      await t.tap(chiave('modulo_pubblica'));
      await t.pumpAndSettle();
      expect(
        _testo('Hai già creato 3 eventi oggi. Riprova domani.'),
        findsOneWidget,
      );
      expect(chiave('modulo_pubblica'), findsOneWidget);
    });
  });

  group('Dettaglio', () {
    testWidgets('CE16: chi non partecipa non vede l\'elenco', (t) async {
      await apri(t, percorso: '/evento/e1');
      expect(_testo('Calcetto e merenda al parco'), findsWidgets);
      expect(chiave('dettaglio_partecipa'), findsOneWidget);
      expect(chiave('partecipa_per_vedere'), findsOneWidget);
      expect(chiave('elenco_partecipanti'), findsNothing);
      expect(_testo('1 di 8 partecipanti'), findsOneWidget);
      expect(_testo('Marco'), findsOneWidget);
      expect(chiave('dettaglio_menu'), findsOneWidget);
    });

    testWidgets('Partecipa e Non vengo più', (t) async {
      final a = await apri(t, percorso: '/evento/e1');
      await t.tap(chiave('dettaglio_partecipa'));
      await t.pumpAndSettle();
      expect(find.textContaining('luogo pubblico'), findsOneWidget);
      await t.tap(chiave('conferma_partecipo'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(
        _testo('Ci sei! Trovi gli altri nella chat dell\'evento.'),
        findsOneWidget,
      );
      expect(a.eventi.partecipanti['e1']!.containsKey(a.io), isTrue);
      expect(chiave('dettaglio_apri_chat'), findsOneWidget);
      await t.pumpAndSettle();
      expect(chiave('elenco_partecipanti'), findsOneWidget);
      expect(chiave('dettaglio_partecipa'), findsNothing);
      await t.tap(chiave('dettaglio_non_vengo'));
      await t.pumpAndSettle();
      expect(_testo('Ti ritiri dall\'evento?'), findsOneWidget);
      await t.tap(chiave('ritiro_conferma'));
      await t.pumpAndSettle();
      expect(a.eventi.partecipanti['e1']!.containsKey(a.io), isFalse);
      expect(chiave('dettaglio_partecipa'), findsOneWidget);
    });

    testWidgets('ultimo posto preso da un altro: messaggio dedicato', (
      t,
    ) async {
      final a = await apri(
        t,
        percorso: '/evento/e1',
        prepara: (a) {
          a.eventi.aggiungi(
            eventoDiProva(
              id: 'e1',
              organizzatore: 'ORG',
              inizio: oraDiProva().add(const Duration(days: 1)),
              max: 2,
            ),
          );
        },
      );
      a.eventi.erroreScrittura = ErroreEventi.completo;
      await t.tap(chiave('dettaglio_partecipa'));
      await t.pumpAndSettle();
      await t.tap(chiave('conferma_partecipo'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(
        _testo('Ci dispiace, l\'ultimo posto è appena stato preso.'),
        findsOneWidget,
      );
    });

    testWidgets('CE19: evento completo, concluso e in corso', (t) async {
      await apri(t, percorso: '/evento/e2');
      expect(chiave('dettaglio_completo'), findsOneWidget);
      expect(_testo('Evento completo'), findsOneWidget);
      expect(chiave('dettaglio_partecipa'), findsNothing);
    });

    testWidgets('CE19: evento iniziato, nessuna partecipazione', (t) async {
      await apri(
        t,
        percorso: '/evento/in',
        prepara: (a) => a.eventi.aggiungi(
          eventoDiProva(
            id: 'in',
            organizzatore: 'ORG',
            inizio: oraDiProva().subtract(const Duration(minutes: 30)),
          ),
        ),
      );
      expect(chiave('dettaglio_in_corso'), findsOneWidget);
      expect(chiave('dettaglio_partecipa'), findsNothing);
      expect(chiave('dettaglio_non_vengo'), findsNothing);
    });

    testWidgets('evento annullato: banner con il motivo', (t) async {
      await apri(
        t,
        percorso: '/evento/an',
        prepara: (a) {
          a.eventi.aggiungi(
            eventoDiProva(
              id: 'an',
              organizzatore: 'ORG',
              inizio: oraDiProva().add(const Duration(days: 2)),
              stato: StatoEvento.annullato,
            ),
          );
        },
      );
      expect(chiave('dettaglio_annullato_banner'), findsOneWidget);
      expect(chiave('dettaglio_annullato'), findsOneWidget);
      expect(chiave('dettaglio_partecipa'), findsNothing);
    });

    testWidgets('organizzatore non disponibile: Partecipa disattivato', (
      t,
    ) async {
      await apri(
        t,
        percorso: '/evento/e1',
        prepara: (a) => a.base.vicini.profili['ORG'] = profiloVicino(
          nome: 'Marco',
          visibile: false,
          completo: false,
        ),
      );
      expect(_testo('Organizzatore non disponibile'), findsOneWidget);
      expect(chiave('dettaglio_partecipa_disattivato'), findsOneWidget);
    });

    testWidgets('evento inesistente: "non è disponibile"', (t) async {
      await apri(t, percorso: '/evento/nope');
      expect(_testo('Questo evento non è disponibile.'), findsOneWidget);
      await t.tap(chiave('dettaglio_torna'));
      await t.pumpAndSettle();
      expect(chiave('eventi_crea'), findsOneWidget);
    });

    testWidgets('CE27: l\'organizzatore vede Modifica e Annulla, non Segnala', (
      t,
    ) async {
      final a = await apri(
        t,
        percorso: '/evento/mio',
        prepara: (a) => a.eventi.aggiungi(_mio(a)),
      );
      expect(chiave('dettaglio_modifica'), findsOneWidget);
      expect(chiave('dettaglio_annulla'), findsOneWidget);
      expect(chiave('dettaglio_non_vengo'), findsNothing);
      expect(chiave('dettaglio_menu'), findsNothing);
      expect(chiave('dettaglio_apri_chat'), findsOneWidget);
      // Annulla con un motivo.
      await t.tap(chiave('dettaglio_annulla'));
      await t.pumpAndSettle();
      await t.enterText(chiave('annulla_motivo'), 'Maltempo');
      await t.tap(chiave('annulla_conferma'));
      await t.pumpAndSettle();
      expect(a.eventi.eventi['mio']!.stato, StatoEvento.annullato);
      expect(chiave('dettaglio_annullato_banner'), findsOneWidget);
      expect(find.textContaining('Maltempo'), findsOneWidget);
    });

    testWidgets('CE25: la modifica non scende sotto i partecipanti attuali', (
      t,
    ) async {
      await apri(
        t,
        percorso: '/evento/mio/modifica',
        vista: const Vista(altezza: 1600),
        prepara: (a) => a.eventi.aggiungi(
          _mio(a).copia(numeroPartecipanti: 3),
          altri: ['P1', 'ORG'],
        ),
      );
      expect(_testo('Modifica evento'), findsOneWidget);
      expect(
        t.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Partita del sabato',
      );
      _c(t)
          .read(moduloEventoProvider('mio').notifier)
          .aggiorna((b) => b.copia(maxPartecipanti: 3));
      _c(t)
          .read(moduloEventoProvider('mio').notifier)
          .vaiA(PassoEvento.partecipanti);
      await t.pumpAndSettle();
      expect(
        _testo('Ci sono già 3 partecipanti: il minimo è 3.'),
        findsOneWidget,
      );
      expect(t.widget<Widget>(chiave('max_meno')), isNotNull);
      await t.tap(chiave('max_meno'));
      await t.pump();
      expect(_testo('3 papà'), findsOneWidget);
    });

    testWidgets('segnala evento: invia e propone il blocco', (t) async {
      final a = await apri(t, percorso: '/evento/e1');
      await t.tap(chiave('dettaglio_menu'));
      await t.pumpAndSettle();
      await t.tap(chiave('menu_segnala_evento'));
      await t.pumpAndSettle();
      expect(_testo('Perché vuoi segnalare questo evento?'), findsOneWidget);
      expect(find.textContaining('luogo non è pubblico'), findsOneWidget);
      await t.tap(chiave('segnala_motivo_luogoNonPubblico'));
      await t.pump();
      await t.tap(chiave('segnala_invia'));
      await t.pumpAndSettle();
      expect(a.eventi.segnalazioni.length, 1);
      expect(find.textContaining('Vuoi anche bloccare'), findsOneWidget);
      await t.tap(chiave('segnala_evento_non_ora'));
      await t.pumpAndSettle();
    });

    testWidgets('360 dp, testo 200% e tema scuro senza overflow', (t) async {
      await apri(
        t,
        percorso: '/evento/e1',
        vista: const Vista(testo: 2.0, scuro: true),
      );
      expect(eccezioneTester(t), isNull);
      await t.drag(chiave('dettaglio_lista'), const Offset(0, -800));
      await t.pumpAndSettle();
      expect(eccezioneTester(t), isNull);
    });
  });

  group('Chat dell\'evento e Messaggi', () {
    void chatDi(AmbienteEventi a, {bool io = true}) {
      a.eventi.aggiungi(
        eventoDiProva(
          id: 'ch',
          organizzatore: 'ORG',
          inizio: oraDiProva().add(const Duration(days: 1)),
          titolo: 'Merenda al parco',
        ),
        altri: [if (io) a.io, 'P1'],
      );
      a.f.chat.chat['evento_ch'] = Chat(
        id: 'evento_ch',
        tipo: TipoChat.evento,
        membri: const [],
        creataIl: oraDiProva(),
        evento: 'ch',
      );
    }

    testWidgets('CE21: nome dell\'autore sopra le bolle e titolo in testata', (
      t,
    ) async {
      await apri(
        t,
        percorso: '/chat/evento_ch',
        prepara: (a) {
          chatDi(a);
          a.f.chat.riceviMessaggio('evento_ch', 'ORG', 'Ciao a tutti');
          a.f.chat.riceviMessaggio('evento_ch', 'P1', 'Io porto la palla');
        },
      );
      expect(_testo('Merenda al parco'), findsOneWidget);
      expect(_testo('Marco'), findsOneWidget);
      expect(_testo('Luca'), findsOneWidget);
      expect(_testo('Ciao a tutti'), findsOneWidget);
      // Tocco sull'intestazione -> dettaglio dell'evento.
      await t.tap(chiave('chat_intestazione'));
      await t.pumpAndSettle();
      expect(chiave('dettaglio_lista'), findsOneWidget);
    });

    testWidgets('chat chiusa (evento annullato): "La chat è chiusa."', (
      t,
    ) async {
      await apri(
        t,
        percorso: '/chat/evento_ch',
        prepara: (a) {
          chatDi(a);
          a.eventi.eventi['ch'] = a.eventi.eventi['ch']!.copia(
            stato: StatoEvento.annullato,
          );
        },
      );
      expect(chiave('chat_chiusa'), findsOneWidget);
      expect(_testo('La chat è chiusa.'), findsOneWidget);
    });

    testWidgets('chi non partecipa: "Non partecipi più a questo evento."', (
      t,
    ) async {
      await apri(
        t,
        percorso: '/chat/evento_ch',
        prepara: (a) => chatDi(a, io: false),
      );
      expect(_testo('Non partecipi più a questo evento.'), findsOneWidget);
    });

    testWidgets('CE21: in Messaggi la riga con il pallino', (t) async {
      await apri(
        t,
        percorso: '/messaggi',
        prepara: (a) {
          chatDi(a);
          a.eventi.riepiloghi[a.io]!['ch'] = oraDiProva().subtract(
            const Duration(hours: 1),
          );
          a.f.chat.riceviMessaggio('evento_ch', 'ORG', 'Ciao a tutti');
        },
      );
      expect(chiave('conversazione_evento_ch'), findsOneWidget);
      expect(_testo('Merenda al parco'), findsOneWidget);
      expect(chiave('pallino_evento_ch'), findsOneWidget);
      await t.tap(chiave('conversazione_evento_ch'));
      await t.pumpAndSettle();
      expect(_testo('Ciao a tutti'), findsOneWidget);
    });
  });
}

/// Eccezione di layout catturata dal tester, se c'è.
Object? eccezioneTester(WidgetTester t) => t.takeException();
