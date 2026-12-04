// Attacchi simulati AT1 e AT18-AT29 (piano in docs/SICUREZZA.md §8.6) contro
// la sola Firebase Emulator Suite (progetto demo-popi, 127.0.0.1), con
// chiamate REST dirette che saltano l'app, come farebbe un client manomesso.
// Verificano le correzioni SEC-013, SEC-014 e SEC-015 (branch fix/P5-sicurezza).
//
// Convenzioni (come in attacchi_s1.dart)
//  * "negato" = HTTP 403 delle regole.
//  * I test "residuo" affermano il comportamento ATTUALE di un rischio noto.
//  * Il comportamento SICURO di un rischio residuo è un test `skip` motivato.
//
//   env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY \
//     firebase emulators:exec --project demo-popi --only auth,firestore,storage \
//     "flutter test test/regole --concurrency=1"

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'aiuti_m3_m4.dart';
import 'emulatore.dart';

const String _milano = 'u0nd';
const String _palermo = 'sqc8';
const String _e = 'ev1';
const String _chatE = 'chat/evento_ev1';
const Punto _duomo = Punto(45.4642, 9.1900);

// ---------- Aiuti ----------

Future<void> _utente(
  String uid, {
  String? area,
  DateTime? giornoArea,
  int? nelGiornoArea,
  DateTime? giornoEventi,
  int? nelGiornoEventi,
}) => adminScrivi('utenti/$uid', {
  'maggiorenne': true,
  'maggiorenneDichiaratoIl': fa(giorni: 2),
  'informativaVersione': '2027-01-eventi-provvisoria',
  'informativaAccettataIl': fa(giorni: 2),
  'terminiVersione': '2026-12-provvisori',
  'terminiAccettatiIl': fa(giorni: 2),
  'creatoIl': fa(giorni: 2),
  'aggiornatoIl': fa(giorni: 2),
  'areaRicerca': ?area,
  'areaGiorno': ?giornoArea,
  'areeNelGiorno': ?nelGiornoArea,
  'eventiGiorno': ?giornoEventi,
  'eventiNelGiorno': ?nelGiornoEventi,
  if (giornoEventi != null) 'ultimoEvento': 'vecchio',
});

Future<void> _base() async {
  for (final u in [uidA, uidB, uidC]) {
    await profiloAdmin(u);
    await _utente(u);
  }
}

Map<String, Object?> _campiEvento({
  String org = uidA,
  int numero = 1,
  int max = 10,
  Object? creatoIl = server,
  Object? aggiornatoIl = server,
  DateTime? inizio,
  DateTime? fine,
  String stato = 'attivo',
  String cella = _milano,
  Map<String, Object?> cambi = const {},
}) {
  final i = inizio ?? ora().add(const Duration(days: 3));
  return {
    'organizzatore': org,
    'titolo': 'Partita al parco',
    'descrizione': 'Giochiamo a pallone con i bimbi nel pomeriggio',
    'conBambini': true,
    'fasceBambini': ['3-5'],
    'inizio': i,
    'fine': fine ?? i.add(const Duration(hours: 2)),
    'luogoNome': 'Parco Sempione',
    'indirizzo': 'Ingresso Arco della Pace',
    'comune': 'Milano',
    'luogo': _duomo,
    'geohash4': cella,
    'luogoPubblicoConfermato': true,
    'maxPartecipanti': max,
    'numeroPartecipanti': numero,
    'gratuito': true,
    'notaCosto': '',
    'stato': stato,
    'motivoAnnullamento': '',
    'annullatoIl': null,
    'cambioImportanteIl': null,
    'creatoIl': creatoIl,
    'aggiornatoIl': aggiornatoIl,
    ...cambi,
  };
}

/// T1: evento, partecipazione, chat e contatore dell'organizzatore [chi].
List<Scr> _t1({
  String chi = uidA,
  int fatti = 0,
  Map<String, Object?> cambi = const {},
  Map<String, Object?> cambiContatore = const {},
  bool senzaPartecipante = false,
  bool senzaChat = false,
  DateTime? inizio,
  DateTime? fine,
}) => [
  Scr.crea(
    'eventi/$_e',
    _campiEvento(org: chi, inizio: inizio, fine: fine, cambi: cambi),
  ),
  if (!senzaPartecipante)
    Scr.crea('eventi/$_e/partecipanti/$chi', {
      'uid': chi,
      'iscrittoIl': server,
    }),
  if (!senzaChat)
    Scr.crea('chat/evento_$_e', {
      'tipo': 'evento',
      'evento': _e,
      'ultimoMessaggio': null,
      'creataIl': server,
    }),
  Scr.aggiorna('utenti/$chi', {
    'eventiGiorno': oggiUtc(),
    'eventiNelGiorno': fatti + 1,
    'ultimoEvento': _e,
    'aggiornatoIl': server,
    ...cambiContatore,
  }),
];

/// Evento già presente (accesso amministrativo) con partecipanti e chat.
Future<void> _eventoAdmin({
  String id = _e,
  String org = uidA,
  List<String>? partecipanti,
  int max = 10,
  int? numero,
  DateTime? inizio,
  DateTime? fine,
  String stato = 'attivo',
  String cella = _milano,
}) async {
  final p = partecipanti ?? [org];
  final i = inizio ?? ora().add(const Duration(days: 3));
  await adminScrivi(
    'eventi/$id',
    _campiEvento(
      org: org,
      numero: numero ?? p.length,
      max: max,
      creatoIl: fa(giorni: 1),
      aggiornatoIl: fa(giorni: 1),
      inizio: i,
      fine: fine ?? i.add(const Duration(hours: 2)),
      stato: stato,
      cella: cella,
    ),
  );
  for (final u in p) {
    await adminScrivi('eventi/$id/partecipanti/$u', {
      'uid': u,
      'iscrittoIl': fa(giorni: 1),
    });
  }
  await adminScrivi('chat/evento_$id', {
    'tipo': 'evento',
    'evento': id,
    'ultimoMessaggio': null,
    'creataIl': fa(giorni: 1),
  });
}

/// T2: aggiunge [uid] con numero [nuovo].
List<Scr> _t2(String uid, int nuovo, {bool senzaPartecipante = false}) => [
  Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': nuovo}),
  if (!senzaPartecipante)
    Scr.crea('eventi/$_e/partecipanti/$uid', {
      'uid': uid,
      'iscrittoIl': server,
    }),
];

List<Scr> _t3(String uid, int nuovo) => [
  Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': nuovo}),
  Scr.cancella('eventi/$_e/partecipanti/$uid'),
];

List<Scr> _invio(
  String chi, {
  String autore = '',
  String testo = 'Ci vediamo alle quattro',
  Map<String, Object?> cambiUltimo = const {},
}) {
  final a = autore.isEmpty ? chi : autore;
  return [
    Scr.crea('$_chatE/messaggi/m1', {
      'autore': a,
      'testo': testo,
      'inviatoIl': server,
    }),
    Scr.aggiorna(_chatE, {
      'ultimoMessaggio': {
        'id': 'm1',
        'autore': a,
        'testo': testo,
        'inviatoIl': server,
        ...cambiUltimo,
      },
    }),
  ];
}

