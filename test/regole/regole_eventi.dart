// Regole degli eventi RE1-RE26 (specifica eventi.md §8, P5.2), provate contro
// l'emulatore Firestore via REST. Consentito = HTTP 200, negato = HTTP 403
// esatti (un 400/404/409 inatteso è un errore del test, non un "negato").
//
// Le transazioni T1-T8 dell'app sono qui riprodotte con batch (`:commit`) e,
// per RE10, con vere transazioni (`:beginTransaction` + lettura + commit).
// Le date "speciali" (evento iniziato, finito, vecchio di 8 giorni) si
// preparano con l'accesso amministrativo, che salta le regole.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'aiuti_m3_m4.dart';
import 'emulatore.dart';

const String _e = 'ev1';
const String _chatE = 'chat/evento_ev1';
const Punto _duomo = Punto(45.4642, 9.1900);
const Punto _brera = Punto(45.4720, 9.1880);

String _tok(String uid) => token(uid);

/// Profili A, B, C e documenti `utenti` (con contatore eventi opzionale per A).
Future<void> _base({DateTime? giornoA, int? contatoreA}) async {
  for (final u in [uidA, uidB, uidC]) {
    await profiloAdmin(u);
    await adminScrivi('utenti/$u', {
      'maggiorenne': true,
      'maggiorenneDichiaratoIl': fa(giorni: 2),
      'informativaVersione': '2027-01-eventi-provvisoria',
      'informativaAccettataIl': fa(giorni: 2),
      'terminiVersione': '2026-12-provvisori',
      'terminiAccettatiIl': fa(giorni: 2),
      'creatoIl': fa(giorni: 2),
      'aggiornatoIl': fa(giorni: 2),
      if (u == uidA && giornoA != null) ...{
        'eventiGiorno': giornoA,
        'eventiNelGiorno': contatoreA ?? 0,
        'ultimoEvento': 'vecchio',
      },
    });
  }
}

