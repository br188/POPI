// Regole del profilo RP1-RP39 e RS1-RS10 (specifica profilo.md) provate contro
// l'emulatore (Firestore + Storage), via REST. Porting in Dart dello script
// tool/prova_regole_profilo.py (P1.3).
//
//   firebase emulators:exec --project demo-popi --only auth,firestore,storage \
//     "flutter test test/regole"
//
// Token: JWT non firmati accettati dall'emulatore, con email_verified a scelta.
// Preparazione dei dati: amministratore `Bearer owner` (salta le regole).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/core/geo/vicinanza.dart';

import 'emulatore.dart';

const int _portaStorage = 9199;
const String _bucket = 'demo-popi.appspot.com';
const String _radice = 'projects/demo-popi/databases/(default)/documents';
const String _admin = 'owner';

const String _a = 'utenteA';
const String _b = 'utenteB';

String _b64(Map<String, Object?> d) =>
    base64Url.encode(utf8.encode(jsonEncode(d))).replaceAll('=', '');

String _token(String uid, {bool verificato = true}) {
  final ora = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final intestazione = _b64({'alg': 'none', 'kid': 'x', 'typ': 'JWT'});
  final corpo = _b64({
    'iss': 'https://securetoken.google.com/demo-popi',
    'aud': 'demo-popi',
    'auth_time': ora,
    'user_id': uid,
    'sub': uid,
    'iat': ora,
    'exp': ora + 3600,
    'email': '$uid@prova.it',
    'email_verified': verificato,
    'firebase': {'identities': {}, 'sign_in_provider': 'password'},
  });
  return '$intestazione.$corpo.';
}

final String _tA = _token(_a);
final String _tB = _token(_b);
final String _tANonVerificato = _token(_a, verificato: false);

/// Segnaposto: il valore diventa l'ora del server (REQUEST_TIME).
const String _server = 'SERVER';

/// Segnaposto: il campo non viene inviato.
const String _togli = 'TOGLI';

class _Geo {
  const _Geo(this.lat, this.lng);
  final double lat, lng;
}

Map<String, dynamic> _valore(Object? v) {
  if (v == null) return {'nullValue': null};
  if (v is bool) return {'booleanValue': v};
  if (v is int) return {'integerValue': '$v'};
  if (v is double) return {'doubleValue': v};
  if (v is String) return {'stringValue': v};
  if (v is DateTime) return {'timestampValue': v.toUtc().toIso8601String()};
  if (v is List) {
    return {
      'arrayValue': {'values': v.map(_valore).toList()},
    };
  }
  if (v is _Geo) {
    return {
      'geoPointValue': {'latitude': v.lat, 'longitude': v.lng},
    };
  }
  throw ArgumentError('tipo non supportato: $v');
}

Future<(int, String)> _http(
  String metodo,
  Uri url, {
  Object? corpo,
  String? token,
  String tipo = 'application/json',
}) async {
  final client = HttpClient();
  try {
    final r = await client.openUrl(metodo, url);
    if (corpo != null) r.headers.set('Content-Type', tipo);
    if (token != null) r.headers.set('Authorization', 'Bearer $token');
    if (corpo is List<int>) {
      r.add(corpo);
    } else if (corpo != null) {
      r.add(utf8.encode(jsonEncode(corpo)));
    }
    final risposta = await r.close();
    return (
      risposta.statusCode,
      await const Utf8Decoder(allowMalformed: true).bind(risposta).join(),
    );
  } finally {
    client.close(force: true);
  }
}

Uri _fs(String percorso) =>
    Uri.http('$hostEmulatori:$portaFirestore', percorso);

Future<int> _commit(
  List<Map<String, dynamic>> scritture,
  String? token,
) async => (await _http(
  'POST',
  _fs('/v1/$_radice:commit'),
  corpo: {'writes': scritture},
  token: token,
)).$1;

Map<String, dynamic> _scrittura(
  String percorso,
  Map<String, Object?> campi, {
  bool aggiornamento = false,
}) {
  final fields = <String, dynamic>{};
  final trasf = <Map<String, dynamic>>[];
  campi.forEach((k, v) {
    if (v == _server) {
      trasf.add({'fieldPath': k, 'setToServerValue': 'REQUEST_TIME'});
    } else {
      fields[k] = _valore(v);
    }
  });
  return {
    'update': {'name': '$_radice/$percorso', 'fields': fields},
    'currentDocument': {'exists': aggiornamento},
    if (aggiornamento)
      'updateMask': {
        'fieldPaths': campi.keys.where((x) => campi[x] != _server).toList(),
      },
    if (trasf.isNotEmpty) 'updateTransforms': trasf,
  };
}

Future<int> _scrivi(
  String percorso,
  Map<String, Object?> campi,
  String? token, {
  bool aggiornamento = false,
}) =>
    _commit([_scrittura(percorso, campi, aggiornamento: aggiornamento)], token);

Future<int> _leggi(String percorso, String? token) async =>
    (await _http('GET', _fs('/v1/$_radice/$percorso'), token: token)).$1;

Future<(int, String)> _interrogaTesto(
  List<(String, Object)> filtri,
  String token,
) async {
  final cond = [
    for (final (c, v) in filtri)
      {
        'fieldFilter': {
          'field': {'fieldPath': c},
          'op': 'EQUAL',
          'value': _valore(v),
        },
      },
  ];
  final q = {
    'structuredQuery': {
      'from': [
        {'collectionId': 'profili'},
      ],
      // M2 (papa-vicini.md §11, RV5): le query su profili richiedono limit <= 50.
      'limit': 20,
      if (cond.isNotEmpty)
        'where': cond.length == 1
            ? cond.first
            : {
                'compositeFilter': {'op': 'AND', 'filters': cond},
              },
    },
  };
  return _http('POST', _fs('/v1/$_radice:runQuery'), corpo: q, token: token);
}