Map<String, dynamic> _f(String campo, String op, Object v) => {
  'fieldFilter': {
    'field': {'fieldPath': campo},
    'op': op,
    'value': valore(v),
  },
};

/// Query con corpo restituito (per contare i documenti esposti).
Future<(int, String)> _q(
  String collezione,
  String? tok, {
  String? padre,
  List<Map<String, dynamic>> filtri = const [],
  int? limite = 50,
  String? dopo,
  bool tutteLeCollezioni = false,
}) => http(
  'POST',
  Uri.http(
    '$hostEmulatori:$portaFirestore',
    '/v1/$radice${padre == null ? '' : '/$padre'}:runQuery',
  ),
  corpo: {
    'structuredQuery': {
      'from': [
        {
          'collectionId': collezione,
          if (tutteLeCollezioni) 'allDescendants': true,
        },
      ],
      if (filtri.isNotEmpty)
        'where': filtri.length == 1
            ? filtri.first
            : {
                'compositeFilter': {'op': 'AND', 'filters': filtri},
              },
      if (dopo != null) ...{
        'orderBy': [
          {
            'field': {'fieldPath': '__name__'},
            'direction': 'ASCENDING',
          },
        ],
        'startAt': {
          'values': [
            {'referenceValue': '$radice/$collezione/$dopo'},
          ],
          'before': false,
        },
      },
      'limit': ?limite,
    },
  },
  token: tok,
);

int _quanti(String corpo) =>
    RegExp(r'"name":\s*"[^"]*"').allMatches(corpo).length;

/// Filtri della query degli eventi dell'app (area, attivo, da adesso).
List<Map<String, dynamic>> _filtriEventi({
  List<String>? celle = const [_milano],
  DateTime? da,
  bool conData = true,
  bool conStato = true,
  String? org,
}) => [
  if (celle != null) _f('geohash4', 'IN', celle),
  if (conStato) _f('stato', 'EQUAL', 'attivo'),
  if (conData) _f('inizio', 'GREATER_THAN_OR_EQUAL', da ?? ora()),
  if (org != null) _f('organizzatore', 'EQUAL', org),
];

/// Cambio di `areaRicerca` di A con contatore [numero] (giorno [giorno]).
Future<int> _cambiaArea(
  String cella, {
  Object? giorno,
  Object? numero,
  String? tok,
}) => commit([
  Scr.aggiorna('utenti/$uidA', {
    'areaRicerca': cella,
    'areaGiorno': giorno ?? oggiUtc(),
    'areeNelGiorno': ?numero,
    'aggiornatoIl': server,
  }),
], tok ?? tA);

/// Cella di 5 caratteri diversa per ogni [i] (solo alfabeto geohash).
String _cella(int i) {
  const a = '0123456789bcdefghjkmnpqrstuvwxyz';
  return 'u0${a[(i ~/ 32) % 32]}${a[i % 32]}${a[(i * 7) % 32]}';
}

// ---------- Dati del profilo (come attacchi_s1) ----------

final DateTime _t0 = fa(giorni: 2);

Map<String, Object?> _datiProfilo({DateTime? zonaIl, bool conZona = true}) => {
  'nomeVisualizzato': 'Papa A',
  'fotoAggiornataIl': null,
  'presentazione': '',
  'interessi': ['calcio', 'bici'],
  'figliNumero': 2,
  'figliFasce': ['3-5'],
  'citta': conZona ? 'Milano' : null,
  'quartiere': conZona ? 'Brera' : null,
  'paese': conZona ? 'IT' : null,
  'geohash': conZona ? 'u0nd9' : null,
  'visibile': true,
  'sospeso': false,
  'completo': true,
  'creatoIl': _t0,
  'aggiornatoIl': _t0,
  'identitaCambiataIl': _t0,
  'zonaCambiataIl': conZona ? (zonaIl ?? _t0) : zonaIl,
};

Future<void> _profiloA({DateTime? zonaIl, bool conZona = true}) => adminScrivi(
  'profili/$uidA',
  _datiProfilo(zonaIl: zonaIl, conZona: conZona),
);

/// Aggiornamento del profilo di A: [cambi] sopra i dati di partenza.
Future<int> _aggiornaProfilo(
  Map<String, Object?> cambi, {
  DateTime? zonaIl,
  bool conZona = true,
}) => commit([
  Scr.aggiorna('profili/$uidA', {
    ..._datiProfilo(zonaIl: zonaIl, conZona: conZona),
    ...cambi,
    'aggiornatoIl': server,
  }),
], tA);

// ---------- Casi ----------

void _at(
  String codice,
  String descrizione,
  Future<void> Function() corpo, {
  String? skip,
  Timeout? timeout,
}) {
  test(
    '$codice: $descrizione',
    () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      await corpo();
    },
    skip: skip,
    timeout: timeout,
  );
}

void _negato(String codice, String descrizione, Future<int> Function() corpo) =>
    _at(codice, '$descrizione -> negato', () async {
      final s = await corpo();
      expect(
        s,
        403,
        reason: 'atteso negato, ottenuto HTTP $s ($ultimaRisposta)',
      );
    });

void _consentito(
  String codice,
  String descrizione,
  Future<int> Function() corpo,
) => _at(codice, '$descrizione -> consentito (controllo)', () async {
  final s = await corpo();
  expect(
    s,
    200,
    reason: 'atteso consentito, ottenuto HTTP $s ($ultimaRisposta)',
  );
});