/// Campi di un evento valido (T1). I tempi sono relativi a "ora".
Map<String, Object?> _campi({
  String org = uidA,
  int numero = 1,
  int max = 10,
  Object? creatoIl = server,
  Object? aggiornatoIl = server,
  DateTime? inizio,
  DateTime? fine,
  String stato = 'attivo',
  Map<String, Object?> cambi = const {},
}) {
  final i = inizio ?? ora().add(const Duration(days: 3));
  final c = <String, Object?>{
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
    'geohash4': 'u0nd',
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
  c.removeWhere((_, v) => v == togli);
  return c;
}

/// T1 completo di [chi]: evento, partecipazione, chat e contatore.
List<Scr> _t1({
  String id = _e,
  String chi = uidA,
  int fatti = 0,
  Map<String, Object?> cambi = const {},
  Map<String, Object?> cambiContatore = const {},
  bool senzaPartecipante = false,
  bool senzaChat = false,
  bool senzaContatore = false,
  Map<String, Object?> cambiPartecipante = const {},
  Map<String, Object?> cambiChat = const {},
}) => [
  Scr.crea('eventi/$id', _campi(org: chi, cambi: cambi)),
  if (!senzaPartecipante)
    Scr.crea('eventi/$id/partecipanti/$chi', {
      'uid': chi,
      'iscrittoIl': server,
      ...cambiPartecipante,
    }),
  if (!senzaChat)
    Scr.crea('chat/evento_$id', {
      'tipo': 'evento',
      'evento': id,
      'ultimoMessaggio': null,
      'creataIl': server,
      ...cambiChat,
    }),
  if (!senzaContatore)
    Scr.aggiorna('utenti/$chi', {
      'eventiGiorno': oggiUtc(),
      'eventiNelGiorno': fatti + 1,
      'ultimoEvento': id,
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
  Map<String, Object?> cambi = const {},
}) async {
  final p = partecipanti ?? [org];
  final i = inizio ?? ora().add(const Duration(days: 3));
  await adminScrivi(
    'eventi/$id',
    _campi(
      org: org,
      numero: numero ?? p.length,
      max: max,
      creatoIl: fa(giorni: 1),
      aggiornatoIl: fa(giorni: 1),
      inizio: i,
      fine: fine ?? i.add(const Duration(hours: 2)),
      stato: stato,
      cambi: cambi,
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

/// Evento iniziato da 1 ora, in corso (fine tra 1 ora).
Future<void> _eventoInCorso({List<String>? partecipanti}) => _eventoAdmin(
  partecipanti: partecipanti,
  inizio: fa(ore: 1),
  fine: ora().add(const Duration(hours: 1)),
);

/// Evento finito da [ore] ore (inizio 2 ore prima della fine).
Future<void> _eventoFinito(
  int ore, {
  List<String>? partecipanti,
  String stato = 'attivo',
}) => _eventoAdmin(
  partecipanti: partecipanti,
  inizio: fa(ore: ore + 2),
  fine: fa(ore: ore),
  stato: stato,
);

/// T2: aggiunge [uid] con numero [nuovo].
List<Scr> _t2(String uid, int nuovo, {bool senzaPartecipante = false}) => [
  Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': nuovo}),
  if (!senzaPartecipante)
    Scr.crea('eventi/$_e/partecipanti/$uid', {
      'uid': uid,
      'iscrittoIl': server,
    }),
];

/// T3: [uid] si ritira, numero [nuovo].
List<Scr> _t3(String uid, int nuovo) => [
  Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': nuovo}),
  Scr.cancella('eventi/$_e/partecipanti/$uid'),
];

/// T6: l'organizzatore toglie [uid] (bloccato), numero [nuovo]. Con
/// `ultimoRimosso` le regole sanno quale partecipazione cercare (BUG-015).
List<Scr> _t6(String uid, int nuovo) => [
  Scr.aggiorna('eventi/$_e', {
    'numeroPartecipanti': nuovo,
    'ultimoRimosso': uid,
  }),
  Scr.cancella('eventi/$_e/partecipanti/$uid'),
];

/// Invio di un messaggio nella chat dell'evento (T7).
List<Scr> _invio(
  String chi, {
  String id = 'm1',
  String testo = 'Ci vediamo alle quattro',
  Map<String, Object?> cambiUltimo = const {},
  Map<String, Object?> cambiChat = const {},
  bool senzaChat = false,
}) => [
  Scr.crea('$_chatE/messaggi/$id', {
    'autore': chi,
    'testo': testo,
    'inviatoIl': server,
  }),
  if (!senzaChat)
    Scr.aggiorna(_chatE, {
      'ultimoMessaggio': {
        'id': id,
        'autore': chi,
        'testo': testo,
        'inviatoIl': server,
        ...cambiUltimo,
      },
      ...cambiChat,
    }),
];

// SEC-014 (fix/P5-sicurezza): la query dell'app filtra anche le celle
// dell'area (`geohash4 in [...]`) e `inizio >=` adesso; senza questi filtri
// le regole la negano (vedi regole_sicurezza_p5.dart).
Future<int> _query(String tok, {int? limit, bool filtraStato = true}) =>
    interrogaColl(
      'eventi',
      tok,
      filtri: [
        ('geohash4', 'IN', ['u0nd']),
        if (filtraStato) ('stato', 'EQUAL', 'attivo'),
        ('inizio', 'GREATER_THAN_OR_EQUAL', ora()),
      ],
      limit: limit,
    );

Future<Map<String, dynamic>> _doc(String percorso) async {
  final (s, corpo) = await http(
    'GET',
    Uri.http('$hostEmulatori:$portaFirestore', '/v1/$radice/$percorso'),
    token: admin,
  );
  expect(s, 200, reason: 'lettura $percorso: $corpo');
  return (jsonDecode(corpo) as Map<String, dynamic>)['fields']
      as Map<String, dynamic>;
}

Future<int> _contaPartecipanti() async {
  final (s, corpo) = await http(
    'GET',
    Uri.http(
      '$hostEmulatori:$portaFirestore',
      '/v1/$radice/eventi/$_e/partecipanti',
    ),
    token: admin,
  );
  expect(s, 200);
  final j = jsonDecode(corpo) as Map<String, dynamic>;
  return (j['documents'] as List? ?? []).length;
}

// ---------- Transazioni vere (RE10) ----------

Uri _fs(String percorso) =>
    Uri.http('$hostEmulatori:$portaFirestore', percorso);

/// T2 come la fa l'app: transazione che LEGGE l'evento, calcola il +1 e
/// scrive. Su ABORTED (409) ripete tutto, come l'SDK; restituisce l'esito
/// dell'ultimo tentativo. [barriera] fa leggere tutti prima di scrivere.
Future<int> _t2Transazione(
  String uid,
  Future<void> Function()? barriera,
) async {
  final tok = _tok(uid);
  var primo = true;
  for (var tentativo = 0; tentativo < 40; tentativo++) {
    if (tentativo > 0) {
      await Future<void>.delayed(
        Duration(
          milliseconds: 20 + (uid.hashCode.abs() % 7) * 15 + tentativo * 10,
        ),
      );
    }
    final (sb, cb) = await http(
      'POST',
      _fs('/v1/$radice:beginTransaction'),
      corpo: <String, Object?>{},
      token: tok,
    );
    if (sb != 200) return sb;
    final tx = (jsonDecode(cb) as Map<String, dynamic>)['transaction'];
    final (sl, cl) = await http(
      'POST',
      _fs('/v1/$radice:batchGet'),
      corpo: {
        'documents': ['$radice/eventi/$_e'],
        'transaction': tx,
      },
      token: tok,
    );
    if (sl != 200) return sl;
    final righe = jsonDecode(cl) as List;
    final campi = (righe.first['found']['fields']) as Map<String, dynamic>;
    final n = int.parse(campi['numeroPartecipanti']['integerValue'] as String);
    if (primo && barriera != null) await barriera();
    primo = false;
    final (sc, _) = await http(
      'POST',
      _fs('/v1/$radice:commit'),
      corpo: {
        'writes': _t2(uid, n + 1).map((s) => s.json()).toList(),
        'transaction': tx,
      },
      token: tok,
    );
    if (sc != 200) {
      // Transazione fallita: la si chiude, altrimenti trattiene il blocco.
      await http(
        'POST',
        _fs('/v1/$radice:rollback'),
        corpo: {'transaction': tx},
        token: tok,
      );
    }
    if (sc == 409) continue; // ABORTED: si rilegge e si riprova
    return sc;
  }
  return 409;
}

/// T2 con concorrenza ottimistica: legge il numero, scrive +1 e, se un
/// altro è passato prima (403 perché il numero letto è stantio), rilegge.
/// Si ferma quando l'evento è pieno: l'ultimo tentativo deve dare 403.
Future<int> _t2Ottimistica(String uid) async {
  final tok = _tok(uid);
  var ultimo = 0;
  for (var i = 0; i < 120; i++) {
    final (s, c) = await http('GET', _fs('/v1/$radice/eventi/$_e'), token: tok);
    if (s != 200) return s;
    final f =
        (jsonDecode(c) as Map<String, dynamic>)['fields']
            as Map<String, dynamic>;
    final n = int.parse(f['numeroPartecipanti']['integerValue'] as String);
    final max = int.parse(f['maxPartecipanti']['integerValue'] as String);
    ultimo = await commit(_t2(uid, n + 1), tok);
    if (ultimo == 200 || (n >= max && ultimo != 409)) return ultimo;
    if (ultimo == 409) {
      // ABORTED: contesa sul blocco dell'emulatore, non una regola.
      await Future<void>.delayed(Duration(milliseconds: 30 + (i % 5) * 20));
    }
  }
  return ultimo;
}

// ---------- Casi ----------

void definisciRegoleEventi() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  // ===== RE1 =====
  group('RE1 creazione', () {
    casoRegola(
      'RE1',
      'A verificato con profilo completo crea un evento (T1)',
      Esito.consentito,
      () async {
        await _base();
        return commit(_t1(), tA);
      },
    );
    casoRegola(
      'RE1',
      'T1 con luogo/tempi ai limiti (inizio +61 min, durata 12 h)',
      Esito.consentito,
      () async {
        await _base();
        final i = ora().add(const Duration(minutes: 61));
        return commit(
          _t1(cambi: {'inizio': i, 'fine': i.add(const Duration(hours: 12))}),
          tA,
        );
      },
    );
  });

  // ===== RE2 =====
  group('RE2 tempi', () {
    Map<String, Object?> tempi(Duration inizio, Duration durata) {
      final i = ora().add(inizio);
      return {'inizio': i, 'fine': i.add(durata)};
    }

    casoRegola('RE2', 'inizio tra 30 minuti', Esito.negato, () async {
      await _base();
      return commit(
        _t1(
          cambi: tempi(const Duration(minutes: 30), const Duration(hours: 2)),
        ),
        tA,
      );
    });
    casoRegola('RE2', 'inizio tra 91 giorni', Esito.negato, () async {
      await _base();
      return commit(
        _t1(cambi: tempi(const Duration(days: 91), const Duration(hours: 2))),
        tA,
      );
    });
    casoRegola(
      'RE2',
      'fine a meno di 30 minuti dall\'inizio',
      Esito.negato,
      () async {
        await _base();
        return commit(
          _t1(
            cambi: tempi(const Duration(days: 2), const Duration(minutes: 20)),
          ),
          tA,
        );
      },
    );
    casoRegola('RE2', 'fine oltre 12 ore dall\'inizio', Esito.negato, () async {
      await _base();
      return commit(
        _t1(cambi: tempi(const Duration(days: 2), const Duration(hours: 13))),
        tA,
      );
    });
    casoRegola('RE2', 'fine prima dell\'inizio', Esito.negato, () async {
      await _base();
      return commit(
        _t1(cambi: tempi(const Duration(days: 2), const Duration(hours: -1))),
        tA,
      );
    });
  });

  // ===== RE3 =====
  group('RE3 contenuti', () {
    void nega(String desc, Map<String, Object?> cambi) {
      casoRegola('RE3', desc, Esito.negato, () async {
        await _base();
        return commit(_t1(cambi: cambi), tA);
      });
    }

    nega('titolo di 4 caratteri', {'titolo': 'Ciao'});
    nega('titolo di 81 caratteri', {'titolo': 'T' * 81});
    nega('descrizione con un link', {
      'descrizione': 'Maggiori dettagli su www.esempio.it per tutti',
    });
    nega('descrizione con http', {
      'descrizione': 'Iscrivetevi su http://esempio.it entro domani',
    });
    nega('descrizione con un\'email', {
      'descrizione': 'Scrivetemi a mario@esempio.it per info',
    });
    nega('titolo con un numero di telefono', {'titolo': 'Chiama 3331234567'});
    nega('descrizione troppo corta', {'descrizione': 'Breve'});
    nega('maxPartecipanti 1', {'maxPartecipanti': 1});
    nega('maxPartecipanti 31', {'maxPartecipanti': 31});
    nega('luogoPubblicoConfermato false', {'luogoPubblicoConfermato': false});
    nega('campo foto', {'foto': 'eventi/ev1/foto.jpg'});
    nega('campo sconosciuto', {'extra': 'x'});
    nega('stato annullato alla creazione', {'stato': 'annullato'});
    nega('conBambini false con fasce', {
      'conBambini': false,
      'fasceBambini': ['3-5'],
    });
    nega('gratuito con nota costo', {'gratuito': true, 'notaCosto': '5 euro'});
    nega('geohash4 non valido', {'geohash4': 'ABCD'});
    nega('luogo non è un punto', {'luogo': 'Milano'});
    nega('a capo nel titolo', {'titolo': 'Partita\nal parco'});
    nega('tag HTML nella descrizione', {
      'descrizione': 'Venite <b>tutti</b> al parco',
    });
    nega('creatoIl non è l\'ora del server', {'creatoIl': togli});
    casoRegola(
      'RE3',
      'maxPartecipanti 30 (limite)',
      Esito.consentito,
      () async {
        await _base();
        return commit(_t1(cambi: {'maxPartecipanti': 30}), tA);
      },
    );
    casoRegola('RE3', 'maxPartecipanti 2 (limite)', Esito.consentito, () async {
      await _base();
      return commit(_t1(cambi: {'maxPartecipanti': 2}), tA);
    });
  });

  // ===== RE4 =====
  group('RE4 coerenza del T1', () {
    casoRegola(
      'RE4',
      'organizzatore diverso da chi scrive',
      Esito.negato,
      () async {
        await _base();
        return commit(
          _t1(cambi: {'organizzatore': uidB}, cambiPartecipante: {'uid': uidA}),
          tA,
        );
      },
    );
    casoRegola(
      'RE4',
      'numeroPartecipanti 2 alla creazione',
      Esito.negato,
      () async {
        await _base();
        return commit(_t1(cambi: {'numeroPartecipanti': 2}), tA);
      },
    );
    casoRegola(
      'RE4',
      'numeroPartecipanti 0 alla creazione',
      Esito.negato,
      () async {
        await _base();
        return commit(_t1(cambi: {'numeroPartecipanti': 0}), tA);
      },
    );
    casoRegola('RE4', 'senza partecipanti/A', Esito.negato, () async {
      await _base();
      return commit(_t1(senzaPartecipante: true), tA);
    });
    casoRegola('RE4', 'senza chat/evento_{id}', Esito.negato, () async {
      await _base();
      return commit(_t1(senzaChat: true), tA);
    });
    casoRegola('RE4', 'senza il contatore', Esito.negato, () async {
      await _base();
      return commit(_t1(senzaContatore: true), tA);
    });
    casoRegola(
      'RE4',
      'partecipazione con il campo presenza',
      Esito.negato,
      () async {
        await _base();
        return commit(_t1(cambiPartecipante: {'presenza': true}), tA);
      },
    );
    casoRegola(
      'RE4',
      'chat con un ultimoMessaggio già pieno',
      Esito.negato,
      () async {
        await _base();
        return commit(
          _t1(
            cambiChat: {
              'ultimoMessaggio': {
                'id': 'x',
                'autore': uidA,
                'testo': 'finto',
                'inviatoIl': fa(ore: 1),
              },
            },
          ),
          tA,
        );
      },
    );
    casoRegola(
      'RE4',
      'chat evento_{id} di un altro evento',
      Esito.negato,
      () async {
        await _base();
        return commit(_t1(cambiChat: {'evento': 'altro'}), tA);
      },
    );
    casoRegola(
      'RE4',
      'B crea la chat dell\'evento di A',
      Esito.negato,
      () async {
        await _base();
        return commit([
          Scr.crea(_chatE, {
            'tipo': 'evento',
            'evento': _e,
            'ultimoMessaggio': null,
            'creataIl': server,
          }),
        ], tB);
      },
    );
    casoRegola(
      'RE4',
      'T1 senza il contatore ma con id evento diverso',
      Esito.negato,
      () async {
        await _base();
        return commit(_t1(cambiContatore: {'ultimoEvento': 'altro'}), tA);
      },
    );
  });

  // ===== RE5 =====
  group('RE5 profilo non idoneo', () {
    casoRegola('RE5', 'profilo nascosto', Esito.negato, () async {
      await _base();
      await profiloAdmin(uidA, visibile: false);
      return commit(_t1(), tA);
    });
    casoRegola('RE5', 'profilo sospeso', Esito.negato, () async {
      await _base();
      await profiloAdmin(uidA, sospeso: true);
      return commit(_t1(), tA);
    });
    casoRegola('RE5', 'profilo incompleto', Esito.negato, () async {
      await _base();
      await profiloAdmin(uidA, completo: false);
      return commit(_t1(), tA);
    });
    casoRegola('RE5', 'email non verificata', Esito.negato, () async {
      await _base();
      return commit(_t1(), tANonVerificato);
    });
    casoRegola('RE5', 'senza profilo', Esito.negato, () async {
      await _base();
      await adminCancella('profili/$uidA');
      return commit(_t1(), tA);
    });
    casoRegola('RE5', 'senza token (non autenticato)', Esito.negato, () async {
      await _base();
      return commit(_t1(), null);
    });
  });

  // ===== RE6 =====
  group('RE6 limite di 3 eventi al giorno', () {
    casoRegola(
      'RE6',
      'quarto evento nello stesso giorno UTC',
      Esito.negato,
      () async {
        await _base(giornoA: oggiUtc(), contatoreA: 3);
        return commit(_t1(fatti: 3), tA);
      },
    );
    casoRegola(
      'RE6',
      'terzo evento nello stesso giorno',
      Esito.consentito,
      () async {
        await _base(giornoA: oggiUtc(), contatoreA: 2);
        return commit(_t1(fatti: 2), tA);
      },
    );
    casoRegola(
      'RE6',
      'il giorno dopo (contatore a 3 di ieri) torna 1',
      Esito.consentito,
      () async {
        await _base(
          giornoA: oggiUtc().subtract(const Duration(days: 1)),
          contatoreA: 3,
        );
        return commit(_t1(fatti: 0), tA);
      },
    );
    casoRegola(
      'RE6',
      'contatore di ieri a 3 non si somma: 4 oggi',
      Esito.negato,
      () async {
        await _base(
          giornoA: oggiUtc().subtract(const Duration(days: 1)),
          contatoreA: 3,
        );
        return commit(_t1(fatti: 3), tA);
      },
    );
    casoRegola(
      'RE6',
      'contatore azzerato a mano (gira indietro)',
      Esito.negato,
      () async {
        await _base(giornoA: oggiUtc(), contatoreA: 3);
        return commit(_t1(fatti: 0), tA);
      },
    );
    casoRegola(
      'RE6',
      'contatore aumentato di 2 con un solo evento',
      Esito.negato,
      () async {
        await _base(giornoA: oggiUtc(), contatoreA: 0);
        return commit(_t1(fatti: 1), tA);
      },
    );
    casoRegola(
      'RE6',
      'due eventi nello stesso batch con un solo +1',
      Esito.negato,
      () async {
        await _base();
        return commit([
          ..._t1(id: 'ev1'),
          ..._t1(id: 'ev2', senzaContatore: true),
        ], tA);
      },
    );
    casoRegola(
      'RE6',
      'quarto evento aggirato con un giorno nel futuro',
      Esito.negato,
      () async {
        await _base(giornoA: oggiUtc(), contatoreA: 3);
        return commit(
          _t1(
            fatti: 3,
            cambiContatore: {
              'eventiGiorno': oggiUtc().add(const Duration(days: 1)),
              'eventiNelGiorno': 1,
            },
          ),
          tA,
        );
      },
    );
    casoRegola(
      'RE6',
      'contatore con un numero in stringa',
      Esito.negato,
      () async {
        await _base(giornoA: oggiUtc(), contatoreA: 3);
        return commit(_t1(cambiContatore: {'eventiNelGiorno': '1'}), tA);
      },
    );
  });

  // ===== RE7 =====
  group('RE7 lettura', () {
    casoRegola(
      'RE7',
      'B verificato legge l\'evento di A',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        return leggiDoc('eventi/$_e', tB);
      },
    );
    casoRegola('RE7', 'blocco A->B: B non legge', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      await bloccoAdmin(uidA, uidB);
      return leggiDoc('eventi/$_e', tB);
    });
    casoRegola('RE7', 'blocco B->A: B non legge', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      await bloccoAdmin(uidB, uidA);
      return leggiDoc('eventi/$_e', tB);
    });
    casoRegola(
      'RE7',
      'blocco con A: A legge comunque il suo evento',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        await bloccoAdmin(uidA, uidB);
        return leggiDoc('eventi/$_e', tA);
      },
    );
    casoRegola(
      'RE7',
      'blocco tra B e C non impedisce a C di leggere',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        await bloccoAdmin(uidB, uidC);
        return leggiDoc('eventi/$_e', tC);
      },
    );
    casoRegola('RE7', 'email non verificata: negato', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return leggiDoc('eventi/$_e', token(uidB, verificato: false));
    });
    casoRegola('RE7', 'senza token: negato', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return leggiDoc('eventi/$_e', null);
    });
    casoRegola('RE7', 'evento rimosso: B non lo legge', Esito.negato, () async {
      await _base();
      await _eventoAdmin(stato: 'rimosso');
      return leggiDoc('eventi/$_e', tB);
    });
    casoRegola(
      'RE7',
      'evento rimosso: A lo legge ancora',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(stato: 'rimosso');
        return leggiDoc('eventi/$_e', tA);
      },
    );
    casoRegola(
      'RE7',
      'evento annullato: B lo legge (storico)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(stato: 'annullato');
        return leggiDoc('eventi/$_e', tB);
      },
    );
  });

  // ===== RE8 =====
  group('RE8 query', () {
    casoRegola('RE8', 'query attivi con limit 20', Esito.consentito, () async {
      await _base();
      await _eventoAdmin();
      return _query(tB, limit: 20);
    });
    casoRegola('RE8', 'query attivi con limit 50', Esito.consentito, () async {
      await _base();
      await _eventoAdmin();
      return _query(tB, limit: 50);
    });
    casoRegola('RE8', 'query senza limit', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return _query(tB);
    });
    casoRegola('RE8', 'query con limit 51', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return _query(tB, limit: 51);
    });
    casoRegola(
      'RE8',
      'query senza il filtro stato == attivo',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return _query(tB, limit: 20, filtraStato: false);
      },
    );
    casoRegola(
      'RE8',
      'query con filtro stato == rimosso',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(stato: 'rimosso');
        return interrogaColl(
          'eventi',
          tB,
          filtri: [
            ('geohash4', 'IN', ['u0nd']),
            ('stato', 'EQUAL', 'rimosso'),
            ('inizio', 'GREATER_THAN_OR_EQUAL', ora()),
          ],
          limit: 20,
        );
      },
    );
    casoRegola('RE8', 'query senza verifica email', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return _query(token(uidB, verificato: false), limit: 20);
    });
  });

  // ===== RE9 =====
  group('RE9 partecipazione', () {
    casoRegola(
      'RE9',
      'B partecipa a un evento attivo, futuro, non pieno',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        return commit(_t2(uidB, 2), tB);
      },
    );
    casoRegola(
      'RE9',
      'B prende l\'ultimo posto (max 2)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(max: 2);
        return commit(_t2(uidB, 2), tB);
      },
    );
    casoRegola(
      'RE9',
      'blocco tra B e C (non organizzatore) non impedisce',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        await bloccoAdmin(uidB, uidC);
        return commit(_t2(uidC, 2), tC);
      },
    );
  });

  // ===== RE10 =====
  group('RE10 concorrenza', () {
    test(
      'RE10: due transazioni T2 sull\'ultimo posto, uno solo entra',
      () async {
        if (motivoSalto != null) {
          markTestSkipped(motivoSalto!);
          return;
        }
        await pulisci();
        await _base();
        await _eventoAdmin(max: 2);
        var arrivati = 0;
        final tutti = Completer<void>();
        Future<void> barriera() async {
          if (++arrivati == 2) tutti.complete();
          await tutti.future.timeout(
            const Duration(seconds: 5),
            onTimeout: () {},
          );
        }

        final esiti = await Future.wait([
          _t2Transazione(uidB, barriera),
          _t2Transazione(uidC, barriera),
        ]);
        expect(esiti.where((s) => s == 200).length, 1, reason: 'esiti $esiti');
        expect(esiti.where((s) => s == 403).length, 1, reason: 'esiti $esiti');
        final campi = await _doc('eventi/$_e');
        expect(campi['numeroPartecipanti']['integerValue'], '2');
        expect(await _contaPartecipanti(), 2);
      },
    );

    test(
      'RE10: due scritture stantie (numero letto 1) sull\'ultimo posto',
      () async {
        if (motivoSalto != null) {
          markTestSkipped(motivoSalto!);
          return;
        }
        await pulisci();
        await _base();
        await _eventoAdmin(max: 2);
        final esiti = await Future.wait([
          commit(_t2(uidB, 2), tB),
          commit(_t2(uidC, 2), tC),
        ]);
        expect(esiti.where((s) => s == 200).length, 1, reason: 'esiti $esiti');
        expect(esiti.where((s) => s == 403).length, 1, reason: 'esiti $esiti');
        expect(await _contaPartecipanti(), 2);
      },
    );

    test('RE10: 12 richieste parallele su 4 posti liberi (max 5)', () async {
      if (motivoSalto != null) {
        markTestSkipped(motivoSalto!);
        return;
      }
      await pulisci();
      await _base();
      await _eventoAdmin(max: 5);
      final utenti = [for (var i = 0; i < 12; i++) 'papa$i'];
      for (final u in utenti) {
        await profiloAdmin(u);
      }
      final esiti = await Future.wait([
        for (final u in utenti) _t2Ottimistica(u),
      ]);
      expect(esiti.where((s) => s == 200).length, 4, reason: 'esiti $esiti');
      expect(esiti.where((s) => s == 403).length, 8, reason: 'esiti $esiti');
      final campi = await _doc('eventi/$_e');
      expect(campi['numeroPartecipanti']['integerValue'], '5');
      expect(await _contaPartecipanti(), 5);
    });

    test(
      'RE10: 35 richieste parallele su un evento da 30 (29 posti liberi)',
      () async {
        if (motivoSalto != null) {
          markTestSkipped(motivoSalto!);
          return;
        }
        await pulisci();
        await _base();
        await _eventoAdmin(max: 30);
        final utenti = [for (var i = 0; i < 35; i++) 'papa$i'];
        for (final u in utenti) {
          await profiloAdmin(u);
        }
        final esiti = await Future.wait([
          for (final u in utenti) _t2Ottimistica(u),
        ]);
        final campi = await _doc('eventi/$_e');
        expect(
          campi['numeroPartecipanti']['integerValue'],
          '30',
          reason: 'esiti $esiti',
        );
        expect(await _contaPartecipanti(), 30);
        expect(esiti.where((s) => s == 200).length, 29, reason: 'esiti $esiti');
        expect(esiti.where((s) => s == 403).length, 6, reason: 'esiti $esiti');
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  // ===== RE11 =====
  group('RE11 partecipazione negata', () {
    casoRegola('RE11', 'evento pieno', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidC], max: 2);
      return commit(_t2(uidB, 3), tB);
    });
    casoRegola('RE11', 'evento da 30 posti già pieno', Esito.negato, () async {
      await _base();
      await _eventoAdmin(max: 30, numero: 30);
      return commit(_t2(uidB, 31), tB);
    });
    casoRegola('RE11', 'evento annullato', Esito.negato, () async {
      await _base();
      await _eventoAdmin(stato: 'annullato');
      return commit(_t2(uidB, 2), tB);
    });
    casoRegola('RE11', 'evento rimosso', Esito.negato, () async {
      await _base();
      await _eventoAdmin(stato: 'rimosso');
      return commit(_t2(uidB, 2), tB);
    });
    casoRegola('RE11', 'evento già iniziato', Esito.negato, () async {
      await _base();
      await _eventoInCorso();
      return commit(_t2(uidB, 2), tB);
    });
    casoRegola('RE11', 'numero + 2', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit(_t2(uidB, 3), tB);
    });
    casoRegola(
      'RE11',
      'senza il documento partecipanti/B',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit(_t2(uidB, 2, senzaPartecipante: true), tB);
      },
    );
    casoRegola(
      'RE11',
      'solo il documento partecipanti/B senza il +1',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.crea('eventi/$_e/partecipanti/$uidB', {
            'uid': uidB,
            'iscrittoIl': server,
          }),
        ], tB);
      },
    );
    casoRegola(
      'RE11',
      'blocco A->B con l\'organizzatore',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        await bloccoAdmin(uidA, uidB);
        return commit(_t2(uidB, 2), tB);
      },
    );
    casoRegola(
      'RE11',
      'blocco B->A con l\'organizzatore',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        await bloccoAdmin(uidB, uidA);
        return commit(_t2(uidB, 2), tB);
      },
    );
    casoRegola(
      'RE11',
      'B già partecipante si riscrive (doppio tap)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([
          Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 3}),
          Scr.imposta('eventi/$_e/partecipanti/$uidB', {
            'uid': uidB,
            'iscrittoIl': server,
          }),
        ], tB);
      },
    );
    casoRegola('RE11', 'profilo sospeso', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      await profiloAdmin(uidB, sospeso: true);
      return commit(_t2(uidB, 2), tB);
    });
    casoRegola('RE11', 'email non verificata', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit(_t2(uidB, 2), token(uidB, verificato: false));
    });
    casoRegola(
      'RE11',
      'T2 che cambia anche un altro campo',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'numeroPartecipanti': 2,
            'titolo': 'Titolo manomesso',
          }),
          Scr.crea('eventi/$_e/partecipanti/$uidB', {
            'uid': uidB,
            'iscrittoIl': server,
          }),
        ], tB);
      },
    );
  });

  // ===== RE12 =====
  group('RE12 partecipazioni altrui', () {
    casoRegola('RE12', 'B crea partecipanti/C', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit(_t2(uidC, 2), tB);
    });
    casoRegola(
      'RE12',
      'B crea partecipanti/C con uid di B',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 2}),
          Scr.crea('eventi/$_e/partecipanti/$uidC', {
            'uid': uidB,
            'iscrittoIl': server,
          }),
        ], tB);
      },
    );
    casoRegola(
      'RE12',
      'iscrittoIl falso (nel passato)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 2}),
          Scr.crea('eventi/$_e/partecipanti/$uidB', {
            'uid': uidB,
            'iscrittoIl': fa(giorni: 3),
          }),
        ], tB);
      },
    );
  });

  // ===== RE13 =====
  group('RE13 ritiro', () {
    casoRegola(
      'RE13',
      'B si ritira prima dell\'inizio (T3)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit(_t3(uidB, 1), tB);
      },
    );
    casoRegola('RE13', 'B si ritira dopo l\'inizio', Esito.negato, () async {
      await _base();
      await _eventoInCorso(partecipanti: [uidA, uidB]);
      return commit(_t3(uidB, 1), tB);
    });
    casoRegola(
      'RE13',
      'A organizzatore si ritira da se stesso',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit(_t3(uidA, 1), tA);
      },
    );
    casoRegola(
      'RE13',
      'cancella la partecipazione senza il -1',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([Scr.cancella('eventi/$_e/partecipanti/$uidB')], tB);
      },
    );
    casoRegola('RE13', 'B toglie C dall\'evento', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
      return commit(_t3(uidC, 2), tB);
    });
    casoRegola('RE13', 'A toglie B senza blocco', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit(_t6(uidB, 1), tA);
    });
    casoRegola('RE13', 'ritiro con -2', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
      return commit(_t3(uidB, 1), tB);
    });
    casoRegola(
      'RE13',
      'un non partecipante abbassa il numero',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([
          Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 1}),
        ], tC);
      },
    );
    casoRegola(
      'RE13',
      'ritiro di un evento annullato (prima dell\'inizio)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB], stato: 'annullato');
        return commit(_t3(uidB, 1), tB);
      },
    );
  });

  // ===== RE14 =====
  group('RE14 modifica', () {
    casoRegola(
      'RE14',
      'A modifica titolo, luogo e data con cambioImportanteIl',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        final i = ora().add(const Duration(days: 5));
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'titolo': 'Partita spostata',
            'luogoNome': 'Giardini Montanelli',
            'luogo': _brera,
            'inizio': i,
            'fine': i.add(const Duration(hours: 2)),
            'aggiornatoIl': server,
            'cambioImportanteIl': server,
          }),
        ], tA);
      },
    );
    casoRegola(
      'RE14',
      'A cambia solo il titolo (cambioImportanteIl intatto)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'titolo': 'Nuovo titolo del ritrovo',
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola(
      'RE14',
      'luogo cambiato senza cambioImportanteIl',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {'luogo': _brera, 'aggiornatoIl': server}),
        ], tA);
      },
    );
    casoRegola(
      'RE14',
      'data cambiata senza cambioImportanteIl',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        final i = ora().add(const Duration(days: 5));
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'inizio': i,
            'fine': i.add(const Duration(hours: 2)),
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola(
      'RE14',
      'cambioImportanteIl senza cambiamento importante',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'titolo': 'Nuovo titolo del ritrovo',
            'aggiornatoIl': server,
            'cambioImportanteIl': server,
          }),
        ], tA);
      },
    );
    casoRegola('RE14', 'modifica dopo l\'inizio', Esito.negato, () async {
      await _base();
      await _eventoInCorso();
      return commit([
        Scr.aggiorna('eventi/$_e', {
          'titolo': 'Nuovo titolo del ritrovo',
          'aggiornatoIl': server,
        }),
      ], tA);
    });
    casoRegola(
      'RE14',
      'modifica di un evento annullato',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(stato: 'annullato');
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'titolo': 'Nuovo titolo del ritrovo',
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola('RE14', 'nuova data a meno di 1 ora', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      final i = ora().add(const Duration(minutes: 20));
      return commit([
        Scr.aggiorna('eventi/$_e', {
          'inizio': i,
          'fine': i.add(const Duration(hours: 2)),
          'aggiornatoIl': server,
          'cambioImportanteIl': server,
        }),
      ], tA);
    });
    casoRegola('RE14', 'titolo con un link', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit([
        Scr.aggiorna('eventi/$_e', {
          'titolo': 'Vieni su www.sito.it',
          'aggiornatoIl': server,
        }),
      ], tA);
    });
    casoRegola('RE14', 'aggiornatoIl non aggiornato', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit([
        Scr.aggiorna('eventi/$_e', {'titolo': 'Nuovo titolo del ritrovo'}),
      ], tA);
    });
    casoRegola(
      'RE14',
      'luogoPubblicoConfermato portato a false',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'luogoPubblicoConfermato': false,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
  });

  // ===== RE15 =====
  group('RE15 campi bloccati', () {
    casoRegola(
      'RE15',
      'max sotto il numero dei partecipanti',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'maxPartecipanti': 2,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola(
      'RE15',
      'max pari al numero dei partecipanti',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'maxPartecipanti': 3,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola('RE15', 'cambio di organizzatore', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit([
        Scr.aggiorna('eventi/$_e', {
          'organizzatore': uidB,
          'aggiornatoIl': server,
        }),
      ], tA);
    });
    casoRegola(
      'RE15',
      'numeroPartecipanti gonfiato di +5',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 6}),
        ], tA);
      },
    );
    casoRegola('RE15', 'creatoIl riscritto', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit([
        Scr.aggiorna('eventi/$_e', {
          'creatoIl': server,
          'aggiornatoIl': server,
        }),
      ], tA);
    });
    casoRegola(
      'RE15',
      'stato rimosso scritto dall\'organizzatore',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'stato': 'rimosso',
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola(
      'RE15',
      'campo nuovo aggiunto all\'evento',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {'foto': 'x.jpg', 'aggiornatoIl': server}),
        ], tA);
      },
    );
  });

  // ===== RE16 =====
  group('RE16 non organizzatore', () {
    Future<int> comeB(Map<String, Object?> campi) async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit([Scr.aggiorna('eventi/$_e', campi)], tB);
    }

    casoRegola(
      'RE16',
      'B cambia il titolo',
      Esito.negato,
      () => comeB({'titolo': 'Titolo di B', 'aggiornatoIl': server}),
    );
    casoRegola(
      'RE16',
      'B cambia il luogo',
      Esito.negato,
      () => comeB({
        'luogo': _brera,
        'aggiornatoIl': server,
        'cambioImportanteIl': server,
      }),
    );
    casoRegola(
      'RE16',
      'B cambia maxPartecipanti',
      Esito.negato,
      () => comeB({'maxPartecipanti': 30, 'aggiornatoIl': server}),
    );
    casoRegola(
      'RE16',
      'B annulla l\'evento',
      Esito.negato,
      () => comeB({
        'stato': 'annullato',
        'annullatoIl': server,
        'aggiornatoIl': server,
      }),
    );
    casoRegola(
      'RE16',
      'B si prende l\'organizzazione',
      Esito.negato,
      () => comeB({'organizzatore': uidB, 'aggiornatoIl': server}),
    );
    casoRegola(
      'RE16',
      'B cambia titolo insieme al +1 (T2 con extra)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'numeroPartecipanti': 2,
            'titolo': 'Titolo di B',
          }),
          Scr.crea('eventi/$_e/partecipanti/$uidB', {
            'uid': uidB,
            'iscrittoIl': server,
          }),
        ], tB);
      },
    );
  });

  // ===== RE17 =====
  group('RE17 annullamento', () {
    List<Scr> annulla({String motivo = 'Maltempo previsto'}) => [
      Scr.aggiorna('eventi/$_e', {
        'stato': 'annullato',
        'motivoAnnullamento': motivo,
        'annullatoIl': server,
        'aggiornatoIl': server,
      }),
    ];

    casoRegola(
      'RE17',
      'A annulla prima della fine',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        return commit(annulla(), tA);
      },
    );
    casoRegola(
      'RE17',
      'A annulla un evento in corso (prima della fine)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoInCorso();
        return commit(annulla(), tA);
      },
    );
    casoRegola('RE17', 'A annulla senza motivo', Esito.consentito, () async {
      await _base();
      await _eventoAdmin();
      return commit(annulla(motivo: ''), tA);
    });
    casoRegola('RE17', 'annullamento dopo la fine', Esito.negato, () async {
      await _base();
      await _eventoFinito(1);
      return commit(annulla(), tA);
    });
    casoRegola(
      'RE17',
      'riattivare un evento annullato',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(stato: 'annullato');
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'stato': 'attivo',
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola(
      'RE17',
      're-annullare un evento già annullato',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(stato: 'annullato');
        return commit(annulla(), tA);
      },
    );
    casoRegola(
      'RE17',
      'annullamento con un link nel motivo (CE4, BUG-017)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit(annulla(motivo: 'Info su www.sito.it'), tA);
      },
    );
    for (final motivo in [
      'Scrivimi a mario@posta.it',
      'mario chiocciola posta punto it',
      'Chiamami al 333 123 45 67',
      'tre tre tre uno due tre',
    ]) {
      casoRegola(
        'RE17',
        'motivo vietato (BUG-017): $motivo',
        Esito.negato,
        () async {
          await _base();
          await _eventoAdmin();
          return commit(annulla(motivo: motivo), tA);
        },
      );
    }
    casoRegola(
      'RE17',
      'motivo ammesso (BUG-017): Pioggia, rinviamo',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        return commit(annulla(motivo: 'Pioggia forte, rinviamo alle 16'), tA);
      },
    );
    casoRegola('RE17', 'motivo oltre 200 caratteri', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit(annulla(motivo: 'm' * 201), tA);
    });
    casoRegola(
      'RE17',
      'annullamento con annullatoIl nel passato',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'stato': 'annullato',
            'annullatoIl': fa(giorni: 1),
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola(
      'RE17',
      'annullamento insieme a un altro campo',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'stato': 'annullato',
            'annullatoIl': server,
            'aggiornatoIl': server,
            'titolo': 'Titolo di nascosto',
          }),
        ], tA);
      },
    );
  });

  // ===== RE18 =====
  group('RE18 cancellazione', () {
    casoRegola(
      'RE18',
      'A non cancella il proprio evento',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([Scr.cancella('eventi/$_e')], tA);
      },
    );
    casoRegola('RE18', 'B non cancella l\'evento di A', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit([Scr.cancella('eventi/$_e')], tB);
    });
    casoRegola('RE18', 'nemmeno un evento annullato', Esito.negato, () async {
      await _base();
      await _eventoAdmin(stato: 'annullato');
      return commit([Scr.cancella('eventi/$_e')], tA);
    });
  });

  // ===== RE19 =====
  group('RE19 elenco partecipanti', () {
    casoRegola(
      'RE19',
      'B partecipante elenca i partecipanti',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return interrogaColl(
          'partecipanti',
          tB,
          padre: 'eventi/$_e',
          limit: 30,
        );
      },
    );
    casoRegola(
      'RE19',
      'A organizzatore elenca i partecipanti',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return interrogaColl(
          'partecipanti',
          tA,
          padre: 'eventi/$_e',
          limit: 30,
        );
      },
    );
    casoRegola('RE19', 'C non partecipante non elenca', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return interrogaColl('partecipanti', tC, padre: 'eventi/$_e', limit: 30);
    });
    casoRegola(
      'RE19',
      'C non legge la partecipazione di B',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return leggiDoc('eventi/$_e/partecipanti/$uidB', tC);
      },
    );
    casoRegola(
      'RE19',
      'B legge la partecipazione di A (stesso evento)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return leggiDoc('eventi/$_e/partecipanti/$uidA', tB);
      },
    );
    casoRegola(
      'RE19',
      'C controlla la PROPRIA partecipazione (assente)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return leggiDoc('eventi/$_e/partecipanti/$uidC', tC);
      },
      lettura: true,
    );
    casoRegola(
      'RE19',
      'B che si è ritirato non elenca più',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA]);
        return interrogaColl(
          'partecipanti',
          tB,
          padre: 'eventi/$_e',
          limit: 30,
        );
      },
    );
  });

  // ===== RE20 =====
  group('RE20 chat dell\'evento', () {
    casoRegola(
      'RE20',
      'B partecipante scrive nella chat (T7)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit(_invio(uidB), tB);
      },
    );
    casoRegola(
      'RE20',
      'A organizzatore scrive nella chat',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit(_invio(uidA), tA);
      },
    );
    casoRegola(
      'RE20',
      'B scrive durante l\'evento in corso',
      Esito.consentito,
      () async {
        await _base();
        await _eventoInCorso(partecipanti: [uidA, uidB]);
        return commit(_invio(uidB), tB);
      },
    );
    casoRegola(
      'RE20',
      'B scrive 2 giorni dopo la fine (entro 7)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoFinito(48, partecipanti: [uidA, uidB]);
        return commit(_invio(uidB), tB);
      },
    );
    casoRegola(
      'RE20',
      'B legge il documento della chat',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return leggiDoc(_chatE, tB);
      },
    );
    casoRegola(
      'RE20',
      'B legge i messaggi (limit 20)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi('$_chatE/messaggi/m0', {
          'autore': uidA,
          'testo': 'Benvenuti',
          'inviatoIl': fa(ore: 1),
        });
        return interrogaColl('messaggi', tB, padre: _chatE, limit: 20);
      },
    );
    casoRegola(
      'RE20',
      'B legge i messaggi senza limit',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return interrogaColl('messaggi', tB, padre: _chatE);
      },
    );
    casoRegola('RE20', 'C non partecipante non scrive', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit(_invio(uidC), tC);
    });
    casoRegola(
      'RE20',
      'C non partecipante non legge i messaggi',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return interrogaColl('messaggi', tC, padre: _chatE, limit: 20);
      },
    );
    casoRegola(
      'RE20',
      'C non partecipante non legge un messaggio',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi('$_chatE/messaggi/m0', {
          'autore': uidA,
          'testo': 'Benvenuti',
          'inviatoIl': fa(ore: 1),
        });
        return leggiDoc('$_chatE/messaggi/m0', tC);
      },
    );
    casoRegola(
      'RE20',
      'C non partecipante non legge il documento della chat',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return leggiDoc(_chatE, tC);
      },
    );
    test('RE20: B dopo il ritiro (T3) perde scrittura e lettura', () async {
      if (motivoSalto != null) {
        markTestSkipped(motivoSalto!);
        return;
      }
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      await adminScrivi('$_chatE/messaggi/m0', {
        'autore': uidA,
        'testo': 'Benvenuti',
        'inviatoIl': fa(ore: 1),
      });
      expect(await commit(_invio(uidB), tB), 200, reason: 'prima scrive');
      expect(await commit(_t3(uidB, 1), tB), 200, reason: 'si ritira');
      expect(
        await commit(_invio(uidB, id: 'm2'), tB),
        403,
        reason: 'dopo il ritiro non scrive',
      );
      expect(
        await interrogaColl('messaggi', tB, padre: _chatE, limit: 20),
        403,
        reason: 'dopo il ritiro non legge i messaggi',
      );
      expect(await leggiDoc(_chatE, tB), 403, reason: 'né il documento chat');
      expect(
        await leggiDoc('$_chatE/messaggi/m0', tB),
        403,
        reason: 'né un messaggio',
      );
    });
    casoRegola('RE20', 'profilo sospeso: non scrive', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      await profiloAdmin(uidB, sospeso: true);
      return commit(_invio(uidB), tB);
    });
    casoRegola(
      'RE20',
      'messaggio con un autore diverso',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([
          Scr.crea('$_chatE/messaggi/m1', {
            'autore': uidA,
            'testo': 'Finto di A',
            'inviatoIl': server,
          }),
          Scr.aggiorna(_chatE, {
            'ultimoMessaggio': {
              'id': 'm1',
              'autore': uidA,
              'testo': 'Finto di A',
              'inviatoIl': server,
            },
          }),
        ], tB);
      },
    );
    casoRegola('RE20', 'messaggio vuoto', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit(_invio(uidB, testo: ''), tB);
    });
    casoRegola(
      'RE20',
      'messaggio modificato dopo l\'invio',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi('$_chatE/messaggi/m0', {
          'autore': uidB,
          'testo': 'Ciao',
          'inviatoIl': fa(ore: 1),
        });
        return commit([
          Scr.aggiorna('$_chatE/messaggi/m0', {'testo': 'Cambiato'}),
        ], tB);
      },
    );
    casoRegola('RE20', 'messaggio cancellato', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      await adminScrivi('$_chatE/messaggi/m0', {
        'autore': uidB,
        'testo': 'Ciao',
        'inviatoIl': fa(ore: 1),
      });
      return commit([Scr.cancella('$_chatE/messaggi/m0')], tB);
    });
    casoRegola('RE20', 'nessuno elenca le chat (list)', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return interrogaColl('chat', tB, limit: 20);
    });
  });

  // ===== Contatti nella chat dell'evento (decisione P5.3) =====
  group('Chat dell\'evento: niente email e telefoni', () {
    for (final testo in [
      'Scrivimi a mario@posta.it',
      'mario chiocciola posta punto it',
      'Il mio numero: 333 123 45 67',
      'zero tre tre tre uno due',
    ]) {
      casoRegola('P5.3', 'messaggio vietato: $testo', Esito.negato, () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit(_invio(uidB, testo: testo), tB);
      });
    }
    casoRegola('P5.3', 'un link resta ammesso', Esito.consentito, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit(
        _invio(uidB, testo: 'Il parco: https://www.comune.it/parco'),
        tB,
      );
    });
    casoRegola('P5.3', 'orario e 5 cifre ammessi', Esito.consentito, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit(_invio(uidB, testo: 'Alle 16:30, siamo in 12345'), tB);
    });
  });

  // ===== Blocco con l'organizzatore (BUG-016) =====
  group('BUG-016 blocco con l\'organizzatore nella chat dell\'evento', () {
    casoRegola(
      'BUG-016',
      'A blocca B: B non legge la chat',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await bloccoAdmin(uidA, uidB);
        return leggiDoc(_chatE, tB);
      },
    );
    casoRegola(
      'BUG-016',
      'B blocca A: B non scrive nella chat',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await bloccoAdmin(uidB, uidA);
        return commit(_invio(uidB), tB);
      },
    );
    casoRegola(
      'BUG-016',
      'A blocca B: B non elenca i messaggi',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await bloccoAdmin(uidA, uidB);
        return interrogaColl('messaggi', tB, padre: _chatE, limit: 20);
      },
    );
    casoRegola(
      'BUG-016',
      'A blocca B: B non elenca i partecipanti',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await bloccoAdmin(uidA, uidB);
        return interrogaColl(
          'partecipanti',
          tB,
          padre: 'eventi/$_e',
          limit: 20,
        );
      },
    );
    casoRegola(
      'BUG-016',
      'A blocca B: B legge ancora la propria partecipazione',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await bloccoAdmin(uidA, uidB);
        return leggiDoc('eventi/$_e/partecipanti/$uidB', tB);
      },
    );
    casoRegola(
      'BUG-016',
      'C (non bloccato) scrive ancora',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
        await bloccoAdmin(uidA, uidB);
        return commit(_invio(uidC), tC);
      },
    );
  });

  // ===== RE21 =====
  group('RE21 chat chiusa', () {
    casoRegola(
      'RE21',
      'scrivere in un evento annullato',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB], stato: 'annullato');
        return commit(_invio(uidB), tB);
      },
    );
    casoRegola(
      'RE21',
      'leggere in un evento annullato',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB], stato: 'annullato');
        await adminScrivi('$_chatE/messaggi/m0', {
          'autore': uidA,
          'testo': 'Annullato',
          'inviatoIl': fa(ore: 1),
        });
        return interrogaColl('messaggi', tB, padre: _chatE, limit: 20);
      },
    );
    casoRegola(
      'RE21',
      'scrivere 8 giorni dopo la fine',
      Esito.negato,
      () async {
        await _base();
        await _eventoFinito(8 * 24, partecipanti: [uidA, uidB]);
        return commit(_invio(uidB), tB);
      },
    );
    casoRegola(
      'RE21',
      'scrivere 6 giorni e 23 ore dopo la fine',
      Esito.consentito,
      () async {
        await _base();
        await _eventoFinito(6 * 24 + 23, partecipanti: [uidA, uidB]);
        return commit(_invio(uidB), tB);
      },
    );
    casoRegola(
      'RE21',
      'leggere 8 giorni dopo la fine',
      Esito.consentito,
      () async {
        await _base();
        await _eventoFinito(8 * 24, partecipanti: [uidA, uidB]);
        await adminScrivi('$_chatE/messaggi/m0', {
          'autore': uidA,
          'testo': 'Bella serata',
          'inviatoIl': fa(giorni: 9),
        });
        return interrogaColl('messaggi', tB, padre: _chatE, limit: 20);
      },
    );
    casoRegola('RE21', 'scrivere in un evento rimosso', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB], stato: 'rimosso');
      return commit(_invio(uidB), tB);
    });
  });

  // ===== RE22 =====
  group('RE22 ultimoMessaggio della chat', () {
    Future<int> comeB(List<Scr> batch) async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit(batch, tB);
    }

    casoRegola(
      'RE22',
      'ultimoMessaggio con un testo diverso',
      Esito.negato,
      () => comeB(_invio(uidB, cambiUltimo: {'testo': 'Altro testo'})),
    );
    casoRegola(
      'RE22',
      'ultimoMessaggio che punta a un altro id',
      Esito.negato,
      () => comeB(_invio(uidB, cambiUltimo: {'id': 'm9'})),
    );
    casoRegola(
      'RE22',
      'ultimoMessaggio con un autore diverso',
      Esito.negato,
      () => comeB(_invio(uidB, cambiUltimo: {'autore': uidA})),
    );
    casoRegola(
      'RE22',
      'ultimoMessaggio con un\'ora nel passato',
      Esito.negato,
      () => comeB(_invio(uidB, cambiUltimo: {'inviatoIl': fa(giorni: 1)})),
    );
    casoRegola(
      'RE22',
      'chat aggiornata senza il messaggio',
      Esito.negato,
      () => comeB([
        Scr.aggiorna(_chatE, {
          'ultimoMessaggio': {
            'id': 'm1',
            'autore': uidB,
            'testo': 'Fantasma',
            'inviatoIl': server,
          },
        }),
      ]),
    );
    casoRegola(
      'RE22',
      'messaggio senza aggiornare la chat',
      Esito.negato,
      () => comeB(_invio(uidB, senzaChat: true)),
    );
    casoRegola(
      'RE22',
      'cambia il tipo della chat',
      Esito.negato,
      () => comeB(_invio(uidB, cambiChat: {'tipo': 'diretta'})),
    );
    casoRegola(
      'RE22',
      'cambia l\'evento della chat',
      Esito.negato,
      () => comeB(_invio(uidB, cambiChat: {'evento': 'altro'})),
    );
    casoRegola(
      'RE22',
      'ultimoMessaggio con un campo in più',
      Esito.negato,
      () => comeB(_invio(uidB, cambiUltimo: {'extra': 'x'})),
    );
    casoRegola(
      'RE22',
      'testo di 150 caratteri riassunto a 100',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        final lungo = 'a' * 150;
        return commit(
          _invio(uidB, testo: lungo, cambiUltimo: {'testo': 'a' * 100}),
          tB,
        );
      },
    );
    casoRegola(
      'RE22',
      'testo di 150 caratteri non riassunto',
      Esito.negato,
      () => comeB(_invio(uidB, testo: 'a' * 150)),
    );
    casoRegola(
      'RE22',
      'C aggiorna la chat senza partecipare',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit(_invio(uidC), tC);
      },
    );
    casoRegola(
      'RE22',
      'cancellazione della chat',
      Esito.negato,
      () => comeB([Scr.cancella(_chatE)]),
    );
  });

  // ===== RE23 =====
  group('RE23 riepilogo dell\'evento', () {
    const riep = 'utenti/$uidB/conversazioni/evento_$_e';
    Map<String, Object?> corpo([Map<String, Object?> c = const {}]) => {
      'tipo': 'evento',
      'evento': _e,
      'lettoFinoA': server,
      'creataIl': server,
      ...c,
    };

    casoRegola(
      'RE23',
      'B crea il proprio riepilogo (è partecipante)',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([Scr.crea(riep, corpo())], tB);
      },
    );
    casoRegola(
      'RE23',
      'B si iscrive e crea il riepilogo nello stesso batch',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin();
        return commit([..._t2(uidB, 2), Scr.crea(riep, corpo())], tB);
      },
    );
    casoRegola('RE23', 'B aggiorna lettoFinoA', Esito.consentito, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      await adminScrivi(riep, {
        'tipo': 'evento',
        'evento': _e,
        'lettoFinoA': fa(ore: 2),
        'creataIl': fa(ore: 3),
      });
      return commit([
        Scr.aggiorna(riep, {'lettoFinoA': server}),
      ], tB);
    });
    casoRegola(
      'RE23',
      'B cancella il proprio riepilogo',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi(riep, {
          'tipo': 'evento',
          'evento': _e,
          'lettoFinoA': fa(ore: 2),
          'creataIl': fa(ore: 3),
        });
        return commit([Scr.cancella(riep)], tB);
      },
    );
    casoRegola(
      'RE23',
      'B si ritira e cancella il riepilogo nel batch',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi(riep, {
          'tipo': 'evento',
          'evento': _e,
          'lettoFinoA': fa(ore: 2),
          'creataIl': fa(ore: 3),
        });
        return commit([..._t3(uidB, 1), Scr.cancella(riep)], tB);
      },
    );
    casoRegola(
      'RE23',
      'C scrive nel riepilogo di B (create)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
        return commit([Scr.crea(riep, corpo())], tC);
      },
    );
    casoRegola('RE23', 'C aggiorna il riepilogo di B', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
      await adminScrivi(riep, {
        'tipo': 'evento',
        'evento': _e,
        'lettoFinoA': fa(ore: 2),
        'creataIl': fa(ore: 3),
      });
      return commit([
        Scr.aggiorna(riep, {'lettoFinoA': server}),
      ], tC);
    });
    casoRegola('RE23', 'C cancella il riepilogo di B', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
      await adminScrivi(riep, {
        'tipo': 'evento',
        'evento': _e,
        'lettoFinoA': fa(ore: 2),
        'creataIl': fa(ore: 3),
      });
      return commit([Scr.cancella(riep)], tC);
    });
    casoRegola('RE23', 'C legge il riepilogo di B', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
      await adminScrivi(riep, {
        'tipo': 'evento',
        'evento': _e,
        'lettoFinoA': fa(ore: 2),
        'creataIl': fa(ore: 3),
      });
      return leggiDoc(riep, tC);
    });
    casoRegola(
      'RE23',
      'riepilogo senza essere partecipante',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA]);
        return commit([Scr.crea(riep, corpo())], tB);
      },
    );
    casoRegola(
      'RE23',
      'B cambia un campo diverso da lettoFinoA',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi(riep, {
          'tipo': 'evento',
          'evento': _e,
          'lettoFinoA': fa(ore: 2),
          'creataIl': fa(ore: 3),
        });
        return commit([
          Scr.aggiorna(riep, {'evento': 'altro'}),
        ], tB);
      },
    );
    casoRegola(
      'RE23',
      'lettoFinoA con un\'ora nel futuro',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi(riep, {
          'tipo': 'evento',
          'evento': _e,
          'lettoFinoA': fa(ore: 2),
          'creataIl': fa(ore: 3),
        });
        return commit([
          Scr.aggiorna(riep, {
            'lettoFinoA': ora().add(const Duration(days: 9)),
          }),
        ], tB);
      },
    );
    casoRegola(
      'RE23',
      'B legge il proprio riepilogo',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await adminScrivi(riep, {
          'tipo': 'evento',
          'evento': _e,
          'lettoFinoA': fa(ore: 2),
          'creataIl': fa(ore: 3),
        });
        return leggiDoc(riep, tB);
      },
    );
  });

  // ===== RE24 =====
  group('RE24 blocco che toglie il partecipante (T6)', () {
    Scr blocco() => Scr.crea('blocchi/${uidA}_$uidB', {
      'bloccante': uidA,
      'bloccato': uidB,
      'nomeBloccato': 'Papa B',
      'creatoIl': server,
    });

    casoRegola(
      'RE24',
      'A blocca B e lo toglie nello stesso batch',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([blocco(), ..._t6(uidB, 1)], tA);
      },
    );
    casoRegola(
      'RE24',
      'la stessa cancellazione senza il blocco',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit(_t6(uidB, 1), tA);
      },
    );
    casoRegola(
      'RE24',
      'blocco al contrario (B blocca A): A non toglie B',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await bloccoAdmin(uidB, uidA);
        return commit(_t6(uidB, 1), tA);
      },
    );
    casoRegola(
      'RE24',
      'blocco già presente: A toglie B',
      Esito.consentito,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        await bloccoAdmin(uidA, uidB);
        return commit(_t6(uidB, 1), tA);
      },
    );
    casoRegola(
      'RE24',
      'A blocca B ma toglie C (non bloccato)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
        return commit([blocco(), ..._t6(uidC, 2)], tA);
      },
    );
    casoRegola(
      'RE24',
      'blocco e cancellazione senza ultimoRimosso (BUG-015)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([blocco(), ..._t3(uidB, 1)], tA);
      },
    );
    casoRegola(
      'RE24',
      'ultimoRimosso = C ma cancella B (BUG-015)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
        return commit([
          blocco(),
          Scr.aggiorna('eventi/$_e', {
            'numeroPartecipanti': 2,
            'ultimoRimosso': uidC,
          }),
          Scr.cancella('eventi/$_e/partecipanti/$uidB'),
        ], tA);
      },
    );
    casoRegola(
      'RE24',
      'A blocca B e C ma un solo -1 per due cancellazioni (BUG-015)',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
        await bloccoAdmin(uidA, uidC);
        return commit([
          blocco(),
          ..._t6(uidB, 2),
          Scr.cancella('eventi/$_e/partecipanti/$uidC'),
        ], tA);
      },
    );
    casoRegola(
      'RE24',
      'ultimoRimosso alla creazione dell\'evento',
      Esito.negato,
      () async {
        await _base();
        return commit(_t1(cambi: {'ultimoRimosso': uidB}), tA);
      },
    );
    casoRegola('RE24', 'blocco senza il -1', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit([
        blocco(),
        Scr.cancella('eventi/$_e/partecipanti/$uidB'),
      ], tA);
    });
    casoRegola(
      'RE24',
      'B bloccato non si può rimettere nell\'evento di A',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin();
        await bloccoAdmin(uidA, uidB);
        return commit(_t2(uidB, 2), tB);
      },
    );
    casoRegola(
      'RE24',
      'B (non organizzatore) blocca C e lo toglie',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC]);
        return commit([
          Scr.crea('blocchi/${uidB}_$uidC', {
            'bloccante': uidB,
            'bloccato': uidC,
            'nomeBloccato': 'Papa C',
            'creatoIl': server,
          }),
          ..._t3(uidC, 2),
        ], tB);
      },
    );
  });

  // ===== RE25 =====
  group('RE25 segnalazione dell\'evento', () {
    Map<String, Object?> segn([Map<String, Object?> c = const {}]) {
      final m = <String, Object?>{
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
      m.removeWhere((_, v) => v == togli);
      return m;
    }

    Future<int> invia(Map<String, Object?> c, [String? tok]) async {
      await _base();
      await _eventoAdmin();
      return commit([Scr.crea('segnalazioni/s1', segn(c))], tok ?? tB);
    }

    casoRegola(
      'RE25',
      'segnalazione evento luogoNonPubblico',
      Esito.consentito,
      () => invia({}),
    );
    casoRegola(
      'RE25',
      'segnalazione evento con motivo spam',
      Esito.consentito,
      () => invia({'motivo': 'spam'}),
    );
    casoRegola(
      'RE25',
      'motivo profiloFalso per un evento',
      Esito.negato,
      () => invia({'motivo': 'profiloFalso'}),
    );
    casoRegola(
      'RE25',
      'luogoNonPubblico con tipo utente',
      Esito.negato,
      () => invia({'tipo': 'utente', 'eventoId': togli}),
    );
    casoRegola(
      'RE25',
      'luogoNonPubblico con tipo utente e eventoId',
      Esito.negato,
      () => invia({'tipo': 'utente'}),
    );
    casoRegola(
      'RE25',
      'segnalato diverso dall\'organizzatore',
      Esito.negato,
      () => invia({'segnalato': uidC}),
    );
    casoRegola(
      'RE25',
      'eventoId inesistente',
      Esito.negato,
      () => invia({'eventoId': 'inesistente'}),
    );
    casoRegola(
      'RE25',
      'senza eventoId',
      Esito.negato,
      () => invia({'eventoId': togli}),
    );
    casoRegola(
      'RE25',
      'autore falso',
      Esito.negato,
      () => invia({'autore': uidC}),
    );
    casoRegola(
      'RE25',
      'l\'organizzatore segnala se stesso',
      Esito.negato,
      () => invia({'autore': uidA}, tA),
    );
    casoRegola(
      'RE25',
      'con i campi del messaggio',
      Esito.negato,
      () => invia({'chatId': 'evento_$_e'}),
    );
    casoRegola('RE25', 'nessuno legge le segnalazioni', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      await adminScrivi('segnalazioni/s1', segn({'creataIl': fa(ore: 1)}));
      return leggiDoc('segnalazioni/s1', tB);
    });
  });

  // ===== RE26 =====
  group('RE26 presenza', () {
    casoRegola('RE26', 'create con il campo presenza', Esito.negato, () async {
      await _base();
      await _eventoAdmin();
      return commit([
        Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 2}),
        Scr.crea('eventi/$_e/partecipanti/$uidB', {
          'uid': uidB,
          'iscrittoIl': server,
          'presenza': true,
        }),
      ], tB);
    });
    casoRegola(
      'RE26',
      'B aggiorna la propria partecipazione con presenza',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB]);
        return commit([
          Scr.aggiorna('eventi/$_e/partecipanti/$uidB', {'presenza': true}),
        ], tB);
      },
    );
    casoRegola('RE26', 'A segna la presenza di B', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit([
        Scr.aggiorna('eventi/$_e/partecipanti/$uidB', {'presenza': true}),
      ], tA);
    });
    casoRegola('RE26', 'riscrittura di iscrittoIl', Esito.negato, () async {
      await _base();
      await _eventoAdmin(partecipanti: [uidA, uidB]);
      return commit([
        Scr.aggiorna('eventi/$_e/partecipanti/$uidB', {'iscrittoIl': server}),
      ], tB);
    });
  });

  // ===== Rischi residui P5.2, corretti (BUG-015, BUG-016) =====
  group('Rischi residui P5.2 (corretti)', () {
    casoRegola(
      'BUG-015',
      'A abbassa numeroPartecipanti del proprio evento senza togliere nessuno',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC], max: 3);
        return commit([
          Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 2}),
        ], tA);
      },
    );
    casoRegola(
      'BUG-015',
      'A abbassa il numero dichiarando ultimoRimosso senza cancellarlo',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC], max: 3);
        await bloccoAdmin(uidA, uidB);
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'numeroPartecipanti': 2,
            'ultimoRimosso': uidB,
          }),
        ], tA);
      },
    );
    casoRegola(
      'BUG-015',
      'A porta maxPartecipanti sotto il numero attuale',
      Esito.negato,
      () async {
        await _base();
        await _eventoAdmin(partecipanti: [uidA, uidB, uidC], max: 5);
        return commit([
          Scr.aggiorna('eventi/$_e', {
            'maxPartecipanti': 2,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );

    test('BUG-015: il numero non si abbassa, quindi un 4o papà non entra in '
        'un evento da 3', () async {
      if (motivoSalto != null) {
        markTestSkipped(motivoSalto!);
        return;
      }
      await _base();
      await profiloAdmin('utenteD');
      await _eventoAdmin(partecipanti: [uidA, uidB, uidC], max: 3);
      expect(
        await commit([
          Scr.aggiorna('eventi/$_e', {'numeroPartecipanti': 2}),
        ], tA),
        403,
      );
      expect(await commit(_t2('utenteD', 4), token('utenteD')), 403);
      expect(await _contaPartecipanti(), 3, reason: 'mai oltre il massimo');
    });

    test(
      'RISCHIO T6: blocco con 3 eventi in un batch (limite di 20 letture)',
      () async {
        if (motivoSalto != null) {
          markTestSkipped(motivoSalto!);
          return;
        }
        await _base();
        for (final id in ['e1', 'e2', 'e3']) {
          await _eventoAdmin(id: id, partecipanti: [uidA, uidB]);
        }
        final batch = [
          Scr.crea('blocchi/${uidA}_$uidB', {
            'bloccante': uidA,
            'bloccato': uidB,
            'nomeBloccato': 'Papa B',
            'creatoIl': server,
          }),
          for (final id in ['e1', 'e2', 'e3']) ...[
            Scr.aggiorna('eventi/$id', {
              'numeroPartecipanti': 1,
              'ultimoRimosso': uidB,
            }),
            Scr.cancella('eventi/$id/partecipanti/$uidB'),
          ],
        ];
        expect(await commit(batch, tA), 200, reason: ultimaRisposta);
      },
    );

    test('RISCHIO T6: quanti eventi stanno in un batch di blocco', () async {
      if (motivoSalto != null) {
        markTestSkipped(motivoSalto!);
        return;
      }
      final esiti = <int, int>{};
      for (final n in [5, 8, 12, 20, 30]) {
        await pulisci();
        await _base();
        final ids = [for (var i = 0; i < n; i++) 'e$i'];
        for (final id in ids) {
          await _eventoAdmin(id: id, partecipanti: [uidA, uidB]);
        }
        esiti[n] = await commit([
          Scr.crea('blocchi/${uidA}_$uidB', {
            'bloccante': uidA,
            'bloccato': uidB,
            'nomeBloccato': 'Papa B',
            'creatoIl': server,
          }),
          for (final id in ids) ...[
            Scr.aggiorna('eventi/$id', {
              'numeroPartecipanti': 1,
              'ultimoRimosso': uidB,
            }),
            Scr.cancella('eventi/$id/partecipanti/$uidB'),
          ],
        ], tA);
      }
      // ignore: avoid_print
      print('T6 eventi per batch -> esito: $esiti');
      // Mai un esito diverso da 200 (accettato) o 403 (limite o regola).
      expect(
        esiti.values.every((s) => s == 200 || s == 403),
        isTrue,
        reason: '$esiti',
      );
    });

    test(
      'BUG-016: dopo il blocco di 3 eventi su 5, B resta nei restanti ma non '
      'legge né scrive più le loro chat',
      () async {
        if (motivoSalto != null) {
          markTestSkipped(motivoSalto!);
          return;
        }
        await _base();
        for (final id in ['e1', 'e2', 'e3', 'e4', 'e5']) {
          await _eventoAdmin(id: id, partecipanti: [uidA, uidB]);
        }
        final batch = [
          Scr.crea('blocchi/${uidA}_$uidB', {
            'bloccante': uidA,
            'bloccato': uidB,
            'nomeBloccato': 'Papa B',
            'creatoIl': server,
          }),
          for (final id in ['e1', 'e2', 'e3']) ...[
            Scr.aggiorna('eventi/$id', {
              'numeroPartecipanti': 1,
              'ultimoRimosso': uidB,
            }),
            Scr.cancella('eventi/$id/partecipanti/$uidB'),
          ],
        ];
        expect(await commit(batch, tA), 200, reason: ultimaRisposta);
        // B non vede più gli eventi di A (bloccoTra) ...
        expect(await leggiDoc('eventi/e4', tB), 403);
        // ... né la chat di e4, anche se non è ancora stato tolto.
        expect(await leggiDoc('chat/evento_e4', tB), 403);
        expect(await leggiDoc('eventi/e4/partecipanti/$uidA', tB), 403);
        expect(
          await commit([
            Scr.crea('chat/evento_e4/messaggi/m1', {
              'autore': uidB,
              'testo': 'Sono ancora qui',
              'inviatoIl': server,
            }),
            Scr.aggiorna('chat/evento_e4', {
              'ultimoMessaggio': {
                'id': 'm1',
                'autore': uidB,
                'testo': 'Sono ancora qui',
                'inviatoIl': server,
              },
            }),
          ], tB),
          403,
          reason: 'B bloccato non scrive nella chat di A',
        );
        // A, organizzatore, continua a scrivere nella chat di e4.
        expect(await leggiDoc('chat/evento_e4', tA), 200);
        // Una transazione successiva sistema gli altri eventi (blocco già
        // presente): A toglie B dagli ultimi due.
        final seguito = [
          for (final id in ['e4', 'e5']) ...[
            Scr.aggiorna('eventi/$id', {
              'numeroPartecipanti': 1,
              'ultimoRimosso': uidB,
            }),
            Scr.cancella('eventi/$id/partecipanti/$uidB'),
          ],
        ];
        expect(await commit(seguito, tA), 200, reason: ultimaRisposta);
        expect(await leggiDoc('chat/evento_e4', tB), 403);
      },
    );
  });
}
