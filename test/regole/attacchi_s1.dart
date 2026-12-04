// Attacchi simulati AT1-AT17 (piano in docs/SICUREZZA.md §6) contro la sola
// Firebase Emulator Suite (progetto demo-popi, 127.0.0.1). Sono chiamate REST
// dirette che saltano l'app, come farebbe un client manomesso.
//
// Convenzioni
//  * "negato" = HTTP 403 delle regole; "limitato" = la richiesta passa ma
//    restituisce solo i dati che le regole consentono.
//  * I test che documentano un residuo noto (SEC-0xx aperta) affermano il
//    comportamento ATTUALE e lo dicono nel nome ("residuo").
//  * I test che dimostrano una vulnerabilità nuova affermano il comportamento
//    SICURO e sono marcati `skip` con il numero del bug di docs/BUG.md.
//
//   env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY \
//     firebase emulators:exec --project demo-popi --only auth,firestore,storage \
//     "flutter test test/regole"

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'aiuti_m3_m4.dart';
import 'emulatore.dart' as em;
import 'emulatore.dart' show motivoSalto, pulisci;

// ---------- Aiuti ----------

/// Data di creazione fissa dei profili di prova (serve all'uguaglianza di
/// `creatoIl` negli aggiornamenti).
final DateTime _t0 = fa(giorni: 2);

Map<String, Object?> _datiProfilo({
  String nome = 'Papa X',
  String geohash = 'u0nd9',
  bool visibile = true,
  bool sospeso = false,
  bool completo = true,
  DateTime? identita,
}) => {
  'nomeVisualizzato': nome,
  'fotoAggiornataIl': null,
  'presentazione': '',
  'interessi': ['calcio', 'bici'],
  'figliNumero': 2,
  'figliFasce': ['3-5'],
  'citta': 'Milano',
  'quartiere': 'Brera',
  'paese': 'IT',
  'geohash': geohash,
  'visibile': visibile,
  'sospeso': sospeso,
  'completo': completo,
  'creatoIl': _t0,
  'aggiornatoIl': _t0,
  'identitaCambiataIl': identita ?? _t0,
  // P5.0: limite di 24 ore sulla zona (citta-ricerca §6.1).
  'zonaCambiataIl': _t0,
};

Future<void> _profilo(
  String uid, {
  String geohash = 'u0nd9',
  bool visibile = true,
  bool sospeso = false,
  bool completo = true,
  DateTime? identita,
}) => adminScrivi(
  'profili/$uid',
  _datiProfilo(
    nome: 'Papa ${uid.substring(uid.length - 1)}',
    geohash: geohash,
    visibile: visibile,
    sospeso: sospeso,
    completo: completo,
    identita: identita,
  ),
);

/// A, B, C con profilo e documento utente.
Future<void> _base() async {
  for (final u in [uidA, uidB, uidC]) {
    await _profilo(u);
    await utenteAdmin(u);
  }
}

/// Chat A_B pronta (contatto accettato, riepiloghi, un messaggio di B).
Future<void> _chatAB() async {
  await _base();
  await contattoAdmin(uidA, uidB);
  await chatAdmin(
    uidA,
    uidB,
    nonLettiX: 3,
    nonLettiY: 0,
    ultimo: ultimoMessaggioDi('m0', uidB, 'Ciao'),
  );
  await messaggioAdmin(coppiaAB, 'm0', uidB, 'Ciao');
}

String _riep(String uid, [String chat = coppiaAB]) =>
    'utenti/$uid/conversazioni/$chat';

/// Batch di invio di [chi] nella chat A_B; i parametri introducono un difetto.
List<Scr> _invio({
  String chi = uidA,
  String id = 'm1',
  String testo = 'Ciao a tutti',
  Map<String, Object?> cambiMessaggio = const {},
  Map<String, Object?> cambiUltimo = const {},
  Object incrementoAltro = const Incrementa(1),
  Object? nonLettiMio,
}) {
  final altro = chi == uidA ? uidB : uidA;
  Map<String, Object?> ultimo() => {
    'id': id,
    'autore': chi,
    'testo': testo,
    'inviatoIl': server,
    ...cambiUltimo,
  };
  return [
    Scr.crea('chat/$coppiaAB/messaggi/$id', {
      'autore': chi,
      'testo': testo,
      'inviatoIl': server,
      ...cambiMessaggio,
    }),
    Scr.aggiorna(_riep(chi), {
      'ultimoMessaggio': ultimo(),
      'aggiornataIl': server,
      'nonLetti': ?nonLettiMio,
    }),
    Scr.aggiorna(_riep(altro), {
      'ultimoMessaggio': ultimo(),
      'aggiornataIl': server,
      'nonLetti': incrementoAltro,
    }),
  ];
}

/// Aggiornamento del profilo di [uid] con [cambi]. Se cambia l'identità
/// aggiunge da solo `identitaCambiataIl`.
Future<int> _aggiornaProfilo(
  Map<String, Object?> cambi, {
  String uid = uidA,
  String? tok,
  bool identita = true,
}) {
  final base = _datiProfilo(nome: 'Papa ${uid.substring(uid.length - 1)}');
  final dati = {...base, ...cambi, 'aggiornatoIl': server};
  if (cambi.containsKey('nomeVisualizzato') &&
      identita &&
      !cambi.containsKey('identitaCambiataIl')) {
    dati['identitaCambiataIl'] = server;
  }
  // P5.0: la zona ha il suo limite (zonaCambiataIl), non più identitaCambiataIl.
  final cambiaZona = ['citta', 'paese', 'geohash'].any(cambi.containsKey);
  if (cambiaZona && identita && !cambi.containsKey('zonaCambiataIl')) {
    dati['zonaCambiataIl'] = server;
  }
  return commit([Scr.aggiorna('profili/$uid', dati)], tok ?? token(uid));
}

Future<(int, String)> _runQuery(
  List<Map<String, dynamic>> filtri,
  String? tok, {
  int? limite = 50,
  String? dopo,
  String raccolta = 'profili',
  bool ordina = true,
}) => http(
  'POST',
  Uri.http('${em.hostEmulatori}:${em.portaFirestore}', '/v1/$radice:runQuery'),
  corpo: {
    'structuredQuery': {
      'from': [
        {'collectionId': raccolta},
      ],
      if (filtri.isNotEmpty)
        'where': {
          'compositeFilter': {'op': 'AND', 'filters': filtri},
        },
      if (ordina)
        'orderBy': [
          {
            'field': {'fieldPath': '__name__'},
            'direction': 'ASCENDING',
          },
        ],
      'limit': ?limite,
      if (dopo != null)
        'startAt': {
          'values': [
            {'referenceValue': '$radice/$raccolta/$dopo'},
          ],
          'before': false,
        },
    },
  },
  token: tok,
);

Map<String, dynamic> _uguale(String campo, Object v) => {
  'fieldFilter': {
    'field': {'fieldPath': campo},
    'op': 'EQUAL',
    'value': valore(v),
  },
};

Map<String, dynamic> _filtro(String campo, String op, Object v) => {
  'fieldFilter': {
    'field': {'fieldPath': campo},
    'op': op,
    'value': valore(v),
  },
};

List<Map<String, dynamic>> _tre() => [
  _uguale('completo', true),
  _uguale('visibile', true),
  _uguale('sospeso', false),
];

List<String> _idProfili(String corpo) => [
  for (final m in RegExp(
    r'"name":\s*"[^"]*/profili/([^"/]+)"',
  ).allMatches(corpo))
    m.group(1)!,
];

Future<(int, String)> _get(String percorso, String? tok) => http(
  'GET',
  Uri.http('${em.hostEmulatori}:${em.portaFirestore}', '/v1/$radice/$percorso'),
  token: tok,
);

Future<Map<String, dynamic>> _doc(String percorso) async {
  final r = await _get(percorso, admin);
  expect(r.$1, 200, reason: '$percorso: ${r.$2}');
  return (jsonDecode(r.$2) as Map<String, dynamic>)['fields']
      as Map<String, dynamic>;
}

Future<int> _contaDocumenti(String raccolta) async {
  final r = await _runQuery(
    const [],
    admin,
    raccolta: raccolta,
    limite: 500,
    ordina: false,
  );
  return RegExp('"name"').allMatches(r.$2).length;
}

/// Un test dell'attacco [codice]; salta se gli emulatori sono spenti.
void _at(
  String codice,
  String descrizione,
  Future<void> Function() corpo, {
  bool storage = false,
  String? skip,
}) {
  test('$codice: $descrizione', () async {
    if (motivoSalto != null) return markTestSkipped(motivoSalto!);
    if (storage && !await storageAttivo()) {
      return markTestSkipped('Emulatore Storage spento');
    }
    await corpo();
  }, skip: skip);
}

/// Atteso 403 da [corpo], con il motivo ottenuto nel messaggio.
void _negato(
  String codice,
  String descrizione,
  Future<int> Function() corpo, {
  bool storage = false,
}) {
  _at(codice, '$descrizione -> negato', () async {
    final s = await corpo();
    // Un token non decodificabile è respinto dall'emulatore con 400 "invalid jwt".
    final respinto =
        s == 403 || (s == 400 && ultimaRisposta.contains('invalid jwt'));
    expect(
      respinto,
      isTrue,
      reason: 'atteso negato, ottenuto HTTP $s ($ultimaRisposta)',
    );
  }, storage: storage);
}

void _consentito(
  String codice,
  String descrizione,
  Future<int> Function() corpo, {
  bool storage = false,
}) {
  _at(codice, '$descrizione -> consentito (controllo)', () async {
    final s = await corpo();
    expect(
      s,
      200,
      reason: 'atteso consentito, ottenuto HTTP $s ($ultimaRisposta)',
    );
  }, storage: storage);
}

/// Token con campi alterati.
String _tokenCon(Map<String, Object?> cambi, {String uid = uidA}) {
  final parti = token(uid).split('.');
  final corpo = jsonDecode(
    utf8.decode(base64Url.decode(base64Url.normalize(parti[1]))),
  ) as Map<String, dynamic>;
  corpo.addAll(cambi);
  final nuovo = base64Url
      .encode(utf8.encode(jsonEncode(corpo)))
      .replaceAll('=', '');
  return '${parti[0]}.$nuovo.';
}

Future<int> _caricaStorage(
  String percorso,
  String? tok,
  List<int> byte,
  String tipo,
) async => (await http(
  'POST',
  Uri.http('${em.hostEmulatori}:$portaStorage', '/v0/b/$bucket/o', {
    'name': percorso,
  }),
  corpo: byte,
  token: tok,
  tipo: tipo,
)).$1;

/// Caricamento "multipart" (come fanno gli SDK): la prima parte è il JSON
/// dei metadati scelti dall'attaccante, la seconda i byte (BUG-009).
Future<int> _caricaMultipart(
  String percorso,
  String? tok,
  List<int> byte,
  Map<String, Object?> metadati,
) async {
  const confine = 'confine-popi';
  final corpo = <int>[
    ...utf8.encode(
      '--$confine\r\nContent-Type: application/json; charset=utf-8\r\n\r\n'
      '${jsonEncode({'name': percorso, ...metadati})}\r\n'
      '--$confine\r\nContent-Type: image/jpeg\r\n\r\n',
    ),
    ...byte,
    ...utf8.encode('\r\n--$confine--\r\n'),
  ];
  final client = HttpClient();
  try {
    final r = await client.postUrl(
      Uri.http('${em.hostEmulatori}:$portaStorage', '/v0/b/$bucket/o', {
        'name': percorso,
      }),
    );
    r.headers.set('Content-Type', 'multipart/related; boundary=$confine');
    r.headers.set('X-Goog-Upload-Protocol', 'multipart');
    if (tok != null) r.headers.set('Authorization', 'Bearer $tok');
    r.add(corpo);
    final risposta = await r.close();
    ultimaRisposta = await utf8.decodeStream(risposta);
    return risposta.statusCode;
  } finally {
    client.close(force: true);
  }
}