Future<int> _interroga(List<(String, Object)> filtri, String token) async =>
    (await _interrogaTesto(filtri, token)).$1;

final DateTime _passato = DateTime.now().toUtc().subtract(
  const Duration(days: 2),
);
final DateTime _recente = DateTime.now().toUtc().subtract(
  const Duration(hours: 1),
);

Map<String, Object?> _profilo([Map<String, Object?> cambi = const {}]) {
  final p = <String, Object?>{
    'nomeVisualizzato': 'Luca',
    'fotoAggiornataIl': null,
    'presentazione': '',
    'interessi': ['calcio', 'bici'],
    'figliNumero': 2,
    'figliFasce': ['3-5', '6-10'],
    'citta': 'Milano',
    'quartiere': 'Brera',
    'paese': 'IT',
    'geohash': 'u0nd9',
    'visibile': true,
    'sospeso': false,
    'completo': true,
    'creatoIl': _server,
    'aggiornatoIl': _server,
    'identitaCambiataIl': _server,
    // P5.0 (adattamento dello sviluppatore): con la zona presente la
    // creazione chiede zonaCambiataIl = ora del server (citta-ricerca §6.1).
    'zonaCambiataIl': _server,
    ...cambi,
  };
  p.removeWhere((_, v) => v == _togli);
  return p;
}

Future<void> _profiloAdmin(
  String uid, [
  Map<String, Object?> cambi = const {},
]) async {
  final r = await _scrivi(
    'profili/$uid',
    _profilo({
      'creatoIl': _passato,
      'aggiornatoIl': _passato,
      'identitaCambiataIl': _passato,
      'zonaCambiataIl': _passato,
      ...cambi,
    }),
    _admin,
  );
  expect(r, 200, reason: 'preparazione profilo $uid');
}

Future<void> _utenteAdmin(String uid) async {
  final r = await _scrivi('utenti/$uid', {
    'maggiorenne': true,
    'maggiorenneDichiaratoIl': _passato,
    'informativaVersione': '2026-12-profilo-provvisoria',
    'informativaAccettataIl': _passato,
    'terminiVersione': '2026-12-provvisori',
    'terminiAccettatiIl': _passato,
    'creatoIl': _passato,
    'aggiornatoIl': _passato,
  }, _admin);
  expect(r, 200, reason: 'preparazione utente $uid');
}

Future<int> _creaA([Map<String, Object?> cambi = const {}]) =>
    _scrivi('profili/$_a', _profilo(cambi), _tA);

Future<int> _aggiornaA(
  Map<String, Object?> campi, [
  Map<String, Object?> base = const {},
]) async {
  await _profiloAdmin(_a, base);
  return _scrivi(
    'profili/$_a',
    {...campi, 'aggiornatoIl': _server},
    _tA,
    aggiornamento: true,
  );
}

// ---------- Storage ----------

String _og(String percorso) => Uri.encodeComponent(percorso);

Future<int> _carica(
  String percorso,
  String? token, {
  List<int>? dati,
  String tipo = 'image/jpeg',
}) async {
  final corpo = dati ?? [0xff, 0xd8, 0xff, 0xe0, ...List.filled(100, 0x30)];
  return (await _http(
    'POST',
    Uri.http('$hostEmulatori:$_portaStorage', '/v0/b/$_bucket/o', {
      'name': percorso,
    }),
    corpo: corpo,
    token: token,
    tipo: tipo,
  )).$1;
}

Future<int> _scarica(String percorso, String? token) async => (await _http(
  'GET',
  Uri.parse(
    'http://$hostEmulatori:$_portaStorage/v0/b/$_bucket/o/${_og(percorso)}?alt=media',
  ),
  token: token,
)).$1;

Future<int> _elimina(String percorso, String? token) async => (await _http(
  'DELETE',
  Uri.parse(
    'http://$hostEmulatori:$_portaStorage/v0/b/$_bucket/o/${_og(percorso)}',
  ),
  token: token,
)).$1;

Future<bool> _storageAttivo() async {
  try {
    return (await _http(
          'GET',
          Uri.http('$hostEmulatori:$_portaStorage', '/'),
        )).$1 >
        0;
  } on Object {
    return false;
  }
}

bool _permesso(int stato) => stato >= 200 && stato < 300;