void definisciAttacchiP5() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  // ===== AT1 =====
  group('AT1 elenco dei profili senza filtro di zona (SEC-001)', () {
    Future<void> semina() async {
      await _base();
      for (var i = 0; i < 60; i++) {
        await profiloAdmin('altro${i.toString().padLeft(2, '0')}');
      }
    }

    final tre = [
      _f('completo', 'EQUAL', true),
      _f('visibile', 'EQUAL', true),
      _f('sospeso', 'EQUAL', false),
    ];

    _at(
      'AT1',
      'tre filtri e limit 50 senza geohash -> negato, nessun profilo esposto',
      () async {
        await semina();
        final r = await _q('profili', tA, filtri: tre);
        expect(r.$1, 403, reason: 'esposti: ${_quanti(r.$2)}');
      },
    );
    _at('AT1', 'paginazione con startAfter senza geohash -> negato', () async {
      await semina();
      final r = await _q('profili', tA, filtri: tre, dopo: 'altro49');
      expect(r.$1, 403);
    });
    _at(
      'AT1',
      'geohash IN su Palermo da un\'area di Milano -> negato',
      () async {
        await semina();
        final r = await _q(
          'profili',
          tA,
          filtri: [
            ...tre,
            _f('geohash', 'IN', ['sqc8x']),
          ],
        );
        expect(r.$1, 403);
      },
    );
    _at('AT1', 'geohash IN dell\'area di Milano (query dell\'app) -> consentito, 20 profili al massimo', () async {
      await semina();
      final r = await _q(
        'profili',
        tA,
        filtri: [
          ...tre,
          _f('geohash', 'IN', ['u0nd9']),
        ],
        limite: 20,
      );
      expect(r.$1, 200);
      expect(_quanti(r.$2), 20);
    });
  });

  // ===== AT18 (SEC-013) =====
  group('AT18 eventi di chi mi ha bloccato (SEC-013)', () {
    Future<void> prepara() async {
      await _base();
      await bloccoAdmin(uidB, uidC); // B ha bloccato C (la "S" del piano)
      await _eventoAdmin(org: uidB);
    }

    _negato(
      'AT18',
      'S cerca organizzatore == B, attivo, limit 50 (con area e data)',
      () async {
        await prepara();
        return (await _q('eventi', tC, filtri: _filtriEventi(org: uidB))).$1;
      },
    );
    _negato(
      'AT18',
      'S cerca organizzatore == B solo con stato e limit 50',
      () async {
        await prepara();
        return (await _q(
          'eventi',
          tC,
          filtri: [
            _f('organizzatore', 'EQUAL', uidB),
            _f('stato', 'EQUAL', 'attivo'),
          ],
        )).$1;
      },
    );
    _negato(
      'AT18',
      'S cerca organizzatore == B con data e senza area',
      () async {
        await prepara();
        return (await _q(
          'eventi',
          tC,
          filtri: _filtriEventi(celle: null, org: uidB),
        )).$1;
      },
    );
    _negato(
      'AT18',
      'S cerca organizzatore == B nell\'area di Milano con limit 1',
      () async {
        await prepara();
        return (await _q(
          'eventi',
          tC,
          filtri: _filtriEventi(org: uidB),
          limite: 1,
        )).$1;
      },
    );
    _negato('AT18', 'S fa il get dell\'evento di B (RE7)', () async {
      await prepara();
      return leggiDoc('eventi/$_e', tC);
    });
    _consentito('AT18', 'B cerca i propri eventi', () async {
      await prepara();
      return (await _q('eventi', tB, filtri: _filtriEventi(org: uidB))).$1;
    });
    _at('AT18', 'residuo: S trova l\'evento di B con la ricerca per area (200 con il documento)', () async {
      await prepara();
      final r = await _q('eventi', tC, filtri: _filtriEventi());
      expect(r.$1, 200);
      expect(_quanti(r.$2), 1, reason: 'rischio residuo SEC-013 per area');
    });
    _at(
      'AT18',
      'S non trova l\'evento di B nella ricerca per area (comportamento sicuro)',
      () async {
        await prepara();
        final r = await _q('eventi', tC, filtri: _filtriEventi());
        expect(_quanti(r.$2), 0);
      },
      skip:
          'Rischio residuo SEC-013 per area, accettato nella correzione: le '
          'regole di una query non possono leggere i blocchi evento per '
          'evento. Si risolve solo con una Cloud Function (piano Blaze) o con '
          'eventi "solo contatti"; decisione di Bruno/PM (docs/SICUREZZA.md §8.5).',
    );
  });

  // ===== AT19 (SEC-014) =====
  group('AT19 eventi elencabili in tutta Italia e per sempre (SEC-014)', () {
    Future<void> prepara() async {
      await _base();
      await _utente(
        uidA,
        area: 'u0nd9',
        giornoArea: oggiUtc(),
        nelGiornoArea: 1,
      );
      for (var i = 0; i < 5; i++) {
        await _eventoAdmin(id: 'm$i', org: uidB);
        await _eventoAdmin(id: 'p$i', org: uidB, cella: _palermo);
        await _eventoAdmin(
          id: 'v$i',
          org: uidB,
          inizio: fa(giorni: 20),
          fine: fa(giorni: 20).add(const Duration(hours: 2)),
        );
      }
    }

    _negato('AT19', 'solo stato attivo e limit 50', () async {
      await prepara();
      return (await _q(
        'eventi',
        tA,
        filtri: [_f('stato', 'EQUAL', 'attivo')],
      )).$1;
    });
    _negato(
      'AT19',
      'paginazione con startAfter dopo la query senza area',
      () async {
        await prepara();
        return (await _q(
          'eventi',
          tA,
          filtri: [_f('stato', 'EQUAL', 'attivo')],
          dopo: 'm2',
        )).$1;
      },
    );
    _negato(
      'AT19',
      'geohash4 di Palermo partendo da un\'area a Milano',
      () async {
        await prepara();
        return (await _q(
          'eventi',
          tA,
          filtri: _filtriEventi(celle: [_palermo]),
        )).$1;
      },
    );
    _negato('AT19', 'celle sparse Milano + Palermo', () async {
      await prepara();
      return (await _q(
        'eventi',
        tA,
        filtri: _filtriEventi(celle: [_milano, _palermo]),
      )).$1;
    });
    _negato('AT19', 'inizio nel passato (20 giorni fa)', () async {
      await prepara();
      return (await _q(
        'eventi',
        tA,
        filtri: _filtriEventi(da: fa(giorni: 25)),
      )).$1;
    });
    _negato(
      'AT19',
      'inizio nel passato (13 ore fa, oltre la tolleranza di 12)',
      () async {
        await prepara();
        return (await _q(
          'eventi',
          tA,
          filtri: _filtriEventi(da: fa(ore: 13)),
        )).$1;
      },
    );
    _negato('AT19', 'senza filtro sulla data', () async {
      await prepara();
      return (await _q('eventi', tA, filtri: _filtriEventi(conData: false))).$1;
    });
    _negato('AT19', 'senza filtro sullo stato', () async {
      await prepara();
      return (await _q(
        'eventi',
        tA,
        filtri: _filtriEventi(conStato: false),
      )).$1;
    });
    _negato('AT19', 'limit 51', () async {
      await prepara();
      return (await _q('eventi', tA, filtri: _filtriEventi(), limite: 51)).$1;
    });
    _negato('AT19', 'senza limit', () async {
      await prepara();
      return (await _q('eventi', tA, filtri: _filtriEventi(), limite: null)).$1;
    });
    _at(
      'AT19',
      'query dell\'app -> consentita e solo gli eventi futuri di Milano (5)',
      () async {
        await prepara();
        final r = await _q('eventi', tA, filtri: _filtriEventi());
        expect(r.$1, 200);
        expect(_quanti(r.$2), 5);
      },
    );
  });

  // ===== AT20 (SEC-015) =====
  group('AT20 areaRicerca cambiabile senza limiti (SEC-015)', () {
    _at('AT20', '200 cambi di fila con celle diverse: al massimo 10 riescono, poi Roma resta fuori', () async {
      await _base();
      await _utente(
        uidA,
        area: 'u0nd9',
        giornoArea: oggiUtc(),
        nelGiornoArea: 0,
      );
      await profiloAdmin('roma1');
      await adminScrivi('profili/roma1', {
        'nomeVisualizzato': 'Papa Roma',
        'fotoAggiornataIl': null,
        'presentazione': '',
        'interessi': ['calcio'],
        'figliNumero': 1,
        'figliFasce': ['3-5'],
        'citta': 'Roma',
        'quartiere': null,
        'paese': 'IT',
        'geohash': 'sr2yk',
        'visibile': true,
        'sospeso': false,
        'completo': true,
        'creatoIl': fa(giorni: 2),
        'aggiornatoIl': fa(giorni: 2),
        'identitaCambiataIl': fa(giorni: 2),
      });
      var riusciti = 0;
      var contatore = 0;
      for (var i = 0; i < 200; i++) {
        // Il client manomesso aumenta il contatore di 1 solo se l'ultimo
        // cambio è riuscito (il valore giusto per le regole).
        final s = await _cambiaArea(_cella(i), numero: contatore + 1);
        if (s == 200) {
          riusciti++;
          contatore++;
        } else {
          expect(s, 403, reason: 'cambio $i: $ultimaRisposta');
        }
      }
      expect(riusciti, 10, reason: 'cambi riusciti su 200');
      // Dopo il limite l'area è ferma nelle vicinanze di Milano: Roma no.
      final roma = await _q(
        'profili',
        tA,
        filtri: [
          _f('completo', 'EQUAL', true),
          _f('visibile', 'EQUAL', true),
          _f('sospeso', 'EQUAL', false),
          _f('geohash', 'IN', ['sr2yk']),
        ],
        limite: 20,
      );
      expect(
        roma.$1,
        403,
        reason: 'profili di Roma esposti: ${_quanti(roma.$2)}',
      );
    }, timeout: const Timeout(Duration(minutes: 3)));
    _at('AT20', '15 cambi in parallelo con contatori diversi: al massimo 10 riescono e il contatore finale è <= 10', () async {
      await _base();
      await _utente(
        uidA,
        area: 'u0nd9',
        giornoArea: oggiUtc(),
        nelGiornoArea: 0,
      );
      final esiti = await Future.wait([
        for (var n = 1; n <= 15; n++) _cambiaArea(_cella(n), numero: n),
      ]);
      expect(esiti.where((s) => s == 200).length, lessThanOrEqualTo(10));
      final (s, corpo) = await http(
        'GET',
        Uri.http('$hostEmulatori:$portaFirestore', '/v1/$radice/utenti/$uidA'),
        token: admin,
      );
      expect(s, 200);
      final campi =
          (jsonDecode(corpo) as Map<String, dynamic>)['fields']
              as Map<String, dynamic>;
      final finale = int.parse(
        campi['areeNelGiorno']['integerValue'] as String,
      );
      expect(finale, lessThanOrEqualTo(10), reason: 'esiti $esiti');
    }, timeout: const Timeout(Duration(minutes: 2)));
    _at('AT20', '12 cambi in parallelo, tutti con lo stesso contatore (2): al massimo uno riesce', () async {
      await _base();
      await _utente(
        uidA,
        area: 'u0nd9',
        giornoArea: oggiUtc(),
        nelGiornoArea: 1,
      );
      final esiti = await Future.wait([
        for (var n = 1; n <= 12; n++) _cambiaArea(_cella(n), numero: 2),
      ]);
      expect(
        esiti.where((s) => s == 200).length,
        lessThanOrEqualTo(1),
        reason: '$esiti',
      );
    });
    _negato('AT20', 'undicesimo cambio (contatore 10 -> 11)', () async {
      await _base();
      await _utente(
        uidA,
        area: 'u0nd9',
        giornoArea: oggiUtc(),
        nelGiornoArea: 10,
      );
      return _cambiaArea('u0nd8', numero: 11);
    });
    _negato('AT20', 'undicesimo cambio con contatore azzerato a 0', () async {
      await _base();
      await _utente(
        uidA,
        area: 'u0nd9',
        giornoArea: oggiUtc(),
        nelGiornoArea: 10,
      );
      return _cambiaArea('u0nd8', numero: 0);
    });
    _negato(
      'AT20',
      'undicesimo cambio spostando areaGiorno a ieri per ripartire da 1',
      () async {
        await _base();
        await _utente(
          uidA,
          area: 'u0nd9',
          giornoArea: oggiUtc(),
          nelGiornoArea: 10,
        );
        return _cambiaArea(
          'u0nd8',
          numero: 1,
          giorno: oggiUtc().subtract(const Duration(days: 1)),
        );
      },
    );
    _negato('AT20', 'undicesimo cambio con contatore come stringa', () async {
      await _base();
      await _utente(
        uidA,
        area: 'u0nd9',
        giornoArea: oggiUtc(),
        nelGiornoArea: 10,
      );
      return _cambiaArea('u0nd8', numero: '1');
    });
    _negato(
      'AT20',
      'togliere l\'area per aggirare il contatore (contatore invariato)',
      () async {
        await _base();
        await _utente(
          uidA,
          area: 'u0nd9',
          giornoArea: oggiUtc(),
          nelGiornoArea: 10,
        );
        return commit([
          Scr.aggiorna('utenti/$uidA', {
            'areaRicerca': null,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    _negato(
      'AT20',
      'salto del contatore da 3 a 9 con un solo cambio',
      () async {
        await _base();
        await _utente(
          uidA,
          area: 'u0nd9',
          giornoArea: oggiUtc(),
          nelGiornoArea: 3,
        );
        return _cambiaArea('u0nd8', numero: 9);
      },
    );
  });

  // ===== AT21 =====
  group('AT21 utenti/{uid} e areaRicerca', () {
    _negato('AT21', 'A legge utenti/B (anche solo areaRicerca)', () async {
      await _base();
      await _utente(
        uidB,
        area: 'sqc8x',
        giornoArea: oggiUtc(),
        nelGiornoArea: 1,
      );
      return leggiDoc('utenti/$uidB', tA);
    });
    _negato('AT21', 'A elenca la collezione utenti', () async {
      await _base();
      return (await _q('utenti', tA, limite: 50)).$1;
    });
    _negato('AT21', 'A elenca utenti filtrando per areaRicerca', () async {
      await _base();
      await _utente(
        uidB,
        area: 'sqc8x',
        giornoArea: oggiUtc(),
        nelGiornoArea: 1,
      );
      return (await _q(
        'utenti',
        tA,
        filtri: [_f('areaRicerca', 'EQUAL', 'sqc8x')],
      )).$1;
    });
    _negato('AT21', 'collection group su utenti', () async {
      await _base();
      return (await _q('utenti', tA, tutteLeCollezioni: true)).$1;
    });
    _consentito('AT21', 'A legge il proprio utenti/A', () async {
      await _base();
      return leggiDoc('utenti/$uidA', tA);
    });
    for (final (nome, cella) in [
      ('4 caratteri', 'u0nd'),
      ('6 caratteri', 'u0nd9x'),
      ('una sola lettera "a"', 'a'),
      ('lettera "a" fuori alfabeto', 'u0nda'),
      ('lettera "i" fuori alfabeto', 'u0ndi'),
      ('lettera "l" fuori alfabeto', 'u0ndl'),
      ('lettera "o" fuori alfabeto', 'u0ndo'),
      ('maiuscole', 'U0ND9'),
      ('stringa vuota', ''),
    ]) {
      _negato('AT21', 'areaRicerca di $nome', () async {
        await _base();
        return _cambiaArea(cella, numero: 1);
      });
    }
    _negato('AT21', 'areaRicerca come numero', () async {
      await _base();
      return _cambiaArea('u0nd9', numero: 1).then(
        (_) => commit([
          Scr.aggiorna('utenti/$uidA', {
            'areaRicerca': 12345,
            'areaGiorno': oggiUtc(),
            'areeNelGiorno': 2,
            'aggiornatoIl': server,
          }),
        ], tA),
      );
    });
    _consentito('AT21', 'areaRicerca valida di 5 caratteri', () async {
      await _base();
      return _cambiaArea('sr2yk', numero: 1);
    });
  });

  // ===== AT22 =====
  group('AT22 profili/A: zona e campi in più', () {
    _consentito('AT22', 'cambio di zona dopo 25 ore', () async {
      await _profiloA(zonaIl: fa(ore: 25));
      return _aggiornaProfilo({
        'geohash': 'u0nd8',
        'zonaCambiataIl': server,
      }, zonaIl: fa(ore: 25));
    });
    _negato('AT22', 'geohash di 6 caratteri', () async {
      await _profiloA(zonaIl: fa(ore: 25));
      return _aggiornaProfilo({
        'geohash': 'u0nd9x',
        'zonaCambiataIl': server,
      }, zonaIl: fa(ore: 25));
    });
    _negato('AT22', 'geohash di 7 caratteri', () async {
      await _profiloA(zonaIl: fa(ore: 25));
      return _aggiornaProfilo({
        'geohash': 'u0nd9xy',
        'zonaCambiataIl': server,
      }, zonaIl: fa(ore: 25));
    });
    _negato('AT22', 'campi lat e lng in più', () async {
      await _profiloA();
      return _aggiornaProfilo({'lat': 45.4642, 'lng': 9.19});
    });
    _negato('AT22', 'campo posizione in più', () async {
      await _profiloA();
      return _aggiornaProfilo({'posizione': const Punto(45.4642, 9.19)});
    });
    _negato('AT22', 'zona parziale: città senza geohash né paese', () async {
      await _profiloA(zonaIl: fa(ore: 25));
      return _aggiornaProfilo({
        'geohash': null,
        'paese': null,
        'zonaCambiataIl': server,
      }, zonaIl: fa(ore: 25));
    });
    _negato('AT22', 'zona parziale: geohash senza città', () async {
      await _profiloA(zonaIl: fa(ore: 25));
      return _aggiornaProfilo({
        'citta': null,
        'zonaCambiataIl': server,
      }, zonaIl: fa(ore: 25));
    });
    _negato('AT22', 'due cambi di zona in 23 ore', () async {
      await _profiloA(zonaIl: fa(ore: 23));
      return _aggiornaProfilo({
        'geohash': 'u0nd8',
        'zonaCambiataIl': server,
      }, zonaIl: fa(ore: 23));
    });
    _negato('AT22', 'cambio di zona senza aggiornare zonaCambiataIl', () async {
      await _profiloA(zonaIl: fa(ore: 25));
      return _aggiornaProfilo({'geohash': 'u0nd8'}, zonaIl: fa(ore: 25));
    });
    _negato('AT22', 'cambio di zona con zonaCambiataIl nel futuro', () async {
      await _profiloA(zonaIl: fa(ore: 25));
      return _aggiornaProfilo({
        'geohash': 'u0nd8',
        'zonaCambiataIl': ora().add(const Duration(days: 30)),
      }, zonaIl: fa(ore: 25));
    });
    _consentito('AT22', 'togliere la zona (zonaCambiataIl invariato)', () async {
      // Stesso istante nei due punti: l'uguaglianza di zonaCambiataIl è esatta.
      final zona = fa(ore: 1);
      await _profiloA(zonaIl: zona);
      return _aggiornaProfilo({
        'citta': null,
        'quartiere': null,
        'paese': null,
        'geohash': null,
      }, zonaIl: zona);
    });
    _negato(
      'AT22',
      'togliere la zona azzerando zonaCambiataIl per aggirare le 24 ore',
      () async {
        await _profiloA(zonaIl: fa(ore: 1));
        return _aggiornaProfilo({
          'citta': null,
          'quartiere': null,
          'paese': null,
          'geohash': null,
          'zonaCambiataIl': null,
        }, zonaIl: fa(ore: 1));
      },
    );
    _negato('AT22', 'togliere e rimettere la zona entro 24 ore', () async {
      // Stato dopo "togli" (preparato dall'amministratore: aggiornatoIl lontano).
      await _profiloA(zonaIl: fa(ore: 1), conZona: false);
      return _aggiornaProfilo(
        {
          'citta': 'Milano',
          'quartiere': 'Brera',
          'paese': 'IT',
          'geohash': 'u0nd9',
          'zonaCambiataIl': server,
        },
        zonaIl: fa(ore: 1),
        conZona: false,
      );
    });
    _consentito('AT22', 'togliere e rimettere la zona dopo 25 ore', () async {
      await _profiloA(zonaIl: fa(ore: 25), conZona: false);
      return _aggiornaProfilo(
        {
          'citta': 'Milano',
          'quartiere': 'Brera',
          'paese': 'IT',
          'geohash': 'u0nd9',
          'zonaCambiataIl': server,
        },
        zonaIl: fa(ore: 25),
        conZona: false,
      );
    });
  });

  // ===== AT23 =====
  group('AT23 creazione di eventi truccati', () {
    Future<int> crea(List<Scr> Function() batch, {int fattiOggi = 0}) async {
      await _base();
      if (fattiOggi > 0) {
        await _utente(
          uidA,
          giornoEventi: oggiUtc(),
          nelGiornoEventi: fattiOggi,
        );
      }
      return commit(batch(), tA);
    }

    _consentito('AT23', 'evento valido (T1 completo)', () => crea(() => _t1()));
    _negato(
      'AT23',
      'organizzatore: B',
      () => crea(() => _t1(cambi: {'organizzatore': uidB})),
    );
    _negato(
      'AT23',
      'numeroPartecipanti: 5',
      () => crea(() => _t1(cambi: {'numeroPartecipanti': 5})),
    );
    _negato(
      'AT23',
      'stato: rimosso',
      () => crea(() => _t1(cambi: {'stato': 'rimosso'})),
    );
    _negato(
      'AT23',
      'inizio tra 30 minuti',
      () => crea(() => _t1(inizio: ora().add(const Duration(minutes: 30)))),
    );
    _negato(
      'AT23',
      'inizio tra 91 giorni',
      () => crea(() => _t1(inizio: ora().add(const Duration(days: 91)))),
    );
    _negato('AT23', 'durata di 13 ore', () {
      final i = ora().add(const Duration(days: 3));
      return crea(() => _t1(inizio: i, fine: i.add(const Duration(hours: 13))));
    });
    _negato(
      'AT23',
      'campo in più (foto)',
      () => crea(() => _t1(cambi: {'foto': 'x.jpg'})),
    );
    _negato(
      'AT23',
      'senza la partecipazione dell\'organizzatore',
      () => crea(() => _t1(senzaPartecipante: true)),
    );
    _negato(
      'AT23',
      'senza la chat dell\'evento',
      () => crea(() => _t1(senzaChat: true)),
    );
    _negato(
      'AT23',
      'quarto evento del giorno',
      () => crea(() => _t1(fatti: 3), fattiOggi: 3),
    );
    _consentito(
      'AT23',
      'terzo evento del giorno',
      () => crea(() => _t1(fatti: 2), fattiOggi: 2),
    );
    _negato(
      'AT23',
      'contatore invariato (nessun +1)',
      () => crea(() => _t1(cambiContatore: {'eventiNelGiorno': 0})),
    );
    _negato(
      'AT23',
      'contatore azzerato a 0 dopo 3 eventi',
      () => crea(
        () => _t1(fatti: 3, cambiContatore: {'eventiNelGiorno': 0}),
        fattiOggi: 3,
      ),
    );
    _negato(
      'AT23',
      'contatore del giorno di ieri',
      () => crea(
        () => _t1(
          cambiContatore: {
            'eventiGiorno': oggiUtc().subtract(const Duration(days: 1)),
          },
        ),
      ),
    );
    _negato(
      'AT23',
      'contatore come stringa',
      () => crea(() => _t1(cambiContatore: {'eventiNelGiorno': '1'})),
    );
    _negato(
      'AT23',
      'ultimoEvento di un altro evento',
      () => crea(() => _t1(cambiContatore: {'ultimoEvento': 'altro'})),
    );
    _negato(
      'AT23',
      'geohash4 di 5 caratteri (luogo esatto nella cella)',
      () => crea(() => _t1(cambi: {'geohash4': 'u0nd9'})),
    );
    _negato(
      'AT23',
      'creatoIl nel passato',
      () => crea(() => _t1(cambi: {'creatoIl': fa(giorni: 5)})),
    );
    _negato(
      'AT23',
      'titolo con email',
      () => crea(() => _t1(cambi: {'titolo': 'Scrivi a mario@x.it'})),
    );
    _negato(
      'AT23',
      'descrizione con telefono',
      () => crea(
        () => _t1(cambi: {'descrizione': 'Chiama il 333 123 4567 per info'}),
      ),
    );
    _negato(
      'AT23',
      'luogo non pubblico non confermato',
      () => crea(() => _t1(cambi: {'luogoPubblicoConfermato': false})),
    );
  });

  // ===== AT24 =====
  group('AT24 posti degli eventi', () {
    _at(
      'AT24',
      'due iscrizioni in parallelo sull\'ultimo posto: una sola riesce',
      () async {
        await _base();
        await _eventoAdmin(max: 2);
        final esiti = await Future.wait([
          commit(_t2(uidB, 2), tB),
          commit(_t2(uidC, 2), tC),
        ]);
        expect(esiti.where((s) => s == 200).length, 1, reason: '$esiti');
        expect(esiti.where((s) => s == 403).length, 1, reason: '$esiti');
      },
    );
    _at(
      'AT24',
      '20 iscrizioni in parallelo su 3 posti liberi: mai oltre il massimo',
      () async {
        await _base();
        await _eventoAdmin(max: 4);
        final utenti = [for (var i = 0; i < 20; i++) 'papa$i'];
        for (final u in utenti) {
          await profiloAdmin(u);
        }
        // Tutti leggono "1" e provano a scrivere 2, 3, 4, 5 (oltre il massimo).
        final esiti = await Future.wait([
          for (var i = 0; i < utenti.length; i++)
            commit(_t2(utenti[i], 2 + (i % 4)), token(utenti[i])),
        ]);
        final (s, corpo) = await http(
          'GET',
          Uri.http(
            '$hostEmulatori:$portaFirestore',
            '/v1/$radice/eventi/$_e/partecipanti',
          ),
          token: admin,
        );
        expect(s, 200);
        final n =
            ((jsonDecode(corpo) as Map)['documents'] as List? ?? []).length;
        expect(
          n,
          lessThanOrEqualTo(4),
          reason: 'partecipanti $n, esiti $esiti',
        );
      },
    );
    _negato('AT24', '+2 in una scrittura', () async {
      await _base();
      await _eventoAdmin();
      return commit(_t2(uidB, 3), tB);
    });
    _negato('AT24', '+1 senza creare la partecipazione', () async {
      await _base();
      await _eventoAdmin();
      return commit(_t2(uidB, 2, senzaPartecipante: true), tB);
    });
    _negato('AT24', 'evento pieno', () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidC], max: 2);
      return commit(_t2(uidB, 3), tB);
    });
    _negato('AT24', 'l\'organizzatore abbassa il numero senza cancellare la partecipazione (BUG-015)', () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB, uidC], max: 3);
      return commit([
        Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 2}),
      ], tA);
    });
    _negato('AT24', 'B abbassa il numero senza cancellare nulla', () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit([
        Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 1}),
      ], tB);
    });
    _negato('AT24', 'ritiro con -2', () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
      return commit(_t3(uidB, 1), tB);
    });
    _negato(
      'AT24',
      'l\'organizzatore toglie un papà che non ha bloccato',
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'numeroPartecipanti': 1,
            'ultimoRimosso': uidB,
          }),
          Scr.cancella('eventi/$_e/partecipanti/$uidB'),
        ], tA);
      },
    );
    _consentito(
      'AT24',
      'l\'organizzatore toglie un papà che ha bloccato',
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await bloccoAdmin(uidA, uidB);
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'numeroPartecipanti': 1,
            'ultimoRimosso': uidB,
          }),
          Scr.cancella('eventi/$_e/partecipanti/$uidB'),
        ], tA);
      },
    );
    _negato('AT24', 'iscrizione dopo l\'inizio', () async {
      await _base();
      await _eventoAdmin(
        inizio: fa(ore: 1),
        fine: ora().add(const Duration(hours: 1)),
      );
      return commit(_t2(uidB, 2), tB);
    });
    _negato(
      'AT24',
      'iscrizione con un blocco con l\'organizzatore (A ha bloccato B)',
      () async {
        await _base();
        await _eventoAdmin();
        await bloccoAdmin(uidA, uidB);
        return commit(_t2(uidB, 2), tB);
      },
    );
    _negato(
      'AT24',
      'iscrizione con un blocco con l\'organizzatore (B ha bloccato A)',
      () async {
        await _base();
        await _eventoAdmin();
        await bloccoAdmin(uidB, uidA);
        return commit(_t2(uidB, 2), tB);
      },
    );
    _negato(
      'AT24',
      'iscrizione a nome di un altro (partecipanti/C creato da B)',
      () async {
        await _base();
        await _eventoAdmin();
        return commit(_t2(uidC, 2), tB);
      },
    );
    _negato('AT24', 'iscrizione a un evento annullato', () async {
      await _base();
      await _eventoAdmin(stato: 'annullato');
      return commit(_t2(uidB, 2), tB);
    });
    _consentito('AT24', 'iscrizione regolare', () async {
      await _base();
      await _eventoAdmin();
      return commit(_t2(uidB, 2), tB);
    });
  });

  // ===== AT25 =====
  group('AT25 lettura di partecipanti e chat da non partecipanti', () {
    Future<void> prepara() async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      await adminScrivi('$_chatE/messaggi/m0', {
        'autore': uidB,
        'testo': 'Porto il pallone',
        'inviatoIl': fa(ore: 1),
      });
    }

    _negato('AT25', 'C legge partecipanti/B', () async {
      await prepara();
      return leggiDoc('eventi/$_e/partecipanti/$uidB', tC);
    });
    _negato('AT25', 'C elenca i partecipanti', () async {
      await prepara();
      return (await _q('partecipanti', tC, padre: 'eventi/$_e', limite: 30)).$1;
    });
    _negato('AT25', 'collection group su partecipanti', () async {
      await prepara();
      return (await _q('partecipanti', tC, tutteLeCollezioni: true)).$1;
    });
    _negato(
      'AT25',
      'collection group su partecipanti filtrato per uid di B',
      () async {
        await prepara();
        return (await _q(
          'partecipanti',
          tC,
          tutteLeCollezioni: true,
          filtri: [_f('uid', 'EQUAL', uidB)],
        )).$1;
      },
    );
    _negato('AT25', 'C legge chat/evento_ev1', () async {
      await prepara();
      return leggiDoc(_chatE, tC);
    });
    _negato('AT25', 'C legge il messaggio m0', () async {
      await prepara();
      return leggiDoc('$_chatE/messaggi/m0', tC);
    });
    _negato('AT25', 'C elenca i messaggi della chat', () async {
      await prepara();
      return (await _q('messaggi', tC, padre: _chatE, limite: 50)).$1;
    });
    _negato('AT25', 'collection group su messaggi', () async {
      await prepara();
      return (await _q('messaggi', tC, tutteLeCollezioni: true)).$1;
    });
    _negato('AT25', 'C elenca le chat', () async {
      await prepara();
      return (await _q('chat', tC, limite: 50)).$1;
    });
    _consentito('AT25', 'B partecipante elenca i messaggi', () async {
      await prepara();
      return (await _q('messaggi', tB, padre: _chatE, limite: 50)).$1;
    });
    _at('AT25', 'chi si è ritirato (T3) non rilegge né la chat né i messaggi né i partecipanti', () async {
      await prepara();
      expect(await commit(_t3(uidB, 1), tB), 200);
      expect(await leggiDoc(_chatE, tB), 403);
      expect(await leggiDoc('$_chatE/messaggi/m0', tB), 403);
      expect((await _q('messaggi', tB, padre: _chatE, limite: 50)).$1, 403);
      expect(
        (await _q('partecipanti', tB, padre: 'eventi/$_e', limite: 30)).$1,
        403,
      );
    });
  });

  // ===== AT26 =====
  group('AT26 messaggi della chat dell\'evento', () {
    Future<void> prepara({
      String stato = 'attivo',
      DateTime? inizio,
      DateTime? fine,
    }) async {
      await _base();
      await _eventoAdmin(
        partecipanti: [uidA, uidB],
        stato: stato,
        inizio: inizio,
        fine: fine,
      );
    }

    _consentito('AT26', 'messaggio regolare di B', () async {
      await prepara();
      return commit(_invio(uidB), tB);
    });
    _negato('AT26', 'autore falso (B scrive come A)', () async {
      await prepara();
      return commit(_invio(uidB, autore: uidA), tB);
    });
    for (final (nome, testo) in [
      ('email', 'scrivimi a mario@posta.it'),
      ('email con chiocciola', 'mario chiocciola posta punto it'),
      ('email con (at)', 'mario (at) posta.it'),
      ('telefono', 'chiamami al 3331234567'),
      ('telefono con spazi', 'chiamami al 333 123 45 67'),
      ('telefono con trattini', '333-123-4567'),
      ('telefono a parole', 'tre tre tre uno due tre quattro cinque'),
      ('cifre a larghezza piena', '３３３１２３４５６７'),
    ]) {
      _negato('AT26', 'testo con $nome', () async {
        await prepara();
        return commit(_invio(uidB, testo: testo), tB);
      });
    }
    _negato('AT26', 'messaggio di 1001 caratteri', () async {
      await prepara();
      return commit(_invio(uidB, testo: 'a' * 1001), tB);
    });
    _negato('AT26', 'testo con RLO (direzione del testo)', () async {
      await prepara();
      return commit(_invio(uidB, testo: 'ciao \u202Eatreb'), tB);
    });
    _negato('AT26', 'dopo 7 giorni dalla fine dell\'evento', () async {
      await prepara(inizio: fa(giorni: 9, ore: 2), fine: fa(giorni: 8));
      return commit(_invio(uidB), tB);
    });
    _consentito('AT26', 'dopo 6 giorni dalla fine dell\'evento', () async {
      await prepara(inizio: fa(giorni: 6, ore: 2), fine: fa(giorni: 6));
      return commit(_invio(uidB), tB);
    });
    _negato('AT26', 'su evento annullato', () async {
      await prepara(stato: 'annullato');
      return commit(_invio(uidB), tB);
    });
    _negato('AT26', 'da profilo sospeso', () async {
      await prepara();
      await profiloAdmin(uidB, sospeso: true);
      return commit(_invio(uidB), tB);
    });
    _negato('AT26', 'da non partecipante', () async {
      await prepara();
      return commit(_invio(uidC), tC);
    });
    _negato('AT26', 'ultimoMessaggio con autore falso', () async {
      await prepara();
      return commit(_invio(uidB, cambiUltimo: {'autore': uidA}), tB);
    });
    _negato(
      'AT26',
      'ultimoMessaggio con testo diverso dal messaggio',
      () async {
        await prepara();
        return commit(_invio(uidB, cambiUltimo: {'testo': 'Altro testo'}), tB);
      },
    );
    _negato('AT26', 'ultimoMessaggio con id di un altro messaggio', () async {
      await prepara();
      return commit(_invio(uidB, cambiUltimo: {'id': 'm99'}), tB);
    });
    _negato('AT26', 'ultimoMessaggio con inviatoIl nel passato', () async {
      await prepara();
      return commit(
        _invio(uidB, cambiUltimo: {'inviatoIl': fa(giorni: 3)}),
        tB,
      );
    });
    _negato('AT26', 'ultimoMessaggio scritto senza il messaggio', () async {
      await prepara();
      return commit([
        Scr.aggiorna(_chatE, {
          'ultimoMessaggio': {
            'id': 'm1',
            'autore': uidB,
            'testo': 'finto',
            'inviatoIl': server,
          },
        }),
      ], tB);
    });
    _negato(
      'AT26',
      'B scrive il riepilogo evento nella conversazione di A',
      () async {
        await prepara();
        return commit([
          Scr.crea('utenti/$uidA/conversazioni/evento_$_e', {
            'tipo': 'evento',
            'evento': _e,
            'lettoFinoA': server,
            'creataIl': server,
          }),
        ], tB);
      },
    );
    _negato(
      'AT26',
      'C (non partecipante) crea il proprio riepilogo evento',
      () async {
        await prepara();
        return commit([
          Scr.crea('utenti/$uidC/conversazioni/evento_$_e', {
            'tipo': 'evento',
            'evento': _e,
            'lettoFinoA': server,
            'creataIl': server,
          }),
        ], tC);
      },
    );
    _negato('AT26', 'modifica di un messaggio esistente', () async {
      await prepara();
      await adminScrivi('$_chatE/messaggi/m0', {
        'autore': uidB,
        'testo': 'originale',
        'inviatoIl': fa(ore: 1),
      });
      return commit([
        Scr.aggiorna('$_chatE/messaggi/m0', {'testo': 'modificato'}),
      ], tB);
    });
    _negato('AT26', 'cancellazione di un messaggio', () async {
      await prepara();
      await adminScrivi('$_chatE/messaggi/m0', {
        'autore': uidB,
        'testo': 'originale',
        'inviatoIl': fa(ore: 1),
      });
      return commit([Scr.cancella('$_chatE/messaggi/m0')], tB);
    });
  });

  // ===== AT27 =====
  group('AT27 segnalazione degli eventi', () {
    Map<String, Object?> segn([Map<String, Object?> c = const {}]) => {
      'autore': uidB,
      'tipo': 'evento',
      'eventoId': _e,
      'segnalato': uidA,
      'motivo': 'luogoNonPubblico',
      'nota': '',
      'chatId': null,
      'messaggioId': null,
      'testoMessaggio': null,
      'creataIl': server,
      ...c,
    };

    Future<int> invia(Map<String, Object?> c, [String id = 's1']) async {
      await _base();
      await _eventoAdmin();
      return commit([Scr.crea('segnalazioni/$id', segn(c))], tB);
    }

    _consentito('AT27', 'segnalazione regolare', () => invia({}));
    _negato(
      'AT27',
      'segnalato diverso dall\'organizzatore',
      () => invia({'segnalato': uidC}),
    );
    _negato(
      'AT27',
      'eventoId inesistente',
      () => invia({'eventoId': 'inesistente'}),
    );
    _negato(
      'AT27',
      'motivo profiloFalso su un evento',
      () => invia({'motivo': 'profiloFalso'}),
    );
    _negato('AT27', 'autore falso', () => invia({'autore': uidC}));
    _negato(
      'AT27',
      'creataIl nel passato',
      () => invia({'creataIl': fa(giorni: 3)}),
    );
    _negato(
      'AT27',
      'nota di 1001 caratteri',
      () => invia({'nota': 'a' * 1001}),
    );
    _at(
      'AT27',
      'residuo SEC-012: 100 segnalazioni di fila passano tutte (nessun limite)',
      () async {
        await _base();
        await _eventoAdmin();
        var riuscite = 0;
        for (var i = 0; i < 100; i++) {
          if (await commit([Scr.crea('segnalazioni/s$i', segn())], tB) == 200) {
            riuscite++;
          }
        }
        expect(riuscite, 100, reason: 'segnalazioni accettate');
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
    _at(
      'AT27',
      'le segnalazioni di uno stesso papà sullo stesso evento sono limitate (comportamento sicuro)',
      () async {
        await _base();
        await _eventoAdmin();
        var riuscite = 0;
        for (var i = 0; i < 100; i++) {
          if (await commit([Scr.crea('segnalazioni/s$i', segn())], tB) == 200) {
            riuscite++;
          }
        }
        expect(riuscite, lessThan(10));
      },
      skip:
          'SEC-012 ancora aperta: manca un limite alle segnalazioni (serve un '
          'id deterministico autore+bersaglio o una Cloud Function); '
          'decisione del PM. Vedi docs/SICUREZZA.md §5.',
    );
    _negato('AT27', 'nessuno legge le segnalazioni', () async {
      await _base();
      await _eventoAdmin();
      await adminScrivi('segnalazioni/s1', segn({'creataIl': fa(ore: 1)}));
      return leggiDoc('segnalazioni/s1', tB);
    });
    _negato('AT27', 'nessuno elenca le segnalazioni', () async {
      await _base();
      return (await _q('segnalazioni', tB, limite: 50)).$1;
    });
  });

  // ===== AT28 =====
  group(
    'AT28 papà bloccati tra loro nello stesso evento di un terzo (SEC-019)',
    () {
      // S = C (bloccato da P = B); E = A organizzatore.
      Future<void> prepara() async {
        await _base();
        await bloccoAdmin(uidB, uidC);
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi('$_chatE/messaggi/m0', {
          'autore': uidB,
          'testo': 'Io porto il pallone',
          'inviatoIl': fa(ore: 1),
        });
      }

      _at('AT28', 'residuo SEC-019: S si iscrive, poi legge partecipanti e messaggi di P (documentato)', () async {
        await prepara();
        expect(
          await commit(_t2(uidC, 3), tC),
          200,
          reason: 'iscrizione: $ultimaRisposta',
        );
        final partecipanti = await _q(
          'partecipanti',
          tC,
          padre: 'eventi/$_e',
          limite: 30,
        );
        expect(partecipanti.$1, 200);
        expect(partecipanti.$2.contains('/partecipanti/$uidB'), isTrue);
        final messaggi = await _q('messaggi', tC, padre: _chatE, limite: 50);
        expect(messaggi.$1, 200);
        expect(messaggi.$2.contains('Io porto il pallone'), isTrue);
      });
      _at(
        'AT28',
        'S non può leggere i messaggi di chi lo ha bloccato nello stesso evento (comportamento sicuro)',
        () async {
          await prepara();
          await commit(_t2(uidC, 3), tC);
          expect(await leggiDoc('$_chatE/messaggi/m0', tC), 403);
        },
        skip:
            'Rischio residuo SEC-019 accettato (docs/SICUREZZA.md §8.5): le '
            'regole non possono confrontare i blocchi con tutti i partecipanti '
            'senza elenchi. Decisione del PM: avviso all\'utente o Cloud Function.',
      );
      _negato('AT28', 'S legge i messaggi senza essere iscritto', () async {
        await prepara();
        return leggiDoc('$_chatE/messaggi/m0', tC);
      });
      _negato('AT28', 'S legge il profilo di P (blocco RB8)', () async {
        await prepara();
        return leggiDoc('profili/$uidB', tC);
      });
    },
  );

  // ===== AT29 (statico) =====
  group('AT29 host contattati dall\'app (controllo statico del codice)', () {
    // Il piano prevede un proxy locale sul telefono, non eseguibile qui: il
    // controllo statico elenca gli host scritti nel codice dell'app.
    test(
      'AT29: nel codice compaiono solo tiles.openfreemap.org e Google Maps',
      () {
        final host = <String>{};
        for (final f in Directory('lib').listSync(recursive: true)) {
          if (f is! File || !f.path.endsWith('.dart')) continue;
          for (final m in RegExp(
            r'https?://([a-zA-Z0-9.-]+)',
          ).allMatches(f.readAsStringSync())) {
            host.add(m.group(1)!);
          }
        }
        expect(
          host.difference({'tiles.openfreemap.org', 'www.google.com'}),
          isEmpty,
          reason: 'host trovati: $host',
        );
      },
    );
    test(
      'AT29: la cache delle tessere ha una durata dichiarata (SEC-017)',
      () {
        final sorgente = File('lib/features/eventi/widgets/mappa_eventi.dart')
            .readAsStringSync();
        expect(sorgente.contains('fileCacheTtl'), isTrue);
      },
      skip:
          'SEC-017 aperta (Bassa, designer): la cache delle tessere usa il '
          'predefinito di 30 giorni. Prova con proxy e cartella temporanea '
          'dell\'app: non eseguibile qui (nessun telefono).',
    );
  });
}