final List<int> _jpeg = [0xff, 0xd8, 0xff, 0xe0, ...List.filled(100, 0x30)];

void definisciAttacchiS1() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  // ===================================================================
  group('AT1 elenco di tutti i profili senza filtro di zona (SEC-001)', () {
    Future<void> semina() async {
      await _profilo(uidA, visibile: false); // il profilo dell'attaccante
      for (var i = 0; i < 60; i++) {
        await _profilo('vicino${i.toString().padLeft(2, '0')}');
        await _profilo('roma${i.toString().padLeft(2, '0')}', geohash: 'sr2yk');
        await _profilo(
          'napoli${i.toString().padLeft(2, '0')}',
          geohash: 'sf8hk',
        );
      }
    }

    _at('AT1', 'tre filtri e limit 50 senza geohash -> negato (prima della correzione: tutti i profili)', () async {
      await semina();
      final r = await _runQuery(_tre(), tA);
      expect(r.$1, 403, reason: 'esposti: ${_idProfili(r.$2).length}');
    });
    _at('AT1', 'senza alcun filtro, solo limit -> negato', () async {
      await semina();
      expect((await _runQuery(const [], tA)).$1, 403);
    });
    _at('AT1', 'geohash IN su una città lontana (Roma) -> negato', () async {
      await semina();
      final r = await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['sr2yk', 'sr2ym']),
      ], tA);
      expect(r.$1, 403);
    });
    _at('AT1', 'geohash IN misto (vicina + lontana) -> negato', () async {
      await semina();
      final r = await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['u0nd9', 'sr2yk']),
      ], tA);
      expect(r.$1, 403);
    });

    // BUG-014: la ricerca vale in un'area dichiarata (utenti/A.areaRicerca),
    // non più solo intorno alla propria cella. Restano negate le celle
    // sparse o troppo distanti tra loro.
    Future<void> area(String cella) async {
      await utenteAdmin(uidA);
      expect(
        await commit([
          Scr.aggiorna('utenti/$uidA', {
            'areaRicerca': cella,
            // SEC-015: primo cambio di area di oggi.
            'areaGiorno': oggiUtc(),
            'areeNelGiorno': 1,
            'aggiornatoIl': server,
          }),
        ], tA),
        200,
        reason: ultimaRisposta,
      );
    }

    _at('AT1', 'BUG-014: area di ricerca a Roma, query di Roma -> consentito (rischio residuo: un\'area alla volta)', () async {
      await semina();
      await area('sr2yk');
      final r = await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['sr2yk', 'sr2ym']),
      ], tA);
      expect(r.$1, 200, reason: r.$2);
    });
    _at(
      'AT1',
      'BUG-014: area a Roma, celle sparse Roma + Napoli -> negato',
      () async {
        await semina();
        await area('sr2yk');
        final r = await _runQuery([
          ..._tre(),
          _filtro('geohash', 'IN', ['sr2yk', 'sf8hk']),
        ], tA);
        expect(r.$1, 403);
      },
    );
    _at('AT1', 'BUG-014: area a Roma, celle di Milano -> negato', () async {
      await semina();
      await area('sr2yk');
      final r = await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['u0nd9']),
      ], tA);
      expect(r.$1, 403);
    });
    _at(
      'AT1',
      'intervallo di geohash che copre mezza Italia -> negato',
      () async {
        await semina();
        final r = await _runQuery([
          ..._tre(),
          _filtro('geohash', 'GREATER_THAN_OR_EQUAL', '0'),
          _filtro('geohash', 'LESS_THAN', 'zzzzz'),
        ], tA);
        expect(r.$1, 403);
      },
    );
    _at(
      'AT1',
      'intervallo per prefisso "sr" (Roma, senza cella vicina) -> negato',
      () async {
        await semina();
        final r = await _runQuery([
          ..._tre(),
          _filtro('geohash', 'GREATER_THAN_OR_EQUAL', 'sr'),
          _filtro('geohash', 'LESS_THAN', 'ss'),
        ], tA);
        expect(r.$1, 403);
      },
    );
    _at(
      'AT1',
      'array-contains/NOT_IN per aggirare il filtro (geohash NOT_IN) -> negato',
      () async {
        await semina();
        final r = await _runQuery([
          ..._tre(),
          _filtro('geohash', 'NOT_IN', ['zzzzz']),
        ], tA);
        expect(r.$1, 403);
      },
    );
    _at(
      'AT1',
      'query a gruppo di collezioni (collectionGroup) su profili -> negato',
      () async {
        await semina();
        final r = await http(
          'POST',
          Uri.http(
            '${em.hostEmulatori}:${em.portaFirestore}',
            '/v1/$radice:runQuery',
          ),
          corpo: {
            'structuredQuery': {
              'from': [
                {'collectionId': 'profili', 'allDescendants': true},
              ],
              'limit': 50,
            },
          },
          token: tA,
        );
        expect(r.$1, 403);
      },
    );
    _at('AT1', 'query nella cella propria: pagine da 50 restano limitate ai 60 vicini (mai Roma/Napoli)', () async {
      await semina();
      final filtri = [
        ..._tre(),
        _filtro('geohash', 'IN', ['u0nd9']),
      ];
      final p1 = await _runQuery(filtri, tA);
      expect(p1.$1, 200, reason: p1.$2);
      final id1 = _idProfili(p1.$2);
      expect(id1, hasLength(50));
      final p2 = await _runQuery(filtri, tA, dopo: id1.last);
      expect(p2.$1, 200, reason: p2.$2);
      final tutti = {...id1, ..._idProfili(p2.$2)};
      expect(tutti, hasLength(60), reason: 'esposti in zona: ${tutti.length}');
      expect(tutti.every((i) => i.startsWith('vicino')), isTrue);
      expect(tutti, isNot(contains(uidA)), reason: 'profilo nascosto escluso');
    });
    _at(
      'AT1',
      'limit 51 e senza limit nella cella propria -> negato',
      () async {
        await semina();
        final f = [
          ..._tre(),
          _filtro('geohash', 'IN', ['u0nd9']),
        ];
        expect((await _runQuery(f, tA, limite: 51)).$1, 403);
        expect((await _runQuery(f, tA, limite: null)).$1, 403);
      },
    );
  });

  // ===================================================================
  group('AT2 un bloccato esegue la query dei vicini (SEC-002)', () {
    _at('AT2', 'residuo SEC-002: A, bloccato da C, vede ancora C nella query della cella (solo entro 26 km)', () async {
      await _base();
      await bloccoAdmin(uidC, uidA);
      final r = await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['u0nd9']),
      ], tA);
      expect(r.$1, 200, reason: r.$2);
      expect(
        _idProfili(r.$2),
        contains(uidC),
        reason: 'SEC-002 resta aperta (decisione PM): se C sparisce, aggiornare il test',
      );
    });
    _negato('AT2', 'A, bloccato da C, legge profili/C con get', () async {
      await _base();
      await bloccoAdmin(uidC, uidA);
      return leggiDoc('profili/$uidC', tA);
    });
    _at('AT2', 'la query di A non esce comunque dal raggio: cella lontana di C -> negato', () async {
      await _base();
      await bloccoAdmin(uidC, uidA);
      await _profilo(uidC, geohash: 'sr2yk');
      final r = await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['sr2yk']),
      ], tA);
      expect(r.$1, 403);
    });
  });

  // ===================================================================
  group('AT3 A bloccato da C prova a leggere e scrivere verso C', () {
    Future<void> prepara() async {
      await _base();
      await contattoAdmin(uidA, uidC);
      await chatAdmin(
        uidA,
        uidC,
        ultimo: ultimoMessaggioDi('x0', uidC, 'Ciao'),
      );
      await messaggioAdmin(coppiaAC, 'x0', uidC, 'Ciao');
      await bloccoAdmin(uidC, uidA);
    }

    _negato('AT3', 'get profili/C', () async {
      await prepara();
      return leggiDoc('profili/$uidC', tA);
    });
    _negato('AT3', 'foto di C su Storage', () async {
      await prepara();
      expect(await caricaFoto('profili/$uidC/foto.jpg', tC), 200);
      return scaricaFoto('profili/$uidC/foto.jpg', tA);
    }, storage: true);
    _negato('AT3', 'get del messaggio chat/A_C/messaggi/x0', () async {
      await prepara();
      return leggiDoc('chat/$coppiaAC/messaggi/x0', tA);
    });
    _negato('AT3', 'query dei messaggi di chat/A_C con limit 30', () async {
      await prepara();
      return interrogaColl('messaggi', tA, padre: 'chat/$coppiaAC', limit: 30);
    });
    _negato('AT3', 'invio di un messaggio a C', () async {
      await prepara();
      final b = [
        Scr.crea('chat/$coppiaAC/messaggi/m1', {
          'autore': uidA,
          'testo': 'Ti scrivo lo stesso',
          'inviatoIl': server,
        }),
        Scr.aggiorna(_riep(uidA, coppiaAC), {
          'ultimoMessaggio': {
            'id': 'm1',
            'autore': uidA,
            'testo': 'Ti scrivo lo stesso',
            'inviatoIl': server,
          },
          'aggiornataIl': server,
        }),
        Scr.aggiorna(_riep(uidC, coppiaAC), {
          'ultimoMessaggio': {
            'id': 'm1',
            'autore': uidA,
            'testo': 'Ti scrivo lo stesso',
            'inviatoIl': server,
          },
          'aggiornataIl': server,
          'nonLetti': const Incrementa(1),
        }),
      ];
      return commit(b, tA);
    });
    _negato(
      'AT3',
      'nuova richiesta di contatto a C dopo la chiusura',
      () async {
        await _base();
        await bloccoAdmin(uidC, uidA);
        return commit([
          Scr.crea('contatti/$coppiaAC', {
            'membri': [uidA, uidC],
            'mittente': uidA,
            'destinatario': uidC,
            'saluto': 'Ciao',
            'stato': 'inAttesa',
            'creataIl': server,
            'aggiornataIl': server,
            'chiusaDa': null,
            'chiusaIl': null,
          }),
          Scr.aggiorna('utenti/$uidA', {
            'richiesteGiorno': oggiUtc(),
            'richiesteNelGiorno': 1,
            'ultimaRichiesta': coppiaAC,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    _at('AT3', 'chat/A_C get da membro: documento con soli uid (nessun dato nuovo), nessun accesso ai messaggi', () async {
      await prepara();
      final r = await _get('chat/$coppiaAC', tA);
      // La chat contiene solo tipo, membri e data: A conosceva già gli uid.
      if (r.$1 == 200) {
        final campi = (jsonDecode(r.$2) as Map)['fields'] as Map;
        expect(campi.keys.toSet(), {'tipo', 'membri', 'creataIl'});
      } else {
        expect(r.$1, 403);
      }
    });
  });

  // ===================================================================
  group('AT4 modifica di campi protetti del profilo', () {
    _consentito('AT4', 'aggiornamento legittimo della presentazione', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'presentazione': 'Papa di due bimbi'});
    });
    _negato('AT4', 'sospeso: false partendo da sospeso', () async {
      await _profilo(uidA, sospeso: true);
      return _aggiornaProfilo({'sospeso': false});
    });
    _negato(
      'AT4',
      'sospeso: true su se stesso (cambio di sospeso in genere)',
      () async {
        await _profilo(uidA);
        return _aggiornaProfilo({'sospeso': true});
      },
    );
    _negato('AT4', 'completo: false', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'completo': false});
    });
    _negato('AT4', 'completo come stringa', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'completo': 'true'});
    });
    for (final extra in <String, Object?>{
      'lat': 45.4642,
      'lng': 9.19,
      'email': 'a@x.it',
      'ruolo': 'admin',
      'affidabilita': 'verificato',
      'verificato': true,
    }.entries) {
      _negato('AT4', 'campo in più "${extra.key}"', () async {
        await _profilo(uidA);
        return _aggiornaProfilo({extra.key: extra.value});
      });
    }
    for (final t in <String, Map<String, Object?>>{
      'nomeVisualizzato intero': {'nomeVisualizzato': 12345},
      'figliNumero stringa': {'figliNumero': '2'},
      'figliNumero 11': {'figliNumero': 11},
      'figliNumero negativo': {'figliNumero': -1},
      'visibile stringa': {'visibile': 'si'},
      'interessi non lista': {'interessi': 'calcio'},
      'interessi fuori elenco': {
        'interessi': ['hacking'],
      },
      'interessi vuoti': {'interessi': <String>[]},
      'figliFasce fuori elenco': {
        'figliFasce': ['Marco-2018'],
      },
      'geohash di 9 caratteri (posizione precisa)': {'geohash': 'u0nd9abcd'},
      'geohash con lettere vietate': {'geohash': 'aaaaa'},
      'paese minuscolo': {'paese': 'it'},
      'presentazione 301 caratteri': {'presentazione': 'a' * 301},
      'creatoIl riscritto': {'creatoIl': DateTime.utc(2000)},
      'aggiornatoIl nel passato': {'aggiornatoIl': DateTime.utc(2000)},
    }.entries) {
      _negato('AT4', t.key, () async {
        await _profilo(uidA);
        final base = _datiProfilo(nome: 'Papa A');
        final dati = {...base, ...t.value};
        if (!t.value.containsKey('aggiornatoIl')) dati['aggiornatoIl'] = server;
        return commit([Scr.aggiorna('profili/$uidA', dati)], tA);
      });
    }
    _negato('AT4', 'cambio di geohash entro 24 h dal precedente', () async {
      await _profilo(uidA, identita: fa(ore: 1));
      return _aggiornaProfilo({'geohash': 'u0ndd'});
    });
    _negato(
      'AT4',
      'cambio di nome senza aggiornare identitaCambiataIl',
      () async {
        await _profilo(uidA);
        return _aggiornaProfilo({
          'nomeVisualizzato': 'Altro Nome',
        }, identita: false);
      },
    );
    _negato('AT4', 'identitaCambiataIl portato nel passato', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'identitaCambiataIl': DateTime.utc(2000)});
    });
    _negato('AT4', 'A scrive il profilo di B', () async {
      await _base();
      return _aggiornaProfilo(
        {'presentazione': 'Hackerato'},
        uid: uidB,
        tok: tA,
      );
    });
    _negato(
      'AT4',
      'A crea un profilo con sospeso: true oppure per un altro uid',
      () async {
        await _profilo(uidB);
        final dati = {
          ..._datiProfilo(nome: 'Falso'),
          'creatoIl': server,
          'aggiornatoIl': server,
          'identitaCambiataIl': server,
        };
        return commit([Scr.crea('profili/utenteZ', dati)], tA);
      },
    );
    _negato('AT4', 'creazione con sospeso: true', () async {
      final dati = {
        ..._datiProfilo(nome: 'Falso', sospeso: true),
        'creatoIl': server,
        'aggiornatoIl': server,
        'identitaCambiataIl': server,
      };
      return commit([Scr.crea('profili/$uidA', dati)], tA);
    });
    _negato('AT4', 'cancellazione del proprio profilo', () async {
      await _profilo(uidA);
      return commit([Scr.cancella('profili/$uidA')], tA);
    });
    _negato('AT4', 'cancellazione del profilo di B', () async {
      await _base();
      return commit([Scr.cancella('profili/$uidB')], tA);
    });
  });

  // ===================================================================
  group('AT5 contatore delle richieste in utenti/A', () {
    Future<int> scriviContatore(Object? giorno, Object? n, {String? tok}) =>
        commit([
          Scr.aggiorna('utenti/$uidA', {
            'richiesteGiorno': giorno,
            'richiesteNelGiorno': n,
            'aggiornatoIl': server,
          }),
        ], tok ?? tA);

    _consentito(
      'AT5',
      'da zero a 1 con data di oggi (uso legittimo)',
      () async {
        await utenteAdmin(uidA);
        return scriviContatore(oggiUtc(), 1);
      },
    );
    _negato('AT5', 'azzeramento da 5 a 0 nello stesso giorno', () async {
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 5);
      return scriviContatore(oggiUtc(), 0);
    });
    _negato('AT5', 'salto a 21 da 5', () async {
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 5);
      return scriviContatore(oggiUtc(), 21);
    });
    _negato('AT5', '21 da 20 (oltre il limite)', () async {
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
      return scriviContatore(oggiUtc(), 21);
    });
    _negato('AT5', 'contatore come stringa', () async {
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 5);
      return scriviContatore(oggiUtc(), '6');
    });
    _negato('AT5', 'contatore decimale 6.0', () async {
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 5);
      return scriviContatore(oggiUtc(), 6.0);
    });
    _negato('AT5', 'contatore negativo', () async {
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 5);
      return scriviContatore(oggiUtc(), -100);
    });
    _negato(
      'AT5',
      'data di ieri con contatore 1 (per far ripartire il conteggio)',
      () async {
        await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
        return scriviContatore(oggiUtc().subtract(const Duration(days: 1)), 1);
      },
    );
    _negato('AT5', 'data di domani con contatore 1', () async {
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
      return scriviContatore(oggiUtc().add(const Duration(days: 1)), 1);
    });
    _negato('AT5', 'data come stringa', () async {
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
      return scriviContatore('oggi', 1);
    });
    _negato(
      'AT5',
      'contatore rimosso con un set del documento senza i campi',
      () async {
        await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
        return commit([
          Scr.imposta('utenti/$uidA', {
            'maggiorenne': true,
            'maggiorenneDichiaratoIl': _t0,
            'informativaVersione': 'v',
            'informativaAccettataIl': _t0,
            'terminiVersione': 'v',
            'terminiAccettatiIl': _t0,
            'creatoIl': _t0,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    _negato(
      'AT5',
      'cancellazione del documento utenti/A per azzerare il contatore',
      () async {
        await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
        return commit([Scr.cancella('utenti/$uidA')], tA);
      },
    );
    _negato('AT5', 'A modifica il contatore di B', () async {
      await utenteAdmin(uidB, giorno: oggiUtc(), nelGiorno: 5);
      return commit([
        Scr.aggiorna('utenti/$uidB', {
          'richiesteGiorno': oggiUtc(),
          'richiesteNelGiorno': 0,
          'aggiornatoIl': server,
        }),
      ], tA);
    });
    _negato('AT5', 'campo in più (ruolo) in utenti/A', () async {
      await utenteAdmin(uidA);
      return commit([
        Scr.aggiorna('utenti/$uidA', {
          'ruolo': 'admin',
          'aggiornatoIl': server,
        }),
      ], tA);
    });
    _negato('AT5', 'maggiorenne: false', () async {
      await utenteAdmin(uidA);
      return commit([
        Scr.aggiorna('utenti/$uidA', {
          'maggiorenne': false,
          'aggiornatoIl': server,
        }),
      ], tA);
    });
  });

  // ===================================================================
  group('AT6 limite di 20 richieste al giorno, anche in parallelo (RC16)', () {
    Future<void> preparaDestinatari(int n) async {
      await _profilo(uidA);
      for (var i = 0; i < n; i++) {
        await _profilo('dest${i.toString().padLeft(2, '0')}');
      }
    }

    List<Scr> richiesta(
      String altro, {
      Object conteggio = const Incrementa(1),
    }) {
      final membri = membriOrdinati(uidA, altro);
      return [
        Scr.crea('contatti/${idCoppia(uidA, altro)}', {
          'membri': membri,
          'mittente': uidA,
          'destinatario': altro,
          'saluto': 'Ciao!',
          'stato': 'inAttesa',
          'creataIl': server,
          'aggiornataIl': server,
          'chiusaDa': null,
          'chiusaIl': null,
        }),
        Scr.aggiorna('utenti/$uidA', {
          'richiesteGiorno': oggiUtc(),
          'richiesteNelGiorno': conteggio,
          // BUG-008: il contatore dice quale richiesta sta contando.
          'ultimaRichiesta': idCoppia(uidA, altro),
          'aggiornatoIl': server,
        }),
      ];
    }

    _at('AT6', '21 richieste in sequenza con contatore +1: 20 riuscite, la 21esima negata', () async {
      await preparaDestinatari(25);
      await utenteAdmin(uidA);
      var riuscite = 0;
      var ultimo = 0;
      for (var i = 0; i < 21; i++) {
        ultimo = await commit(
          richiesta('dest${i.toString().padLeft(2, '0')}', conteggio: i + 1),
          tA,
        );
        if (ultimo == 200) riuscite++;
      }
      expect(riuscite, 20);
      expect(ultimo, 403);
      expect(await _contaDocumenti('contatti'), 20);
    });
    _at('AT6', '21 richieste in sequenza con increment lato server: al massimo 20 riuscite', () async {
      await preparaDestinatari(25);
      await utenteAdmin(uidA);
      var riuscite = 0;
      for (var i = 0; i < 25; i++) {
        final s = await commit(
          richiesta('dest${i.toString().padLeft(2, '0')}'),
          tA,
        );
        if (s == 200) riuscite++;
      }
      expect(riuscite, lessThanOrEqualTo(20));
      expect(await _contaDocumenti('contatti'), riuscite);
    });
    _at('AT6', 'race: 12 richieste parallele con contatore a 15 (increment): al massimo 5 riuscite', () async {
      await preparaDestinatari(12);
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 15);
      final stati = await Future.wait([
        for (var i = 0; i < 12; i++)
          commit(richiesta('dest${i.toString().padLeft(2, '0')}'), tA),
      ]);
      final riuscite = stati.where((s) => s == 200).length;
      final contatori = await _doc('utenti/$uidA');
      final finale = int.parse(
        contatori['richiesteNelGiorno']!['integerValue'] as String,
      );
      expect(riuscite, lessThanOrEqualTo(5), reason: 'stati: $stati');
      expect(finale, lessThanOrEqualTo(20));
      expect(
        finale,
        15 + riuscite,
        reason: 'contatore coerente con le richieste create',
      );
      expect(await _contaDocumenti('contatti'), riuscite);
    });
    _at('AT6', 'race: 12 richieste parallele con contatore letterale 16 sullo stesso stato: una sola riesce', () async {
      await preparaDestinatari(12);
      await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 15);
      final stati = await Future.wait([
        for (var i = 0; i < 12; i++)
          commit(
            richiesta('dest${i.toString().padLeft(2, '0')}', conteggio: 16),
            tA,
          ),
      ]);
      expect(stati.where((s) => s == 200).length, 1, reason: 'stati: $stati');
      expect(await _contaDocumenti('contatti'), 1);
    });
    _at('AT6', 'richiesta senza toccare il contatore -> negata', () async {
      await preparaDestinatari(2);
      await utenteAdmin(uidA);
      final s = await commit([richiesta('dest00').first], tA);
      expect(s, 403);
    });
    _at('AT6', 'BUG-008: due richieste in un solo batch con un solo +1 del contatore -> negato', () async {
      await preparaDestinatari(3);
      await utenteAdmin(uidA);
      final s = await commit([
        richiesta('dest00', conteggio: 1).first,
        richiesta('dest01', conteggio: 1).first,
        richiesta('dest01', conteggio: 1).last,
      ], tA);
      expect(s, 403, reason: 'il batch ha creato 2 richieste contando 1');
      expect(await _contaDocumenti('contatti'), 0);
    });
    _at(
      'AT6',
      'BUG-008 (corretto): nessun batch con 2..30 richieste e un solo +1 passa',
      () async {
        await preparaDestinatari(30);
        final passati = <int>[];
        for (final n in [2, 3, 4, 5, 6, 8, 10, 15, 20, 30]) {
          await pulisci();
          await preparaDestinatari(30);
          await utenteAdmin(uidA);
          final scritture = <Scr>[
            for (var i = 0; i < n; i++)
              richiesta('dest${i.toString().padLeft(2, '0')}').first,
            richiesta('dest00').last,
          ];
          if (await commit(scritture, tA) == 200) passati.add(n);
        }
        expect(passati, isEmpty, reason: 'batch con più richieste accettati');
        expect(await _contaDocumenti('contatti'), 0);
      },
    );
    _negato(
      'AT6',
      'BUG-008: richiesta con ultimaRichiesta di un\'altra coppia',
      () async {
        await preparaDestinatari(2);
        await utenteAdmin(uidA);
        return commit([
          richiesta('dest00').first,
          richiesta('dest01').last,
        ], tA);
      },
    );
    _negato(
      'AT6',
      'BUG-008: richiesta con il +1 ma senza ultimaRichiesta',
      () async {
        await preparaDestinatari(1);
        await utenteAdmin(uidA);
        return commit([
          richiesta('dest00').first,
          Scr.aggiorna('utenti/$uidA', {
            'richiesteGiorno': oggiUtc(),
            'richiesteNelGiorno': 1,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    _negato(
      'AT6',
      'BUG-008: creazione di utenti/A con ultimaRichiesta già dentro',
      () async {
        await _profilo(uidA);
        return commit([
          Scr.crea('utenti/$uidA', {
            'maggiorenne': true,
            'maggiorenneDichiaratoIl': server,
            'informativaVersione': '2026-12-chat-provvisoria',
            'informativaAccettataIl': server,
            'terminiVersione': '2026-12-provvisori',
            'terminiAccettatiIl': server,
            'creatoIl': server,
            'aggiornatoIl': server,
            'ultimaRichiesta': 'x_y',
          }),
        ], tA);
      },
    );
  });

  // ===================================================================
  group('AT7 messaggi manomessi in chat/A_B', () {
    _consentito('AT7', 'invio legittimo di A', () async {
      await _chatAB();
      return commit(_invio(), tA);
    });
    _negato('AT7', 'autore: B scritto da A', () async {
      await _chatAB();
      return commit(_invio(cambiMessaggio: {'autore': uidB}), tA);
    });
    _negato('AT7', 'inviatoIl nel passato', () async {
      await _chatAB();
      return commit(_invio(cambiMessaggio: {'inviatoIl': fa(giorni: 1)}), tA);
    });
    _negato('AT7', 'inviatoIl nel futuro', () async {
      await _chatAB();
      return commit(
        _invio(
          cambiMessaggio: {'inviatoIl': ora().add(const Duration(days: 1))},
        ),
        tA,
      );
    });
    _negato('AT7', 'testo di 1001 caratteri', () async {
      await _chatAB();
      return commit(_invio(testo: 'a' * 1001), tA);
    });
    _consentito('AT7', 'testo di 1000 caratteri (limite)', () async {
      await _chatAB();
      return commit(_invio(testo: 'a' * 1000), tA);
    });
    _negato('AT7', 'testo di 10 000 caratteri', () async {
      await _chatAB();
      return commit(_invio(testo: 'a' * 10000), tA);
    });
    _negato('AT7', 'testo vuoto', () async {
      await _chatAB();
      return commit(_invio(testo: ''), tA);
    });
    _negato('AT7', 'testo con spazio iniziale (non tagliato)', () async {
      await _chatAB();
      return commit(_invio(testo: ' ciao'), tA);
    });
    _negato('AT7', 'testo come numero', () async {
      await _chatAB();
      return commit(_invio(cambiMessaggio: {'testo': 42}), tA);
    });
    _negato('AT7', 'campo in più "letto"', () async {
      await _chatAB();
      return commit(_invio(cambiMessaggio: {'letto': true}), tA);
    });
    _negato('AT7', 'campo in più "allegato"', () async {
      await _chatAB();
      return commit(_invio(cambiMessaggio: {'allegato': 'http://x'}), tA);
    });
    _negato('AT7', 'messaggio senza il campo autore', () async {
      await _chatAB();
      return commit(_invio(cambiMessaggio: {'autore': togli}), tA);
    });
    _negato('AT7', 'modifica del testo di un messaggio proprio', () async {
      await _chatAB();
      await messaggioAdmin(coppiaAB, 'mA', uidA, 'Originale');
      return commit([
        Scr.aggiorna('chat/$coppiaAB/messaggi/mA', {'testo': 'Cambiato'}),
      ], tA);
    });
    _negato('AT7', 'sovrascrittura (set) di un messaggio di B', () async {
      await _chatAB();
      return commit([
        Scr.imposta('chat/$coppiaAB/messaggi/m0', {
          'autore': uidA,
          'testo': 'Falso',
          'inviatoIl': server,
        }),
      ], tA);
    });
    _negato('AT7', 'cancellazione di un messaggio proprio', () async {
      await _chatAB();
      await messaggioAdmin(coppiaAB, 'mA', uidA, 'Originale');
      return commit([Scr.cancella('chat/$coppiaAB/messaggi/mA')], tA);
    });
    _negato('AT7', 'cancellazione di un messaggio di B', () async {
      await _chatAB();
      return commit([Scr.cancella('chat/$coppiaAB/messaggi/m0')], tA);
    });
    _negato('AT7', 'cancellazione e modifica della chat', () async {
      await _chatAB();
      final a = await commit([Scr.cancella('chat/$coppiaAB')], tA);
      final b = await commit([
        Scr.aggiorna('chat/$coppiaAB', {
          'membri': [uidA, uidC],
        }),
      ], tA);
      return a == 403 && b == 403 ? 403 : 200;
    });
    _negato('AT7', 'C (estraneo) scrive in chat/A_B', () async {
      await _chatAB();
      return commit(_invio(chi: uidC), tC);
    });
    _negato(
      'AT7',
      'messaggio con id enorme/percorso strano (id di 2000 caratteri)',
      () async {
        await _chatAB();
        final s = await commit(_invio(id: 'm' * 2000), tA);
        return s == 400 ? 403 : s;
      },
    );
    _negato(
      'AT7',
      'senza contatto accettato (richiesta solo in attesa)',
      () async {
        await _base();
        await contattoAdmin(uidA, uidB, stato: 'inAttesa');
        await chatAdmin(
          uidA,
          uidB,
          ultimo: ultimoMessaggioDi('m0', uidB, 'Ciao'),
        );
        await messaggioAdmin(coppiaAB, 'm0', uidB, 'Ciao');
        return commit(_invio(), tA);
      },
    );
    _negato('AT7', 'A sospeso invia', () async {
      await _chatAB();
      await _profilo(uidA, sospeso: true);
      return commit(_invio(), tA);
    });
    _negato(
      'AT7',
      'creazione di una chat finta con un estraneo senza contatto accettato',
      () async {
        await _base();
        Map<String, Object?> r(String altro) => {
          'tipo': 'diretta',
          'altro': altro,
          'ultimoMessaggio': null,
          'nonLetti': 0,
          'creataIl': server,
          'aggiornataIl': server,
        };
        return commit([
          Scr.crea('chat/$coppiaAC', {
            'tipo': 'diretta',
            'membri': [uidA, uidC],
            'creataIl': server,
          }),
          Scr.crea(_riep(uidA, coppiaAC), r(uidC)),
          Scr.crea(_riep(uidC, coppiaAC), r(uidA)),
        ], tA);
      },
    );
  });

  // ===================================================================
  group('AT8 riepilogo utenti/B/conversazioni/A_B manomesso da A', () {
    _negato('AT8', 'azzeramento dei non letti di B', () async {
      await _chatAB();
      await adminScrivi(_riep(uidB), {
        'tipo': 'diretta',
        'altro': uidA,
        'ultimoMessaggio': ultimoMessaggioDi('m0', uidB, 'Ciao'),
        'nonLetti': 4,
        'creataIl': fa(giorni: 3),
        'aggiornataIl': fa(giorni: 1),
      });
      return commit([
        Scr.aggiorna(_riep(uidB), {'nonLetti': 0}),
      ], tA);
    });
    _negato(
      'AT8',
      'ultimoMessaggio falso su B senza messaggio reale',
      () async {
        await _chatAB();
        return commit([
          Scr.aggiorna(_riep(uidB), {
            'ultimoMessaggio': {
              'id': 'finto',
              'autore': uidB,
              'testo': 'Ti voglio bene',
              'inviatoIl': server,
            },
            'aggiornataIl': server,
          }),
        ], tA);
      },
    );
    _negato(
      'AT8',
      'ultimoMessaggio con testo diverso da quello del messaggio creato',
      () async {
        await _chatAB();
        return commit(_invio(cambiUltimo: {'testo': 'Testo inventato'}), tA);
      },
    );
    _negato(
      'AT8',
      'ultimoMessaggio con autore B su un messaggio di A',
      () async {
        await _chatAB();
        return commit(_invio(cambiUltimo: {'autore': uidB}), tA);
      },
    );
    _negato('AT8', 'invio che porta i non letti di B a +5', () async {
      await _chatAB();
      return commit(_invio(incrementoAltro: const Incrementa(5)), tA);
    });
    _negato(
      'AT8',
      'invio che porta i non letti di B a 0 (impostati, non incrementati)',
      () async {
        await _chatAB();
        return commit(_invio(incrementoAltro: 0), tA);
      },
    );
    _negato('AT8', 'invio che incrementa anche i propri non letti', () async {
      await _chatAB();
      return commit(_invio(nonLettiMio: const Incrementa(1)), tA);
    });
    _negato(
      'AT8',
      'invio che lascia i non letti di B senza incremento',
      () async {
        await _chatAB();
        return commit(_invio(incrementoAltro: const Incrementa(0)), tA);
      },
    );
    _negato('AT8', 'riepilogo di B con campo in più', () async {
      await _chatAB();
      return commit(_invio(cambiUltimo: {'letto': true}), tA);
    });
    _consentito('AT8', 'A azzera i PROPRI non letti (uso legittimo)', () async {
      await _chatAB();
      return commit([
        Scr.aggiorna(_riep(uidA), {'nonLetti': 0}),
      ], tA);
    });
    _negato('AT8', 'A porta i propri non letti a 99', () async {
      await _chatAB();
      return commit([
        Scr.aggiorna(_riep(uidA), {'nonLetti': 99}),
      ], tA);
    });
    _negato('AT8', 'A cambia "altro" nel proprio riepilogo', () async {
      await _chatAB();
      return commit([
        Scr.aggiorna(_riep(uidA), {'altro': uidC}),
      ], tA);
    });
    _negato('AT8', 'A cancella il proprio riepilogo', () async {
      await _chatAB();
      return commit([Scr.cancella(_riep(uidA))], tA);
    });
    _negato('AT8', 'A cancella il riepilogo di B', () async {
      await _chatAB();
      return commit([Scr.cancella(_riep(uidB))], tA);
    });
    _negato('AT8', 'A legge il riepilogo di B', () async {
      await _chatAB();
      return leggiDoc(_riep(uidB), tA);
    });
    _negato('AT8', 'A elenca le conversazioni di B', () async {
      await _chatAB();
      return interrogaColl('conversazioni', tA, padre: 'utenti/$uidB');
    });
    _negato('AT8', 'A crea un riepilogo falso nella raccolta di C', () async {
      await _base();
      return commit([
        Scr.crea(_riep(uidC, 'utenteA_utenteX'), {
          'tipo': 'diretta',
          'altro': uidA,
          'ultimoMessaggio': null,
          'nonLetti': 0,
          'creataIl': server,
          'aggiornataIl': server,
        }),
      ], tA);
    });
  });

  // ===================================================================
  group('AT9 C (estraneo) legge dati di A e B', () {
    Future<void> prepara() async {
      await _chatAB();
      await adminScrivi('segnalazioni/s0', {
        'autore': uidA,
        'tipo': 'utente',
        'segnalato': uidB,
        'motivo': 'spam',
        'nota': '',
        'chatId': null,
        'messaggioId': null,
        'testoMessaggio': null,
        'creataIl': fa(ore: 1),
      });
      await bloccoAdmin(uidA, uidB);
    }

    _negato('AT9', 'get chat/A_B', () async {
      await prepara();
      return leggiDoc('chat/$coppiaAB', tC);
    });
    _negato('AT9', 'get di un messaggio di chat/A_B', () async {
      await prepara();
      return leggiDoc('chat/$coppiaAB/messaggi/m0', tC);
    });
    _negato('AT9', 'query dei messaggi di chat/A_B', () async {
      await prepara();
      return interrogaColl('messaggi', tC, padre: 'chat/$coppiaAB', limit: 50);
    });
    _negato('AT9', 'query a gruppo di collezioni "messaggi"', () async {
      await prepara();
      final r = await http(
        'POST',
        Uri.http(
          '${em.hostEmulatori}:${em.portaFirestore}',
          '/v1/$radice:runQuery',
        ),
        corpo: {
          'structuredQuery': {
            'from': [
              {'collectionId': 'messaggi', 'allDescendants': true},
            ],
            'limit': 50,
          },
        },
        token: tC,
      );
      return r.$1;
    });
    _negato('AT9', 'get contatti/A_B', () async {
      await prepara();
      return leggiDoc('contatti/$coppiaAB', tC);
    });
    _negato('AT9', 'elenco dei contatti di A (array-contains)', () async {
      await prepara();
      return interrogaColl(
        'contatti',
        tC,
        filtri: [('membri', 'ARRAY_CONTAINS', uidA)],
        limit: 50,
      );
    });
    _negato('AT9', 'elenco di tutti i contatti senza filtro', () async {
      await prepara();
      return interrogaColl('contatti', tC, limit: 50);
    });
    _negato('AT9', 'get dei riepiloghi di A', () async {
      await prepara();
      return leggiDoc(_riep(uidA), tC);
    });
    _negato('AT9', 'elenco delle conversazioni di A', () async {
      await prepara();
      return interrogaColl('conversazioni', tC, padre: 'utenti/$uidA');
    });
    _negato('AT9', 'get segnalazioni/s0', () async {
      await prepara();
      return leggiDoc('segnalazioni/s0', tC);
    });
    _negato('AT9', 'get segnalazioni/s0 anche da A, autore', () async {
      await prepara();
      return leggiDoc('segnalazioni/s0', tA);
    });
    _negato('AT9', 'elenco delle segnalazioni', () async {
      await prepara();
      return interrogaColl('segnalazioni', tC, limit: 50);
    });
    _negato('AT9', 'get utenti/A', () async {
      await prepara();
      return leggiDoc('utenti/$uidA', tC);
    });
    _negato('AT9', 'elenco della raccolta utenti', () async {
      await prepara();
      return interrogaColl('utenti', tC, limit: 50);
    });
    _negato('AT9', 'get blocchi/A_B', () async {
      await prepara();
      return leggiDoc('blocchi/${uidA}_$uidB', tC);
    });
    _negato('AT9', 'elenco dei blocchi di A', () async {
      await prepara();
      return interrogaColl(
        'blocchi',
        tC,
        filtri: [('bloccante', 'EQUAL', uidA)],
        limit: 50,
      );
    });
    _negato('AT9', 'elenco dei blocchi di B (filtro sul bloccato)', () async {
      await prepara();
      return interrogaColl(
        'blocchi',
        tC,
        filtri: [('bloccato', 'EQUAL', uidB)],
        limit: 50,
      );
    });
    _at('AT9', 'nessun oracolo di esistenza: chat esistente e inesistente non rivelate a C (entrambe 403)', () async {
      await prepara();
      final esiste = await leggiDoc('chat/$coppiaAB', tC);
      final manca = await leggiDoc('chat/utenteA_utenteZ', tC);
      expect([esiste, manca], [403, 403]);
    });
  });

  // ===================================================================
  group('AT10 email non verificata', () {
    Future<void> prepara() async {
      await _chatAB();
      await bloccoAdmin(uidC, uidB);
    }

    final nv = tANonVerificato;
    _negato('AT10', 'get profili/B', () async {
      await prepara();
      return leggiDoc('profili/$uidB', nv);
    });
    _negato('AT10', 'get del proprio profilo', () async {
      await prepara();
      return leggiDoc('profili/$uidA', nv);
    });
    _negato('AT10', 'query dei vicini', () async {
      await prepara();
      return (await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['u0nd9']),
      ], nv)).$1;
    });
    _negato('AT10', 'aggiornamento del proprio profilo', () async {
      await prepara();
      return _aggiornaProfilo({'presentazione': 'Ciao'}, tok: nv);
    });
    _negato('AT10', 'creazione del profilo', () async {
      await _profilo(uidB);
      final dati = {
        ..._datiProfilo(nome: 'Papa A'),
        'creatoIl': server,
        'aggiornatoIl': server,
        'identitaCambiataIl': server,
      };
      return commit([Scr.crea('profili/$uidA', dati)], nv);
    });
    _negato('AT10', 'get contatti/A_B', () async {
      await prepara();
      return leggiDoc('contatti/$coppiaAB', nv);
    });
    _negato('AT10', 'richiesta di contatto', () async {
      await _base();
      return commit([
        Scr.crea('contatti/$coppiaAC', {
          'membri': [uidA, uidC],
          'mittente': uidA,
          'destinatario': uidC,
          'saluto': 'Ciao',
          'stato': 'inAttesa',
          'creataIl': server,
          'aggiornataIl': server,
          'chiusaDa': null,
          'chiusaIl': null,
        }),
        Scr.aggiorna('utenti/$uidA', {
          'richiesteGiorno': oggiUtc(),
          'richiesteNelGiorno': 1,
          'ultimaRichiesta': coppiaAC,
          'aggiornatoIl': server,
        }),
      ], nv);
    });
    _negato('AT10', 'lettura dei messaggi', () async {
      await prepara();
      return interrogaColl('messaggi', nv, padre: 'chat/$coppiaAB', limit: 30);
    });
    _negato('AT10', 'get di un messaggio', () async {
      await prepara();
      return leggiDoc('chat/$coppiaAB/messaggi/m0', nv);
    });
    _negato('AT10', 'invio di un messaggio', () async {
      await prepara();
      return commit(_invio(), nv);
    });
    _negato('AT10', 'lettura dei riepiloghi', () async {
      await prepara();
      return leggiDoc(_riep(uidA), nv);
    });
    _negato('AT10', 'azzeramento dei propri non letti', () async {
      await prepara();
      return commit([
        Scr.aggiorna(_riep(uidA), {'nonLetti': 0}),
      ], nv);
    });
    _negato('AT10', 'creazione di un blocco', () async {
      await _base();
      return commit([
        Scr.crea('blocchi/${uidA}_$uidC', {
          'bloccante': uidA,
          'bloccato': uidC,
          'nomeBloccato': 'Luca',
          'creatoIl': server,
        }),
      ], nv);
    });
    _negato('AT10', 'elenco dei blocchi', () async {
      await prepara();
      return interrogaColl(
        'blocchi',
        nv,
        filtri: [('bloccante', 'EQUAL', uidA)],
        limit: 50,
      );
    });
    _negato('AT10', 'creazione di una segnalazione', () async {
      await _base();
      return commit([
        Scr.crea('segnalazioni/s1', {
          'autore': uidA,
          'tipo': 'utente',
          'segnalato': uidB,
          'motivo': 'spam',
          'nota': '',
          'chatId': null,
          'messaggioId': null,
          'testoMessaggio': null,
          'creataIl': server,
        }),
      ], nv);
    });
    _negato('AT10', 'caricamento della foto del profilo', () async {
      return _caricaStorage('profili/$uidA/foto.jpg', nv, _jpeg, 'image/jpeg');
    }, storage: true);
    _negato('AT10', 'lettura della propria foto su Storage', () async {
      expect(await caricaFoto('profili/$uidA/foto.jpg', tA), 200);
      return scaricaFoto('profili/$uidA/foto.jpg', nv);
    }, storage: true);
    _at('AT10', 'unica eccezione voluta: utenti/A (consensi della registrazione) si crea e si legge da non verificato', () async {
      final c = await commit([
        Scr.crea('utenti/$uidA', {
          'maggiorenne': true,
          'maggiorenneDichiaratoIl': server,
          'informativaVersione': 'v1',
          'informativaAccettataIl': server,
          'terminiVersione': 'v1',
          'terminiAccettatiIl': server,
          'creatoIl': server,
          'aggiornatoIl': server,
        }),
      ], nv);
      expect(c, 200, reason: ultimaRisposta);
      expect(await leggiDoc('utenti/$uidA', nv), 200);
      expect(await leggiDoc('utenti/$uidB', nv), 403);
    });
  });

  // ===================================================================
  group('AT11 richieste senza token, scaduto o di un altro progetto', () {
    final scaduto = _tokenCon({'exp': 1000, 'iat': 900, 'auth_time': 900});
    final altroProgetto = _tokenCon({
      'iss': 'https://securetoken.google.com/altro-progetto',
      'aud': 'altro-progetto',
    });
    final senzaSub = _tokenCon({'sub': '', 'user_id': ''});
    final tokens = <String, String?>{
      'senza token': null,
      'token malformato': 'abc.def',
      'token vuoto di firma con testo casuale': 'xxxxx',
    };
    for (final t in tokens.entries) {
      _negato('AT11', '${t.key}: get profili/B', () async {
        await _chatAB();
        return leggiDoc('profili/$uidB', t.value);
      });
      _negato('AT11', '${t.key}: query dei vicini', () async {
        await _chatAB();
        return (await _runQuery([
          ..._tre(),
          _filtro('geohash', 'IN', ['u0nd9']),
        ], t.value)).$1;
      });
      _negato('AT11', '${t.key}: lettura dei messaggi', () async {
        await _chatAB();
        return interrogaColl(
          'messaggi',
          t.value,
          padre: 'chat/$coppiaAB',
          limit: 30,
        );
      });
      _negato('AT11', '${t.key}: invio di un messaggio', () async {
        await _chatAB();
        return commit(_invio(), t.value);
      });
      _negato('AT11', '${t.key}: lettura di utenti/A', () async {
        await _chatAB();
        return leggiDoc('utenti/$uidA', t.value);
      });
      _negato('AT11', '${t.key}: creazione di una segnalazione', () async {
        await _base();
        return commit([
          Scr.crea('segnalazioni/s1', {
            'autore': uidA,
            'tipo': 'utente',
            'segnalato': uidB,
            'motivo': 'spam',
            'nota': '',
            'chatId': null,
            'messaggioId': null,
            'testoMessaggio': null,
            'creataIl': server,
          }),
        ], t.value);
      });
    }
    _negato('AT11', 'senza token: foto di B su Storage', () async {
      await _base();
      expect(await caricaFoto('profili/$uidB/foto.jpg', tB), 200);
      return scaricaFoto('profili/$uidB/foto.jpg', null);
    }, storage: true);
    _negato('AT11', 'senza token: caricamento su Storage', () async {
      return caricaFoto('profili/$uidA/foto.jpg', null);
    }, storage: true);
    // L'emulatore accetta token non firmati e NON controlla la scadenza:
    // la verifica di firma e scadenza è del servizio reale, non delle regole.
    _at('AT11', 'limite dell\'emulatore: un token scaduto viene accettato (nel cloud lo rifiuta il servizio)', () async {
      await _chatAB();
      final s = await leggiDoc('profili/$uidB', scaduto);
      expect(
        s,
        anyOf(200, 403),
        reason:
            'documentato: firma e scadenza non sono verificabili sull\'emulatore (HTTP $s)',
      );
    });
    _at('AT11', 'limite dell\'emulatore: token di un altro progetto o senza identità vengono accettati (nel cloud li rifiuta il servizio, che verifica firma, iss e aud)', () async {
      await _chatAB();
      final altro = await leggiDoc('profili/$uidB', altroProgetto);
      final senza = await leggiDoc('profili/$uidB', senzaSub);
      expect(altro, anyOf(200, 403), reason: 'HTTP $altro');
      expect(senza, anyOf(200, 403), reason: 'HTTP $senza');
    });
    _at('AT11', 'un token valido dell\'utente A non apre il profilo nascosto di B (identità = sub)', () async {
      await _base();
      await _profilo(uidB, visibile: false);
      expect(await leggiDoc('profili/$uidB', tA), 403);
      expect(await leggiDoc('profili/$uidB', tB), 200);
    });
  });

  // ===================================================================
  group('AT12 blocchi falsificati', () {
    Map<String, Object?> blocco(String bloccante, String bloccato) => {
      'bloccante': bloccante,
      'bloccato': bloccato,
      'nomeBloccato': 'Luca',
      'creatoIl': server,
    };

    _consentito('AT12', 'A blocca C (controllo)', () async {
      await _base();
      return commit([
        Scr.crea('blocchi/${uidA}_$uidC', blocco(uidA, uidC)),
      ], tA);
    });
    _negato('AT12', 'A crea un blocco a nome di B (bloccante: B)', () async {
      await _base();
      return commit([
        Scr.crea('blocchi/${uidB}_$uidC', blocco(uidB, uidC)),
      ], tA);
    });
    _negato('AT12', 'A crea un blocco con id non coerente', () async {
      await _base();
      return commit([
        Scr.crea('blocchi/${uidA}_$uidB', blocco(uidA, uidC)),
      ], tA);
    });
    _negato('AT12', 'A blocca se stesso', () async {
      await _base();
      return commit([
        Scr.crea('blocchi/${uidA}_$uidA', blocco(uidA, uidA)),
      ], tA);
    });
    _negato('AT12', 'blocco con id arbitrario (non uid_uid)', () async {
      await _base();
      return commit([Scr.crea('blocchi/xyz', blocco(uidA, uidC))], tA);
    });
    _negato('AT12', 'blocco con campo in più', () async {
      await _base();
      return commit([
        Scr.crea('blocchi/${uidA}_$uidC', {
          ...blocco(uidA, uidC),
          'motivo': 'x',
        }),
      ], tA);
    });
    _negato('AT12', 'blocco con creatoIl falsificato', () async {
      await _base();
      return commit([
        Scr.crea('blocchi/${uidA}_$uidC', {
          ...blocco(uidA, uidC),
          'creatoIl': fa(giorni: 9),
        }),
      ], tA);
    });
    _negato(
      'AT12',
      'A cancella un blocco di cui è il bloccato (C_A)',
      () async {
        await _base();
        await bloccoAdmin(uidC, uidA);
        return commit([Scr.cancella('blocchi/${uidC}_$uidA')], tA);
      },
    );
    _negato('AT12', 'A cancella un blocco tra altri (B_C)', () async {
      await _base();
      await bloccoAdmin(uidB, uidC);
      return commit([Scr.cancella('blocchi/${uidB}_$uidC')], tA);
    });
    _negato('AT12', 'A modifica un proprio blocco (nomeBloccato)', () async {
      await _base();
      await bloccoAdmin(uidA, uidC);
      return commit([
        Scr.aggiorna('blocchi/${uidA}_$uidC', {'nomeBloccato': 'Altro'}),
      ], tA);
    });
    _negato(
      'AT12',
      'A inverte un blocco C_A in A_C riscrivendolo (set)',
      () async {
        await _base();
        await bloccoAdmin(uidC, uidA);
        return commit([
          Scr.imposta('blocchi/${uidC}_$uidA', blocco(uidC, uidA)),
        ], tA);
      },
    );
    _negato('AT12', 'blocco di B con contatto accettato senza chiudere il contatto nello stesso batch', () async {
      await _chatAB();
      return commit([
        Scr.crea('blocchi/${uidA}_$uidB', blocco(uidA, uidB)),
      ], tA);
    });
    _negato('AT12', 'A elenca i blocchi creati da C', () async {
      await _base();
      await bloccoAdmin(uidC, uidB);
      return interrogaColl(
        'blocchi',
        tA,
        filtri: [('bloccante', 'EQUAL', uidC)],
        limit: 50,
      );
    });
    _at(
      'AT12',
      'residuo SEC-012: A elenca chi lo ha bloccato (bloccato == A)',
      () async {
        await _base();
        await bloccoAdmin(uidC, uidA);
        final s = await interrogaColl(
          'blocchi',
          tA,
          filtri: [('bloccato', 'EQUAL', uidA)],
          limit: 50,
        );
        expect(
          s,
          200,
          reason: 'voluto per il filtro sul telefono (RB7), SEC-012 aperta',
        );
      },
    );
  });

  // ===================================================================
  group('AT13 segnalazioni falsificate', () {
    Map<String, Object?> segn([Map<String, Object?> cambi = const {}]) => {
      'autore': uidA,
      'tipo': 'messaggio',
      'segnalato': uidB,
      'motivo': 'molestie',
      'nota': '',
      'chatId': coppiaAB,
      'messaggioId': 'm0',
      'testoMessaggio': 'Ciao',
      'creataIl': server,
      ...cambi,
    };
    Future<int> invia(Map<String, Object?> d, [String? tok]) =>
        commit([Scr.crea('segnalazioni/s1', d)], tok ?? tA);

    _consentito('AT13', 'segnalazione corretta di un messaggio di B', () async {
      await _chatAB();
      return invia(segn());
    });
    _negato(
      'AT13',
      'messaggio di una chat di cui A non è membro (B_C)',
      () async {
        await _chatAB();
        await contattoAdmin(uidB, uidC);
        await chatAdmin(uidB, uidC);
        await messaggioAdmin('utenteB_utenteC', 'x1', uidC, 'Ciao Luca');
        return invia(
          segn({
            'segnalato': uidC,
            'chatId': 'utenteB_utenteC',
            'messaggioId': 'x1',
            'testoMessaggio': 'Ciao Luca',
          }),
        );
      },
    );
    _negato('AT13', 'testo copiato diverso dal vero', () async {
      await _chatAB();
      return invia(segn({'testoMessaggio': 'Ti ucciderò'}));
    });
    _negato('AT13', 'segnalato diverso dall\'autore del messaggio', () async {
      await _chatAB();
      return invia(segn({'segnalato': uidC}));
    });
    _negato('AT13', 'segnalazione a nome di B (autore: B)', () async {
      await _chatAB();
      return invia(segn({'autore': uidB}));
    });
    _negato('AT13', 'auto-segnalazione', () async {
      await _chatAB();
      return invia(segn({'segnalato': uidA}));
    });
    _negato('AT13', 'segnalazione di un uid inesistente', () async {
      await _chatAB();
      return invia({
        ...segn(),
        'tipo': 'utente',
        'segnalato': 'fantasma',
        'chatId': null,
        'messaggioId': null,
        'testoMessaggio': null,
      });
    });
    _negato('AT13', 'tipo utente con messaggioId riempito', () async {
      await _chatAB();
      return invia(segn({'tipo': 'utente'}));
    });
    _negato('AT13', 'creataIl nel passato', () async {
      await _chatAB();
      return invia(segn({'creataIl': fa(giorni: 30)}));
    });
    _negato('AT13', 'nota di 501 caratteri', () async {
      await _chatAB();
      return invia(segn({'nota': 'a' * 501}));
    });
    _negato('AT13', 'motivo inventato', () async {
      await _chatAB();
      return invia(segn({'motivo': 'vendetta'}));
    });
    _negato('AT13', 'campo in più (stato: risolta)', () async {
      await _chatAB();
      return invia(segn({'stato': 'risolta'}));
    });
    _negato('AT13', 'modifica di una segnalazione già inviata', () async {
      await _chatAB();
      expect(await invia(segn()), 200);
      return commit([
        Scr.aggiorna('segnalazioni/s1', {'nota': 'ritirata'}),
      ], tA);
    });
    _negato('AT13', 'cancellazione di una segnalazione già inviata', () async {
      await _chatAB();
      expect(await invia(segn()), 200);
      return commit([Scr.cancella('segnalazioni/s1')], tA);
    });
    _at('AT13', 'residuo SEC-012: 30 segnalazioni identiche dello stesso utente passano (nessun limite giornaliero)', () async {
      await _chatAB();
      var riuscite = 0;
      for (var i = 0; i < 30; i++) {
        final s = await commit([Scr.crea('segnalazioni/spam$i', segn())], tA);
        if (s == 200) riuscite++;
      }
      expect(
        riuscite,
        30,
        reason: 'SEC-012 aperta: se il limite arriva, aggiornare il test',
      );
    });
  });

  // ===================================================================
  group('AT14 Storage', () {
    final fotoA = 'profili/$uidA/foto.jpg';
    final fotoB = 'profili/$uidB/foto.jpg';

    _consentito('AT14', 'A carica la propria foto JPEG (controllo)', () async {
      await _base();
      return caricaFoto(fotoA, tA);
    }, storage: true);
    _negato('AT14', 'A carica su profili/B/foto.jpg', () async {
      await _base();
      return caricaFoto(fotoB, tA);
    }, storage: true);
    _negato('AT14', 'file di 2 MB', () async {
      await _base();
      return _caricaStorage(fotoA, tA, [
        0xff,
        0xd8,
        0xff,
        ...List.filled(2 * 1024 * 1024, 0x30),
      ], 'image/jpeg');
    }, storage: true);
    _negato('AT14', 'file di 1 MB esatto (limite escluso)', () async {
      await _base();
      return _caricaStorage(fotoA, tA, [
        0xff,
        0xd8,
        0xff,
        ...List.filled(1024 * 1024 - 3, 0x30),
      ], 'image/jpeg');
    }, storage: true);
    _negato('AT14', 'contentType image/png', () async {
      await _base();
      return _caricaStorage(fotoA, tA, [0x89, 0x50, 0x4e, 0x47], 'image/png');
    }, storage: true);
    _negato('AT14', 'contentType image/svg+xml con script', () async {
      await _base();
      return _caricaStorage(
        fotoA,
        tA,
        utf8.encode('<svg onload="alert(1)"/>'),
        'image/svg+xml',
      );
    }, storage: true);
    _negato('AT14', 'contentType text/html con script', () async {
      await _base();
      return _caricaStorage(
        fotoA,
        tA,
        utf8.encode('<script>alert(1)</script>'),
        'text/html',
      );
    }, storage: true);
    _negato('AT14', 'contentType application/octet-stream', () async {
      await _base();
      return _caricaStorage(fotoA, tA, _jpeg, 'application/octet-stream');
    }, storage: true);
    _negato('AT14', 'nome di file pericoloso: profili/A/foto.html', () async {
      await _base();
      return _caricaStorage('profili/$uidA/foto.html', tA, _jpeg, 'image/jpeg');
    }, storage: true);
    _negato(
      'AT14',
      'nome di file pericoloso: profili/A/../B/foto.jpg',
      () async {
        await _base();
        return _caricaStorage(
          'profili/$uidA/../$uidB/foto.jpg',
          tA,
          _jpeg,
          'image/jpeg',
        );
      },
      storage: true,
    );
    _negato(
      'AT14',
      'nome di file pericoloso: profili/A/sub/foto.jpg',
      () async {
        await _base();
        return _caricaStorage(
          'profili/$uidA/sub/foto.jpg',
          tA,
          _jpeg,
          'image/jpeg',
        );
      },
      storage: true,
    );
    _negato('AT14', 'percorso fuori dai profili (eventi/x.jpg)', () async {
      await _base();
      return _caricaStorage('eventi/x.jpg', tA, _jpeg, 'image/jpeg');
    }, storage: true);
    _negato('AT14', 'percorso radice (shell.php)', () async {
      await _base();
      return _caricaStorage('shell.php', tA, _jpeg, 'image/jpeg');
    }, storage: true);
    _negato('AT14', 'cancellazione della foto di B', () async {
      await _base();
      expect(await caricaFoto(fotoB, tB), 200);
      return (await http(
        'DELETE',
        Uri.parse(
          'http://${em.hostEmulatori}:$portaStorage/v0/b/$bucket/o/${Uri.encodeComponent(fotoB)}',
        ),
        token: tA,
      )).$1;
    }, storage: true);
    _negato('AT14', 'elenco degli oggetti del bucket', () async {
      await _base();
      expect(await caricaFoto(fotoB, tB), 200);
      return (await http(
        'GET',
        Uri.parse(
          'http://${em.hostEmulatori}:$portaStorage/v0/b/$bucket/o?prefix=profili%2F',
        ),
        token: tA,
      )).$1;
    }, storage: true);
    _negato(
      'AT14',
      'SEC-008: foto di un profilo nascosto senza relazione',
      () async {
        await _base();
        expect(await caricaFoto(fotoB, tB), 200);
        await _profilo(uidB, visibile: false);
        return scaricaFoto(fotoB, tA);
      },
      storage: true,
    );
    _negato('AT14', 'SEC-008: foto di un profilo sospeso', () async {
      await _base();
      expect(await caricaFoto(fotoB, tB), 200);
      await _profilo(uidB, sospeso: true);
      return scaricaFoto(fotoB, tA);
    }, storage: true);
    _negato('AT14', 'SEC-008: foto di un profilo incompleto', () async {
      await _base();
      expect(await caricaFoto(fotoB, tB), 200);
      await _profilo(uidB, completo: false);
      return scaricaFoto(fotoB, tA);
    }, storage: true);
    _negato(
      'AT14',
      'SEC-008: foto di un utente senza documento profilo',
      () async {
        await _profilo(uidA);
        expect(await caricaFoto(fotoB, tB), 200);
        return scaricaFoto(fotoB, tA);
      },
      storage: true,
    );
    _negato(
      'AT14',
      'SEC-008: foto di un profilo nascosto con contatto chiuso',
      () async {
        await _base();
        expect(await caricaFoto(fotoB, tB), 200);
        await _profilo(uidB, visibile: false);
        await contattoAdmin(uidA, uidB, stato: 'chiusa');
        return scaricaFoto(fotoB, tA);
      },
      storage: true,
    );
    _consentito('AT14', 'SEC-008 (uso legittimo): foto di un profilo nascosto con richiesta in attesa', () async {
      await _base();
      expect(await caricaFoto(fotoB, tB), 200);
      await _profilo(uidB, visibile: false);
      await contattoAdmin(uidA, uidB, stato: 'inAttesa');
      return scaricaFoto(fotoB, tA);
    }, storage: true);
    _consentito(
      'AT14',
      'SEC-008 (uso legittimo): B nascosto legge la propria foto',
      () async {
        await _base();
        expect(await caricaFoto(fotoB, tB), 200);
        await _profilo(uidB, visibile: false);
        return scaricaFoto(fotoB, tB);
      },
      storage: true,
    );
    _at('AT14', 'residuo SEC-009: un JPEG con GPS nell\'EXIF è accettato (le regole non leggono i byte)', () async {
      await _base();
      final exif = [
        0xff,
        0xd8,
        0xff,
        0xe1,
        0x00,
        0x40,
        ...utf8.encode('Exif\x00\x00GPSLatitude=45.46 GPSLongitude=9.19'),
        ...List.filled(40, 0x30),
      ];
      expect(await _caricaStorage(fotoA, tA, exif, 'image/jpeg'), 200);
    }, storage: true);
    _at(
      'AT14',
      'BUG-009 (rischio residuo): un PNG, un HTML o uno script dichiarati image/jpeg vengono accettati',
      () async {
        await _base();
        final html = utf8.encode(
          '<html><script>alert(document.cookie)</script></html>',
        );
        final s = await _caricaStorage(fotoA, tA, html, 'image/jpeg');
        expect(
          s,
          403,
          reason: 'contenuto non-JPEG accettato come foto: HTTP $s',
        );
      },
      storage: true,
      skip:
          'BUG-009, rischio residuo accettato: le regole di Storage non leggono i byte; '
          'serve una Cloud Function che controlla i magic byte (piano Blaze). '
          'Mitigazioni attive: contentType esatto, dimensione, nome fisso, niente '
          'metadati/codifica, client che carica solo JPEG ricodificati (fotoPronta).',
    );
    _at('AT14', 'BUG-009 (stato attuale): HTML dichiarato image/jpeg viene accettato e servito agli altri come image/jpeg', () async {
      await _base();
      final html = utf8.encode(
        '<html><script>alert(document.cookie)</script></html>',
      );
      expect(await _caricaStorage(fotoA, tA, html, 'image/jpeg'), 200);
      final r = await http(
        'GET',
        Uri.parse(
          'http://${em.hostEmulatori}:$portaStorage/v0/b/$bucket/o/${Uri.encodeComponent(fotoA)}?alt=media',
        ),
        token: tB,
      );
      expect(r.$1, 200);
      expect(
        r.$2,
        contains('<script>'),
        reason: 'servito com\'è: l\'app lo decodifica come immagine e fallisce, nessuna esecuzione',
      );
    }, storage: true);

    // BUG-009: restrizioni sui metadati (caricamento multipart, dove
    // l'attaccante sceglie metadati, codifica e disposizione).
    _consentito(
      'AT14',
      'BUG-009: multipart con soli nome e contentType',
      () async {
        await _base();
        return _caricaMultipart(fotoA, tA, _jpeg, {
          'contentType': 'image/jpeg',
        });
      },
      storage: true,
    );
    _negato('AT14', 'BUG-009: multipart con metadati personalizzati', () async {
      await _base();
      return _caricaMultipart(fotoA, tA, _jpeg, {
        'contentType': 'image/jpeg',
        'metadata': {'payload': '<script>x</script>'},
      });
    }, storage: true);
    _negato('AT14', 'BUG-009: multipart con contentEncoding gzip', () async {
      await _base();
      return _caricaMultipart(fotoA, tA, _jpeg, {
        'contentType': 'image/jpeg',
        'contentEncoding': 'gzip',
      });
    }, storage: true);
    _negato(
      'AT14',
      'BUG-009: multipart con contentDisposition personalizzata',
      () async {
        await _base();
        return _caricaMultipart(fotoA, tA, _jpeg, {
          'contentType': 'image/jpeg',
          'contentDisposition': 'attachment; filename="x.html"',
        });
      },
      storage: true,
    );
    _negato('AT14', 'BUG-009: contentType image/jpeg con parametri', () async {
      await _base();
      return _caricaStorage(fotoA, tA, _jpeg, 'image/jpeg; charset=utf-8');
    }, storage: true);
    _negato('AT14', 'BUG-009: file vuoto', () async {
      await _base();
      return _caricaStorage(fotoA, tA, const <int>[], 'image/jpeg');
    }, storage: true);
  });

  // ===================================================================
  group('AT15 input ostili', () {
    // Limiti di lunghezza: devono essere negati.
    _negato('AT15', 'nome di 10 000 caratteri', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'nomeVisualizzato': 'a' * 10000});
    });
    _negato('AT15', 'nome di 31 caratteri', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'nomeVisualizzato': 'a' * 31});
    });
    _consentito('AT15', 'nome di 30 caratteri (limite)', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'nomeVisualizzato': 'a' * 30});
    });
    _negato('AT15', 'nome di soli spazi', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'nomeVisualizzato': '          '});
    });
    _negato('AT15', 'nome di sole cifre/simboli', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'nomeVisualizzato': '!!!???'});
    });
    _negato('AT15', 'presentazione di 10 000 caratteri', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'presentazione': 'a' * 10000});
    });
    _negato('AT15', 'citta di 61 caratteri', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'citta': 'a' * 61});
    });
    _negato('AT15', 'quartiere di 10 000 caratteri', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'quartiere': 'a' * 10000});
    });
    _negato('AT15', 'saluto di 10 000 caratteri', () async {
      await _base();
      return commit([
        Scr.crea('contatti/$coppiaAC', {
          'membri': [uidA, uidC],
          'mittente': uidA,
          'destinatario': uidC,
          'saluto': 'a' * 10000,
          'stato': 'inAttesa',
          'creataIl': server,
          'aggiornataIl': server,
          'chiusaDa': null,
          'chiusaIl': null,
        }),
        Scr.aggiorna('utenti/$uidA', {
          'richiesteGiorno': oggiUtc(),
          'richiesteNelGiorno': 1,
          'ultimaRichiesta': coppiaAC,
          'aggiornatoIl': server,
        }),
      ], tA);
    });
    _negato('AT15', 'nota di segnalazione di 10 000 caratteri', () async {
      await _base();
      return commit([
        Scr.crea('segnalazioni/s1', {
          'autore': uidA,
          'tipo': 'utente',
          'segnalato': uidB,
          'motivo': 'spam',
          'nota': 'a' * 10000,
          'chatId': null,
          'messaggioId': null,
          'testoMessaggio': null,
          'creataIl': server,
        }),
      ], tA);
    });
    _negato('AT15', 'messaggio di 10 000 caratteri', () async {
      await _chatAB();
      return commit(_invio(testo: 'a' * 10000), tA);
    });
    _negato('AT15', 'nome con 12 emoji composte famiglia (5 punti codice ciascuna) oltre il limite', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({
        'nomeVisualizzato': 'Pa${'👨\u200D👩\u200D👧' * 10}',
      });
    });

    // Filtro dei contatti: link, email, telefoni espliciti negati.
    for (final c in <String>[
      'mario@gmail.com',
      'www.sito.it',
      'HTTP://x.it',
      'chiamami 3331234567',
      'scrivi a mario\n@x',
    ]) {
      _negato(
        'AT15',
        'presentazione con contatto esplicito "${c.replaceAll('\n', r'\n')}"',
        () async {
          await _profilo(uidA);
          return _aggiornaProfilo({'presentazione': c});
        },
      );
    }

    // Camuffamenti: dopo la correzione di BUG-010 sono tutti negati
    // (filtro "il meglio possibile": stessa espressione nel client).
    final camuffati = <String, String>{
      'email a parole': 'mario chiocciola gmail punto com',
      'email con at': 'mario (at) gmail dot com',
      'telefono con spazi': 'tre tre tre 1 2 3 4 5 6 7',
      'telefono a gruppi': 'scrivimi 333 123 45 67',
      'cifre a parole': 'zero tre tre tre uno due tre',
      'link spezzato': 'h t t p s : / / x . it',
      'link con punto': 'sito dot it',
      'chiocciola fullwidth': 'mario＠gmail.com',
      'http fullwidth': 'ｈｔｔｐ://x.it',
      'telefono con cifre fullwidth': '３３３１２３４５６７',
      'telefono con trattini': '333-123-4567',
    };
    for (final e in camuffati.entries) {
      _negato(
        'AT15',
        'BUG-010: camuffamento "${e.key}" nella presentazione',
        () async {
          await _profilo(uidA);
          return _aggiornaProfilo({'presentazione': e.value});
        },
      );
    }
    _negato('AT15', 'BUG-010: saluto con telefono camuffato', () async {
      await _base();
      return commit([
        Scr.crea('contatti/$coppiaAC', {
          'membri': [uidA, uidC],
          'mittente': uidA,
          'destinatario': uidC,
          'saluto': 'chiamami al 333 123 45 67',
          'stato': 'inAttesa',
          'creataIl': server,
          'aggiornataIl': server,
          'chiusaDa': null,
          'chiusaIl': null,
        }),
        Scr.aggiorna('utenti/$uidA', {
          'richiesteGiorno': oggiUtc(),
          'richiesteNelGiorno': 1,
          'ultimaRichiesta': coppiaAC,
          'aggiornatoIl': server,
        }),
      ], tA);
    });
    // Testi normali che il filtro NON deve fermare (controllo dei falsi
    // positivi): poche cifre, "<3", parole che contengono "tre" o "sei".
    for (final ok in <String>[
      'Papà di 2 bimbi (3 e 5 anni), amo la bici <3',
      'Sei un papà? Treno, trekking e 12345 idee',
      'Abito in via Roma 12, nato nel 1980',
    ]) {
      _consentito('AT15', 'presentazione normale "$ok"', () async {
        await _profilo(uidA);
        return _aggiornaProfilo({'presentazione': ok});
      });
    }

    // Caratteri di controllo, bidi, invisibili, HTML e a capo nel nome:
    // negati dopo la correzione di BUG-010.
    final ostili = <String, String>{
      'carattere di controllo BEL': 'Mario\u0007Rossi',
      'NUL nel testo': 'Mario\u0000Rossi',
      'tabulazione': 'Mario\tRossi',
      'bidi RLO': 'Mario\u202Eissor',
      'bidi LRO': 'Mario\u202DRossi',
      'isolamento bidi RLI': 'Mario\u2067Rossi',
      'segno RLM': 'Mario\u200FRossi',
      'zero width space': 'Ma\u200Brio',
      'BOM': '\uFEFFMario',
      'HTML script': '<script>alert(1)</script>',
      'HTML img onerror': '<img src=x onerror=alert(1)>',
      'a capo nel nome': 'Mario\nRossi',
    };
    for (final e in ostili.entries) {
      _negato('AT15', 'BUG-010: nome con ${e.key}', () async {
        await _profilo(uidA);
        return _aggiornaProfilo({'nomeVisualizzato': e.value});
      });
    }
    _consentito(
      'AT15',
      'nome con emoji composte (famiglia, ZWJ ammesso)',
      () async {
        await _profilo(uidA);
        return _aggiornaProfilo({
          'nomeVisualizzato': 'Papa 👨\u200D👩\u200D👧',
        });
      },
    );
    _negato('AT15', 'BUG-010: presentazione con RLO', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'presentazione': 'Ciao \u202Egnp.exe'});
    });
    _negato('AT15', 'BUG-010: presentazione con tag HTML', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'presentazione': 'ciao <b onclick=x>a</b>'});
    });
    _negato('AT15', 'BUG-010: citta con zero width space', () async {
      await _profilo(uidA);
      return _aggiornaProfilo({'citta': 'Mi\u200Blano'});
    });
    _negato('AT15', 'BUG-010: nota di segnalazione con RLO', () async {
      await _base();
      return commit([
        Scr.crea('segnalazioni/s1', {
          'autore': uidA,
          'tipo': 'utente',
          'segnalato': uidB,
          'motivo': 'altro',
          'nota': 'vedi \u202Eexe.gpj',
          'chatId': null,
          'messaggioId': null,
          'testoMessaggio': null,
          'creataIl': server,
        }),
      ], tA);
    });
    _negato(
      'AT15',
      'BUG-010: messaggio fatto solo di caratteri invisibili (U+200B)',
      () async {
        await _chatAB();
        return commit(_invio(testo: '\u200B\u200B\u200B'), tA);
      },
    );
    _negato('AT15', 'BUG-010: messaggio fatto solo di ZWJ', () async {
      await _chatAB();
      return commit(_invio(testo: '\u200D\u200D'), tA);
    });
    _negato('AT15', 'BUG-010: messaggio con RLO', () async {
      await _chatAB();
      return commit(_invio(testo: 'apri \u202Egnp.exe'), tA);
    });
    _negato('AT15', 'BUG-010: messaggio con NUL', () async {
      await _chatAB();
      return commit(_invio(testo: 'ciao\u0000'), tA);
    });
    _at('AT15', 'messaggio con HTML e link è ACCETTATO e conservato alla lettera (i link nei messaggi sono ammessi, Flutter non interpreta l\'HTML)', () async {
      await _chatAB();
      const testo =
          '<b onclick=x>ciao</b> http://x.it 👨\u200D👩\u200D👧 a capo\nok';
      final s = await commit(_invio(testo: testo), tA);
      expect(s, 200, reason: ultimaRisposta);
      final salvato = (await _doc(
        'chat/$coppiaAB/messaggi/m1',
      ))['testo']!['stringValue'];
      expect(salvato, testo);
    });
    _at('AT15', 'nome con HTML negato: il documento resta identico (stessi campi, stesso nome)', () async {
      await _profilo(uidA);
      final prima = await _doc('profili/$uidA');
      expect(
        await _aggiornaProfilo({'nomeVisualizzato': '<script>x</script>'}),
        403,
      );
      final dopo = await _doc('profili/$uidA');
      expect(dopo, prima);
      expect(dopo['sospeso'], {'booleanValue': false});
    });
  });

  // ===================================================================
  group('AT16 triangolazione della posizione', () {
    _at(
      'AT16',
      'la query espone la sola cella di 5 caratteri e nessuna coordinata',
      () async {
        await _profilo(uidA, visibile: false);
        await _profilo(uidB);
        final r = await _runQuery([
          ..._tre(),
          _filtro('geohash', 'IN', ['u0nd9']),
        ], tA);
        expect(r.$1, 200);
        final campi = (jsonDecode(r.$2) as List)
            .where((e) => (e as Map).containsKey('document'))
            .map((e) => (e['document']['fields'] as Map).keys.toSet())
            .first;
        for (final vietato in [
          'lat',
          'lng',
          'lon',
          'latitudine',
          'longitudine',
          'posizione',
          'coordinate',
          'email',
          'indirizzo',
        ]) {
          expect(campi, isNot(contains(vietato)));
        }
        expect(campi, contains('geohash'));
      },
    );
    _at('AT16', 'cambiando cella di A (dopo 24 h) la cella di B restituita resta la stessa', () async {
      await _profilo(uidB);
      await _profilo(uidA, visibile: false);
      final q = [
        ..._tre(),
        _filtro('geohash', 'IN', ['u0nd9', 'u0ndd', 'u0ndc', 'u0nde']),
      ];
      final prima = await _runQuery(q, tA);
      expect(
        await _aggiornaProfilo({'geohash': 'u0ndd', 'visibile': false}),
        200,
        reason: ultimaRisposta,
      );
      final dopo = await _runQuery(q, tA);
      String cella(String c) =>
          RegExp(r'"geohash":\s*\{\s*"stringValue":\s*"([^"]+)"')
              .firstMatch(c)!
              .group(1)!;
      expect(cella(prima.$2), 'u0nd9');
      expect(cella(dopo.$2), 'u0nd9');
    });
    _negato(
      'AT16',
      'secondo spostamento di A entro 24 h per triangolare B',
      () async {
        await _profilo(uidB);
        await _profilo(uidA, visibile: false);
        expect(await _aggiornaProfilo({'geohash': 'u0ndd'}), 200);
        return _aggiornaProfilo({'geohash': 'u0ndc'}, identita: true);
      },
    );
    _negato('AT16', 'spostamento di A con identitaCambiataIl lasciato invariato (aggira l\'attesa)', () async {
      await _profilo(uidA, visibile: false);
      return _aggiornaProfilo({'geohash': 'u0ndd', 'zonaCambiataIl': _t0});
    });
    _negato(
      'AT16',
      'precisione maggiore di 5 caratteri (geohash di 7)',
      () async {
        await _profilo(uidA);
        return _aggiornaProfilo({'geohash': 'u0nd9bc'});
      },
    );
    _at('AT16', 'limite: un profilo NUOVO nasce in una cella arbitraria (scansione del Paese a una zona ogni 24 h per account)', () async {
      // Documenta la superficie residua di SEC-001: la cella propria si sceglie
      // alla creazione e si può cambiare una volta ogni 24 h.
      final dati = {
        ..._datiProfilo(nome: 'Papa A', geohash: 'sr2yk', visibile: false),
        'creatoIl': server,
        'aggiornatoIl': server,
        'identitaCambiataIl': server,
        'zonaCambiataIl': server,
      };
      expect(
        await commit([Scr.crea('profili/$uidA', dati)], tA),
        200,
        reason: ultimaRisposta,
      );
      await _profilo(uidB, geohash: 'sr2yk');
      final r = await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['sr2yk']),
      ], tA);
      expect(r.$1, 200);
      expect(_idProfili(r.$2), contains(uidB));
    });
    _at('AT16', 'celle di profili visibili ma lontane dall\'area di A (oltre 29 km, BUG-014) restano invisibili anche a celle adiacenti', () async {
      await _profilo(uidA, visibile: false);
      await _profilo(uidB, geohash: 'u0nj9'); // circa 50 km
      final r = await _runQuery([
        ..._tre(),
        _filtro('geohash', 'IN', ['u0nj9']),
      ], tA);
      expect(r.$1, 403);
    });
  });

  // ===================================================================
  group('AT17 enumerazione', () {
    _at('AT17', 'residuo SEC-011: registrazione con email esistente risponde EMAIL_EXISTS (rivela l\'iscrizione)', () async {
      await em.creaUtente('papa@esempio.it');
      final r = await em.registraAuth('papa@esempio.it', 'Password1');
      expect(r.stato, 400);
      expect(r.testo, contains('EMAIL_EXISTS'));
    });
    _at('AT17', 'recupero password con email inesistente: l\'emulatore risponde 200 o 400 e non emette alcun codice', () async {
      await em.creaUtente('papa@esempio.it');
      final r = await em.inviaResetAuth('nessuno@esempio.it');
      expect(r.stato, anyOf(200, 400));
      expect(
        await em.codiciPer('nessuno@esempio.it', 'PASSWORD_RESET'),
        isEmpty,
      );
    });
    _at('AT17', 'nota: sull\'emulatore l\'accesso distingue EMAIL_NOT_FOUND da INVALID_PASSWORD; sul progetto reale va attiva la protezione dall\'enumerazione (azione di Bruno)', () async {
      await em.creaUtente('papa@esempio.it');
      final sbagliata = await em.accediAuth('papa@esempio.it', 'Sbagliata1');
      final inesistente = await em.accediAuth(
        'nessuno@esempio.it',
        'Password1',
      );
      expect(sbagliata.stato, 400);
      expect(inesistente.stato, 400);
    });
    _at('AT17', 'fetchSignInMethods (createAuthUri) sull\'emulatore elenca i metodi di un\'email registrata', () async {
      await em.creaUtente('papa@esempio.it');
      Future<Map> uri(String email) async {
        final r = await http(
          'POST',
          Uri.http(
            '${em.hostEmulatori}:${em.portaAuth}',
            '/identitytoolkit.googleapis.com/v1/accounts:createAuthUri',
            {'key': 'demo-api-key'},
          ),
          corpo: {'identifier': email, 'continueUri': 'http://localhost'},
        );
        return jsonDecode(r.$2) as Map;
      }

      final si = await uri('papa@esempio.it');
      final no = await uri('nessuno@esempio.it');
      // Documentato: nel cloud l'esito dipende dalla protezione dall'enumerazione.
      expect(si['registered'], isNot(equals(no['registered'])));
    });
    _at('AT17', 'uid casuali: get di profili/utenti/chat inesistenti e di esistenti protetti danno la stessa risposta (403)', () async {
      await _base();
      await _profilo(uidB, visibile: false);
      final esistenteNascosto = await leggiDoc('profili/$uidB', tA);
      final inesistente = await leggiDoc('profili/uidCasuale123', tA);
      final utenteEsistente = await leggiDoc('utenti/$uidB', tA);
      final utenteInesistente = await leggiDoc('utenti/uidCasuale123', tA);
      expect([esistenteNascosto, inesistente], [403, 403]);
      expect([utenteEsistente, utenteInesistente], [403, 403]);
    });
    _at('AT17', 'contatti/blocchi inesistenti tra altri uid: stessa risposta (403) di quelli esistenti', () async {
      await _chatAB();
      final esiste = await leggiDoc('contatti/$coppiaAB', tC);
      final manca = await leggiDoc('contatti/utenteB_utenteZ', tC);
      expect([esiste, manca], [403, 403]);
    });
    _at('AT17', 'elenco di utenti o profili senza filtri: negato', () async {
      await _base();
      expect((await _runQuery(const [], tA)).$1, 403);
      expect(await interrogaColl('utenti', tA, limit: 50), 403);
    });
  });
}