void definisciRegoleProfilo() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  void caso(
    String codice,
    String descrizione,
    bool atteso,
    Future<int> Function() corpo, {
    bool storage = false,
  }) {
    test(
      '$codice: $descrizione -> ${atteso ? 'consentito' : 'negato'}',
      () async {
        if (motivoSalto != null) {
          markTestSkipped(motivoSalto!);
          return;
        }
        if (storage && !await _storageAttivo()) {
          markTestSkipped('Emulatore Storage spento (porta $_portaStorage)');
          return;
        }
        final stato = await corpo();
        expect(_permesso(stato), atteso, reason: 'HTTP $stato');
      },
    );
  }

  const filtriVisibili = [
    ('completo', true),
    ('visibile', true),
    ('sospeso', false),
  ];
  // SEC-001: i tre filtri più la cella (la stessa del profilo di A).
  const filtriVicini = [...filtriVisibili, ('geohash', 'u0nd9')];

  group('Lettura', () {
    caso('RP1', 'non autenticato legge profili/B visibile', false, () async {
      await _profiloAdmin(_b);
      return _leggi('profili/$_b', null);
    });
    caso('RP2', 'A con email non verificata legge profili/B', false, () async {
      await _profiloAdmin(_b);
      return _leggi('profili/$_b', _tANonVerificato);
    });
    caso('RP3', 'A legge il proprio profilo assente', true, () async {
      final s = await _leggi('profili/$_a', _tA);
      return (s == 200 || s == 404) ? 200 : s;
    });
    caso('RP4', 'A verificato legge profili/B visibile', true, () async {
      await _profiloAdmin(_b);
      return _leggi('profili/$_b', _tA);
    });
    caso(
      'RP5',
      'A senza documenti legge profili/B (nessuna reciprocità)',
      true,
      () async {
        await _profiloAdmin(_b);
        return _leggi('profili/$_b', _tA);
      },
    );
    // SEC-001: la query deve filtrare anche il geohash vicino alla cella
    // del profilo di chi cerca (A ha quindi un profilo in u0nd9).
    caso(
      'RP6',
      'query con completo, visibile, sospeso e geohash',
      true,
      () async {
        await _profiloAdmin(_a);
        await _profiloAdmin(_b);
        return _interroga(filtriVicini, _tA);
      },
    );
    caso('SEC-001', 'query con i tre filtri ma senza geohash', false, () async {
      await _profiloAdmin(_a);
      await _profiloAdmin(_b);
      return _interroga(filtriVisibili, _tA);
    });
    caso('RP28', 'query senza filtro visibile', false, () async {
      await _profiloAdmin(_b);
      return _interroga([('completo', true), ('sospeso', false)], _tA);
    });
    caso('RP28b', 'query senza filtro sospeso', false, () async {
      await _profiloAdmin(_b);
      return _interroga([('completo', true), ('visibile', true)], _tA);
    });
    for (final (codice, campo, v) in [
      ('RP25', 'visibile', false),
      ('RP26', 'sospeso', true),
      ('RP27', 'completo', false),
    ]) {
      caso(codice, 'A legge profili/B con $campo=$v', false, () async {
        await _profiloAdmin(_b, {campo: v});
        return _leggi('profili/$_b', _tA);
      });
      if (codice != 'RP27') {
        caso(
          'RP29',
          'A legge il proprio profilo con $campo=$v',
          true,
          () async {
            await _profiloAdmin(_a, {campo: v});
            return _leggi('profili/$_a', _tA);
          },
        );
      }
    }
    caso(
      'CP39',
      'query filtrata con un profilo nascosto: nessun errore',
      true,
      () async {
        await _profiloAdmin(_a);
        await _profiloAdmin(_b, {'visibile': false});
        return _interroga(filtriVicini, _tA);
      },
    );
    test(
      'CP39: la query filtrata non restituisce il profilo nascosto',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _profiloAdmin(_a);
        await _profiloAdmin(_b, {'visibile': false});
        final r = await _interrogaTesto(filtriVicini, _tA);
        expect(r.$1, 200);
        expect(r.$2.contains('profili/$_b'), isFalse);
      },
    );
  });

  group('Creazione', () {
    caso('RP7', 'A crea profili/A valido', true, _creaA);
    caso(
      'RP8',
      'A con email non verificata crea profili/A',
      false,
      () => _scrivi('profili/$_a', _profilo(), _tANonVerificato),
    );
    caso(
      'RP9',
      'A crea profili/B',
      false,
      () => _scrivi('profili/$_b', _profilo(), _tA),
    );
    for (final extra in <Map<String, Object?>>[
      {'lat': 45.46},
      {'lng': 9.19},
      {'posizione': const _Geo(45.4, 9.1)},
      {'email': 'a@b.it'},
      {
        'nomiFigli': ['x'],
      },
      {'affidabilita': 3},
    ]) {
      caso(
        'RP10',
        'campo non previsto ${extra.keys.first}',
        false,
        () => _creaA(extra),
      );
    }
    for (final g in ['u0nd', 'u0nd9h', 'u0nda', 'u0ndi', 'u0ndl', 'u0ndo']) {
      caso('RP11', 'geohash $g', false, () => _creaA({'geohash': g}));
    }
    caso(
      'RP12',
      'nome di 1 carattere',
      false,
      () => _creaA({'nomeVisualizzato': 'L'}),
    );
    caso(
      'RP12',
      'nome di 31 caratteri',
      false,
      () => _creaA({'nomeVisualizzato': 'a' * 31}),
    );
    caso(
      'RP12+',
      'nome di 30 caratteri accentati',
      true,
      () => _creaA({'nomeVisualizzato': 'ò' * 30}),
    );
    caso(
      'RP13',
      'presentazione di 301',
      false,
      () => _creaA({'presentazione': 'a' * 301}),
    );
    caso(
      'RP13+',
      'presentazione di 300',
      true,
      () => _creaA({'presentazione': 'a' * 300}),
    );
    const dieci = [
      'calcio',
      'corsa',
      'bici',
      'escursioni',
      'nuoto',
      'palestra',
      'parchi',
      'natura',
      'cucina',
      'viaggi',
    ];
    caso('RP14', '0 interessi', false, () => _creaA({'interessi': <String>[]}));
    caso(
      'RP14',
      '11 interessi',
      false,
      () => _creaA({
        'interessi': [...dieci, 'lettura'],
      }),
    );
    caso('RP14+', '10 interessi', true, () => _creaA({'interessi': dieci}));
    caso(
      'RP14',
      'interesse fuori lista',
      false,
      () => _creaA({
        'interessi': ['golf'],
      }),
    );
    caso(
      'RP14',
      'interesse ripetuto',
      false,
      () => _creaA({
        'interessi': ['bici', 'bici'],
      }),
    );
    caso('RP15', 'figliNumero 11', false, () => _creaA({'figliNumero': 11}));
    caso('RP15', 'figliNumero -1', false, () => _creaA({'figliNumero': -1}));
    caso(
      'RP15',
      'fascia fuori lista',
      false,
      () => _creaA({
        'figliFasce': ['18+'],
      }),
    );
    caso(
      'RP15',
      'fascia ripetuta',
      false,
      () => _creaA({
        'figliFasce': ['0-2', '0-2'],
      }),
    );
    caso(
      'RP16',
      'figliNumero null e fasce vuote',
      true,
      () => _creaA({'figliNumero': null, 'figliFasce': <String>[]}),
    );
    caso('RP17', 'completo false', false, () => _creaA({'completo': false}));
    caso('RP17', 'senza citta', false, () => _creaA({'citta': _togli}));
    caso(
      'RP18',
      'creatoIl non del server',
      false,
      () => _creaA({'creatoIl': _passato}),
    );
    caso(
      'RP18',
      'aggiornatoIl non del server',
      false,
      () => _creaA({'aggiornatoIl': _passato}),
    );
    caso(
      'RP18',
      'fotoAggiornataIl non del server',
      false,
      () => _creaA({'fotoAggiornataIl': _passato}),
    );
    caso(
      'RP18+',
      'fotoAggiornataIl = ora del server',
      true,
      () => _creaA({'fotoAggiornataIl': _server}),
    );
    caso('RP31', 'visibile false', true, () => _creaA({'visibile': false}));
    caso(
      'RP31',
      'paese FR (CP37)',
      true,
      () => _creaA({
        'paese': 'FR',
        'citta': 'Nice',
        'quartiere': null,
        'geohash': 'spv2b',
      }),
    );
    for (final p in [_togli, 'it', 'I', 'ITA', 'I1']) {
      caso('RP32', "paese '$p'", false, () => _creaA({'paese': p}));
    }
    caso(
      'RP33',
      'crea con sospeso true',
      false,
      () => _creaA({'sospeso': true}),
    );
    for (final nome in [
      '---',
      '12 34',
      'mario@mail.it',
      'HTTP sito',
      'www.sito',
      '3331234567',
    ]) {
      caso(
        'RP38',
        "nome '$nome'",
        false,
        () => _creaA({'nomeVisualizzato': nome}),
      );
    }
    for (final nome in ['Łukasz', 'Ζήσης', 'Ян', 'José-María', 'Papà 12345']) {
      caso(
        'RP38+',
        "nome '$nome' (\\p{L})",
        true,
        () => _creaA({'nomeVisualizzato': nome}),
      );
    }
    for (final pres in [
      'scrivimi a x@y.it',
      'riga uno\nvedi www.x.it',
      'chiama 3331234567',
      'riga\nHttps://x',
    ]) {
      caso(
        'RP38',
        "presentazione '${pres.replaceAll('\n', r'\n')}'",
        false,
        () => _creaA({'presentazione': pres}),
      );
    }
    caso(
      'RP38+',
      'presentazione su più righe senza contenuti vietati',
      true,
      () => _creaA({'presentazione': 'Due figli.\nBici e calcetto.'}),
    );
  });

  group('Aggiornamento', () {
    caso(
      'RP19',
      'nuova presentazione',
      true,
      () => _aggiornaA({'presentazione': 'Ciao'}),
    );
    caso('RP9', 'A aggiorna profili/B', false, () async {
      await _profiloAdmin(_b);
      return _scrivi(
        'profili/$_b',
        {'presentazione': 'x', 'aggiornatoIl': _server},
        _tA,
        aggiornamento: true,
      );
    });
    caso(
      'RP20',
      'modifica creatoIl',
      false,
      () => _aggiornaA({'creatoIl': _recente}),
    );
    caso('RP18', 'aggiornatoIl non del server', false, () async {
      await _profiloAdmin(_a);
      return _scrivi(
        'profili/$_a',
        {'presentazione': 'x', 'aggiornatoIl': _recente},
        _tA,
        aggiornamento: true,
      );
    });
    caso(
      'RP18',
      'fotoAggiornataIl cambiata non del server',
      false,
      () => _aggiornaA({'fotoAggiornataIl': _recente}),
    );
    caso(
      'RP18+',
      'fotoAggiornataIl = ora del server',
      true,
      () => _aggiornaA({'fotoAggiornataIl': _server}),
    );
    caso(
      'CP22',
      'fotoAggiornataIl -> null (foto rimossa)',
      true,
      () => _aggiornaA(
        {'fotoAggiornataIl': null},
        {'fotoAggiornataIl': _passato},
      ),
    );
    caso('RP21', 'A cancella profili/A', false, () async {
      await _profiloAdmin(_a);
      return (await _http(
        'DELETE',
        _fs('/v1/$_radice/profili/$_a'),
        token: _tA,
      )).$1;
    });
    caso(
      'RP30',
      'visibile false senza toccare nome e zona',
      true,
      () => _aggiornaA({'visibile': false}),
    );
    caso(
      'RP30',
      'visibile di nuovo true',
      true,
      () => _aggiornaA({'visibile': true}, {'visibile': false}),
    );
    caso(
      'RP33',
      'sospeso da false a true',
      false,
      () => _aggiornaA({'sospeso': true}),
    );
    caso(
      'RP33',
      'sospeso da true a false',
      false,
      () => _aggiornaA({'sospeso': false}, {'sospeso': true}),
    );
    caso(
      'RP35',
      'nome cambiato entro 24 ore',
      false,
      () => _aggiornaA(
        {'nomeVisualizzato': 'Marco', 'identitaCambiataIl': _server},
        {'identitaCambiataIl': _recente},
      ),
    );
    caso(
      'RP35',
      'geohash cambiato entro 24 ore (P5.0: limite su zonaCambiataIl)',
      false,
      () => _aggiornaA(
        {'geohash': 'u0nd8', 'zonaCambiataIl': _server},
        {'zonaCambiataIl': _recente},
      ),
    );
    caso(
      'RP35',
      'nome cambiato senza identitaCambiataIl',
      false,
      () => _aggiornaA({'nomeVisualizzato': 'Marco'}),
    );
    caso(
      'RP35',
      'identitaCambiataIl toccata senza cambio di identità',
      false,
      () => _aggiornaA({'identitaCambiataIl': _server}),
    );
    caso(
      'RP36',
      'nome cambiato dopo 24 ore con identitaCambiataIl',
      true,
      () => _aggiornaA({
        'nomeVisualizzato': 'Marco',
        'identitaCambiataIl': _server,
      }),
    );
    caso(
      'RP36',
      'zona cambiata dopo 24 ore (P5.0: con zonaCambiataIl)',
      true,
      () => _aggiornaA({
        'citta': 'Roma',
        'geohash': 'sr2yk',
        'quartiere': null,
        'zonaCambiataIl': _server,
      }),
    );
    caso(
      'RP37',
      'scrittura meno di 10 s dopo aggiornatoIl',
      false,
      () => _aggiornaA(
        {'presentazione': 'x'},
        {
          'aggiornatoIl': DateTime.now().toUtc().subtract(
            const Duration(seconds: 3),
          ),
        },
      ),
    );
    for (final campi in <Map<String, Object?>>[
      {'quartiere': null},
      {'presentazione': 'nuova'},
      {
        'interessi': ['nuoto'],
      },
      {
        'figliNumero': 3,
        'figliFasce': ['inArrivo'],
      },
    ]) {
      caso(
        'RP39',
        'entro 24 ore cambia ${campi.keys.toList()}',
        true,
        () => _aggiornaA(campi, {'identitaCambiataIl': _recente}),
      );
    }
    caso(
      'RP10',
      'aggiunge lat in aggiornamento',
      false,
      () => _aggiornaA({'lat': 45.0}),
    );
  });

  group('utenti/{uid} e affidabilità', () {
    caso('RP22', 'utenti/A + cittaManuale booleano', true, () async {
      await _utenteAdmin(_a);
      return _scrivi(
        'utenti/$_a',
        {'cittaManuale': true, 'aggiornatoIl': _server},
        _tA,
        aggiornamento: true,
      );
    });
    for (final extra in <Map<String, Object?>>[
      {'cittaManuale': 'sì'},
      {'posizioneConsentita': true},
      // M2: raggioKm 5/10/25 è ammesso (RV11); resta negato un valore fuori elenco.
      {'raggioKm': 7},
      {'lat': 45.0},
    ]) {
      caso('RP23', 'utenti/A con $extra', false, () async {
        await _utenteAdmin(_a);
        return _scrivi(
          'utenti/$_a',
          {...extra, 'aggiornatoIl': _server},
          _tA,
          aggiornamento: true,
        );
      });
    }
    caso('PM', 'utenti/A/affidabilita/x negato', false, () async {
      await _utenteAdmin(_a);
      return _scrivi('utenti/$_a/affidabilita/x', {'livello': 1}, _tA);
    });
    caso(
      'PM',
      'affidabilita/A negato (scrittura)',
      false,
      () => _scrivi('affidabilita/$_a', {'livello': 1}, _tA),
    );
    caso(
      'PM',
      'affidabilita/A negato (lettura)',
      false,
      () => _leggi('affidabilita/$_a', _tA),
    );

    test('CP5 e CP13: batch profilo + utenti.cittaManuale, senza coordinate nel profilo', () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      await _utenteAdmin(_a);
      final w1 = _scrittura('profili/$_a', _profilo());
      final w2 = _scrittura('utenti/$_a', {
        'cittaManuale': false,
        'aggiornatoIl': _server,
      }, aggiornamento: true);
      expect(await _commit([w1, w2], _tA), 200);
      final r = await _http(
        'GET',
        _fs('/v1/$_radice/profili/$_a'),
        token: _admin,
      );
      expect(r.$1, 200);
      for (final k in [
        'geoPointValue',
        'doubleValue',
        '"lat"',
        '"lng"',
        'latitudine',
        'longitudine',
        '"posizione"',
      ]) {
        expect(r.$2.contains(k), isFalse, reason: 'il profilo contiene $k');
      }
    });
  });

  group('Storage', () {
    const foto = 'profili/$_a/foto.jpg';
    const fotoB = 'profili/$_b/foto.jpg';
    // SEC-008: la foto di B è leggibile solo se B ha un profilo visibile.
    Future<void> fotoDiB() async {
      await _profiloAdmin(_b);
      expect(
        _permesso(await _carica(fotoB, _tB)),
        isTrue,
        reason: 'preparazione foto B',
      );
    }

    caso(
      'RS1',
      'non autenticato carica',
      false,
      () => _carica(foto, null),
      storage: true,
    );
    caso(
      'RS4',
      'A carica la propria foto jpeg < 1 MB',
      true,
      () => _carica(foto, _tA),
      storage: true,
    );
    caso('RS1', 'non autenticato legge', false, () async {
      await fotoDiB();
      return _scarica(fotoB, null);
    }, storage: true);
    caso('RS2', 'A verificato legge profili/B/foto.jpg', true, () async {
      await fotoDiB();
      return _scarica(fotoB, _tA);
    }, storage: true);
    caso('RS3', 'A non verificato legge profili/B/foto.jpg', false, () async {
      await fotoDiB();
      return _scarica(fotoB, _tANonVerificato);
    }, storage: true);
    caso(
      'RS5',
      'A carica profili/B/foto.jpg',
      false,
      () => _carica(fotoB, _tA),
      storage: true,
    );
    caso(
      'RS6',
      'A carica 1 MB esatto',
      false,
      () => _carica(foto, _tA, dati: List.filled(1024 * 1024, 0x30)),
      storage: true,
    );
    caso(
      'RS6+',
      'A carica 1 MB meno 1 byte',
      true,
      () => _carica(foto, _tA, dati: List.filled(1024 * 1024 - 1, 0x30)),
      storage: true,
    );
    caso(
      'RS7',
      'contentType image/png',
      false,
      () => _carica(foto, _tA, tipo: 'image/png'),
      storage: true,
    );
    caso(
      'RS7',
      'contentType text/plain',
      false,
      () => _carica(foto, _tA, tipo: 'text/plain'),
      storage: true,
    );
    caso(
      'RS8',
      'A carica profili/A/altro.jpg',
      false,
      () => _carica('profili/$_a/altro.jpg', _tA),
      storage: true,
    );
    caso(
      'RS8',
      'A carica altro/percorso.jpg',
      false,
      () => _carica('altro/percorso.jpg', _tA),
      storage: true,
    );
    caso(
      'RS-NV',
      'A non verificato carica la propria foto',
      false,
      () => _carica(foto, _tANonVerificato),
      storage: true,
    );
    caso('RS10', 'A cancella profili/B/foto.jpg', false, () async {
      await fotoDiB();
      return _elimina(fotoB, _tA);
    }, storage: true);
    caso('RS9', 'A cancella profili/A/foto.jpg', true, () async {
      expect(
        _permesso(await _carica(foto, _tA)),
        isTrue,
        reason: 'preparazione foto A',
      );
      return _elimina(foto, _tA);
    }, storage: true);
  });
}

// ---------- Papà vicini (RV1-RV15, papa-vicini.md §11) ----------

/// Esegue la query vicini di §4.3 e restituisce (stato, corpo).
Future<(int, String)> _viciniTesto(
  List<String> celle,
  String token, {
  int? limite = 20,
  bool completo = true,
  bool visibile = true,
  bool sospeso = false,
  String? dopo,
}) async {
  Map<String, dynamic> uguale(String campo, bool v) => {
    'fieldFilter': {
      'field': {'fieldPath': campo},
      'op': 'EQUAL',
      'value': _valore(v),
    },
  };
  final filtri = <Map<String, dynamic>>[
    if (completo) uguale('completo', true),
    if (visibile) uguale('visibile', true),
    if (!sospeso) uguale('sospeso', false),
    {
      'fieldFilter': {
        'field': {'fieldPath': 'geohash'},
        'op': 'IN',
        'value': _valore(celle),
      },
    },
  ];
  final q = {
    'structuredQuery': {
      'from': [
        {'collectionId': 'profili'},
      ],
      'where': {
        'compositeFilter': {'op': 'AND', 'filters': filtri},
      },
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
            {'referenceValue': '$_radice/profili/$dopo'},
          ],
          'before': false,
        },
    },
  };
  return _http('POST', _fs('/v1/$_radice:runQuery'), corpo: q, token: token);
}

/// Identificativi dei documenti restituiti da una runQuery.
List<String> _idRisultati(String corpo) => [
  for (final m in RegExp(
    r'"name":\s*"[^"]*/profili/([^"/]+)"',
  ).allMatches(corpo))
    m.group(1)!,
];

void definisciRegoleVicini() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  void caso(
    String codice,
    String descrizione,
    bool atteso,
    Future<int> Function() corpo,
  ) {
    test(
      '$codice: $descrizione -> ${atteso ? 'consentito' : 'negato'}',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        final stato = await corpo();
        expect(_permesso(stato), atteso, reason: 'HTTP $stato');
      },
    );
  }

  const mia = 'u0nd9';
  final cinque = celleEntroRaggio(mia, 5).values.expand((c) => c).toList();
  final tutte = celleEntroRaggio(mia, 25).values.expand((c) => c).toList();

  // §12.1: P0..P7 (celle e distanze), più PN nascosto, PS sospeso, PI incompleto.
  const celleProva = {
    'p0': 'u0nd9',
    'p1': 'u0ndd',
    'p2': 'u0ndc',
    'p3': 'u0ndf',
    'p4': 'u0ne1',
    'p5': 'u0nds',
    'p6': 'u0nf8',
    'p7': 'u0nf9',
  };
  Future<void> semina() async {
    for (final e in celleProva.entries) {
      await _profiloAdmin(e.key, {'geohash': e.value});
    }
    await _profiloAdmin('pn', {'geohash': mia, 'visibile': false});
    await _profiloAdmin('ps', {'geohash': mia, 'sospeso': true});
    await _profiloAdmin('pi', {'geohash': mia, 'completo': false});
    // SEC-001: la query è ammessa solo vicino alla cella del PROPRIO
    // profilo, quindi A deve averne uno (nascosto, per non comparire).
    await _profiloAdmin(_a, {'geohash': mia, 'visibile': false});
  }

  Future<int> vicini(
    List<String> celle, {
    String? token,
    int? limite = 20,
  }) async => (await _viciniTesto(celle, token ?? _tA, limite: limite)).$1;

  group('Query vicini', () {
    test('sanità: celle di prova attese (5, 17, 117; gruppi da al più 24)', () {
      expect(cinque, hasLength(5));
      expect(celleEntroRaggio(mia, 10).values.expand((c) => c), hasLength(17));
      expect(tutte, hasLength(117));
      expect(pianoQuery(mia, 25).every((g) => g.celle.length <= 24), isTrue);
    });
    caso('RV1', '5 celle, tre filtri, limit 20', true, () async {
      await semina();
      return vicini(cinque);
    });
    caso('RV2', '24 celle (massimo reale per query)', true, () async {
      await semina();
      return vicini(tutte.take(24).toList());
    });
    test('RV2b: oltre 24 celle (25) la query è rifiutata', () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      await semina();
      final r = await _viciniTesto(tutte.take(25).toList(), _tA);
      expect(_permesso(r.$1), isFalse, reason: 'HTTP ${r.$1} ${r.$2}');
    });
    test('RV2c: tutte le 117 celle in una sola query sono rifiutate', () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      final r = await _viciniTesto(tutte, _tA);
      expect(_permesso(r.$1), isFalse, reason: 'HTTP ${r.$1}');
    });
    for (final (nome, c, v, s) in [
      ('senza completo', false, true, false),
      ('senza visibile', true, false, false),
      ('senza sospeso', true, true, true),
    ]) {
      test('RV3: $nome -> negato', () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await semina();
        final r = await _viciniTesto(
          cinque,
          _tA,
          completo: c,
          visibile: v,
          sospeso: s,
        );
        expect(_permesso(r.$1), isFalse, reason: 'HTTP ${r.$1}');
      });
    }
    caso('RV4', 'utente non verificato', false, () async {
      await semina();
      return vicini(cinque, token: _tANonVerificato);
    });
    test('RV4b: utente non autenticato -> negato', () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      final r = await _http(
        'POST',
        _fs('/v1/$_radice:runQuery'),
        corpo: {
          'structuredQuery': {
            'from': [
              {'collectionId': 'profili'},
            ],
            'limit': 20,
          },
        },
      );
      expect(_permesso(r.$1), isFalse);
    });
    caso('RV5', 'limit 51', false, () => vicini(cinque, limite: 51));
    caso('RV5b', 'senza limit', false, () => vicini(cinque, limite: null));
    caso('RV5c', 'limit 1000', false, () => vicini(cinque, limite: 1000));
    caso('RV6', 'limit 50', true, () async {
      await semina();
      return vicini(cinque, limite: 50);
    });
    caso('RV6b', 'limit 1', true, () async {
      await semina();
      return vicini(cinque, limite: 1);
    });

    test(
      'RV7: nascosto, sospeso e incompleto non compaiono nei risultati',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await semina();
        final r = await _viciniTesto(cinque, _tA);
        expect(r.$1, 200);
        final id = _idRisultati(r.$2);
        expect(id, containsAll(['p0', 'p1', 'p2']));
        expect(id, isNot(contains('pn')));
        expect(id, isNot(contains('ps')));
        expect(id, isNot(contains('pi')));
        expect(
          id,
          isNot(contains('p3')),
          reason: 'p3 non è nelle celle entro 5 km',
        );
      },
    );
    test(
      'RV7b: a 25 km (tutti i gruppi) compaiono P0-P6 e mai P7, PN, PS, PI',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await semina();
        final trovati = <String>{};
        for (final g in pianoQuery(mia, 25)) {
          final r = await _viciniTesto(g.celle, _tA);
          expect(r.$1, 200);
          trovati.addAll(_idRisultati(r.$2));
        }
        expect(trovati, {'p0', 'p1', 'p2', 'p3', 'p4', 'p5', 'p6'});
      },
    );
    test(
      'Paginazione: pagine da 2 con startAt non ripetono né perdono profili',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await semina();
        final tutti = _idRisultati(
          (await _viciniTesto(cinque, _tA, limite: 50)).$2,
        );
        expect(tutti, hasLength(3));
        final visti = <String>[];
        String? ultimo;
        for (var pagina = 0; pagina < 5; pagina++) {
          final r = await _viciniTesto(cinque, _tA, limite: 2, dopo: ultimo);
          expect(r.$1, 200);
          var id = _idRisultati(r.$2);
          // startAt con before=false include il cursore: lo scartiamo.
          if (ultimo != null) id = id.where((x) => x != ultimo).toList();
          if (id.isEmpty) break;
          visti.addAll(id);
          ultimo = id.last;
        }
        expect(visti.toSet(), tutti.toSet());
        expect(visti, hasLength(tutti.length), reason: 'nessun duplicato');
      },
    );
    test(
      'Privacy: i risultati non espongono posizione, email né geohash6',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await semina();
        final r = await _viciniTesto(cinque, _tA);
        expect(r.$1, 200);
        for (final k in [
          'geoPointValue',
          '"lat"',
          '"lng"',
          'latitudine',
          'longitudine',
          '"posizione"',
          'geohash6',
          'email',
          'raggioKm',
          'posizioneConsentita',
        ]) {
          expect(
            r.$2.contains(k),
            isFalse,
            reason: 'i risultati contengono $k',
          );
        }
      },
    );
  });

  // SEC-001 (docs/SICUREZZA.md): la query è ammessa solo su celle il cui
  // centro è entro 26 km (25 + 1 di tolleranza) dalla cella del PROPRIO
  // profilo. Le regole calcolano la distanza: qui si prova che i gruppi del
  // telefono passano ovunque nel mondo e che le celle lontane no.
  group('Zona della query (SEC-001)', () {
    // Cella spostata di [righe] righe verso nord rispetto a [cella].
    String aNord(String cella, int righe) {
      final c = centroGeohash(cella);
      return codificaGeohash(
        Punto(c.latitudine + righe * latoCellaGradi, c.longitudine),
        5,
      );
    }

    caso(
      'SEC-001',
      'cella lontana (Roma) con profilo a Milano',
      false,
      () async {
        await semina();
        return vicini(['sr2yk']);
      },
    );
    test('SEC-001: cella a 6 righe (circa 29 km) -> negato', () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      await semina();
      final lontana = aNord(mia, 6);
      expect(distanzaTraCelleKm(mia, lontana), greaterThan(26));
      final r = await _viciniTesto([lontana], _tA);
      expect(_permesso(r.$1), isFalse, reason: 'HTTP ${r.$1}');
    });
    test('SEC-001: cella a 5 righe (circa 24 km) -> consentito', () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      await semina();
      final vicina = aNord(mia, 5);
      expect(tutte, contains(vicina));
      final r = await _viciniTesto([vicina], _tA);
      expect(_permesso(r.$1), isTrue, reason: 'HTTP ${r.$1} ${r.$2}');
    });
    caso('SEC-001', '5 celle vicine più una lontana', false, () async {
      await semina();
      return vicini([...cinque, 'sr2yk']);
    });
    caso('SEC-001', 'chi cerca non ha un profilo', false, () async {
      for (final e in celleProva.entries) {
        await _profiloAdmin(e.key, {'geohash': e.value});
      }
      return vicini(cinque);
    });
    caso(
      'SEC-001',
      'profilo di chi cerca a Roma, celle di Milano',
      false,
      () async {
        for (final e in celleProva.entries) {
          await _profiloAdmin(e.key, {'geohash': e.value});
        }
        await _profiloAdmin(_a, {'geohash': 'sr2yk', 'visibile': false});
        return vicini(cinque);
      },
    );
    // Il calcolo delle regole (coseno, antimeridiano, latitudini alte) deve
    // ammettere TUTTI i gruppi a 25 km del telefono, anche lontano da Milano.
    for (final (luogo, punto) in [
      ('Oslo (60° N)', const Punto(59.91, 10.75)),
      ('Rovaniemi (66° N)', const Punto(66.5, 25.7)),
      ('Quito (equatore)', const Punto(-0.18, -78.47)),
      ('Figi (antimeridiano)', const Punto(-17.0, 179.99)),
      ('Auckland (36° S)', const Punto(-36.85, 174.76)),
    ]) {
      test('SEC-001: a $luogo tutti i gruppi a 25 km -> consentiti', () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        final cella = codificaGeohash(punto, 5);
        await _profiloAdmin(_a, {'geohash': cella, 'visibile': false});
        for (final g in pianoQuery(cella, 25)) {
          final r = await _viciniTesto(g.celle, _tA);
          expect(r.$1, 200, reason: '$luogo ${g.celle}: ${r.$2}');
        }
        final fuori = aNord(cella, 6);
        final r = await _viciniTesto([fuori], _tA);
        expect(_permesso(r.$1), isFalse, reason: '$luogo: cella a 29 km');
      });
    }
  });

  group('Scheda e utenti', () {
    caso('RV8', 'A verificato legge profili/B visibile', true, () async {
      await _profiloAdmin(_b);
      return _leggi('profili/$_b', _tA);
    });
    for (final (nome, cambi) in [
      ('nascosto', {'visibile': false}),
      ('sospeso', {'sospeso': true}),
      ('incompleto', {'completo': false}),
    ]) {
      caso('RV9', 'A legge profili/B $nome', false, () async {
        await _profiloAdmin(_b, cambi);
        return _leggi('profili/$_b', _tA);
      });
    }
    caso('RV10', 'A legge il proprio profilo nascosto con get', true, () async {
      await _profiloAdmin(_a, {'visibile': false});
      return _leggi('profili/$_a', _tA);
    });
    caso('Privacy', 'B non legge utenti/A (raggioKm privato)', false, () async {
      await _utenteAdmin(_a);
      return _leggi('utenti/$_a', _tB);
    });
    caso('Privacy', 'A legge il proprio utenti/A', true, () async {
      await _utenteAdmin(_a);
      return _leggi('utenti/$_a', _tA);
    });
    caso('Privacy', 'A non elenca la raccolta utenti', false, () async {
      await _utenteAdmin(_b);
      return (await _http(
        'POST',
        _fs('/v1/$_radice:runQuery'),
        token: _tA,
        corpo: {
          'structuredQuery': {
            'from': [
              {'collectionId': 'utenti'},
            ],
            'limit': 20,
          },
        },
      )).$1;
    });

    Future<int> raggio(
      Object? v, {
      String uid = _a,
      String? token,
      bool server = true,
    }) async {
      await _utenteAdmin(uid);
      return _scrivi(
        'utenti/$uid',
        {'raggioKm': v, 'aggiornatoIl': server ? _server : _passato},
        token ?? _tA,
        aggiornamento: true,
      );
    }

    for (final km in [5, 10, 25]) {
      caso('RV11', 'raggioKm $km', true, () => raggio(km));
    }
    for (final v in <Object>[2, 7, 50, 0, -5, '10', 10.5, 10.0, 100]) {
      caso('RV12', 'raggioKm ${v.runtimeType} $v', false, () => raggio(v));
    }
    caso(
      'RV12b',
      'raggioKm 10 senza aggiornatoIl == request.time',
      false,
      () => raggio(10, server: false),
    );
    caso(
      'RV13',
      'A scrive raggioKm su utenti/B',
      false,
      () => raggio(10, uid: _b, token: _tA),
    );
    for (final extra in <Map<String, Object?>>[
      {'posizioneConsentita': true},
      {'lat': 45.0},
      {
        'filtri': ['calcio'],
      },
    ]) {
      caso('RV14', 'utenti/A con $extra', false, () async {
        await _utenteAdmin(_a);
        return _scrivi(
          'utenti/$_a',
          {...extra, 'aggiornatoIl': _server},
          _tA,
          aggiornamento: true,
        );
      });
    }
    caso(
      'RV15',
      'crea profili/A con campo posizione GeoPoint',
      false,
      () => _creaA({'posizione': const _Geo(45.46, 9.19)}),
    );
    caso(
      'RV15',
      'crea profili/A con geohash6',
      false,
      () => _creaA({'geohash6': 'u0nd9x'}),
    );
    caso(
      'RV15',
      'aggiorna profili/A con geohash6',
      false,
      () => _aggiornaA({'geohash6': 'u0nd9x'}),
    );
    caso(
      'RV15',
      'aggiorna profili/A con posizione',
      false,
      () => _aggiornaA({'posizione': const _Geo(45.46, 9.19)}),
    );
  });
}
