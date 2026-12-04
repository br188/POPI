// Regole della zona di casa facoltativa RR1-RR14 (specifica citta-ricerca.md
// §6.4, P5.0b), provate contro l'emulatore Firestore via REST.
//
//   firebase emulators:exec --project demo-popi --only auth,firestore,storage \
//     "flutter test test/regole"
//
// Token: JWT non firmati accettati dall'emulatore. Preparazione dei dati:
// amministratore `Bearer owner` (salta le regole).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/vicinanza.dart';

import 'emulatore.dart';

const String _radice = 'projects/demo-popi/databases/(default)/documents';
const String _admin = 'owner';
const String _a = 'utenteA';
const String _b = 'utenteB';
const String _server = 'SERVER';
const String _togli = 'TOGLI';

String _b64(Map<String, Object?> d) =>
    base64Url.encode(utf8.encode(jsonEncode(d))).replaceAll('=', '');

String _token(String uid) {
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
    'email_verified': true,
    'firebase': {'identities': {}, 'sign_in_provider': 'password'},
  });
  return '$intestazione.$corpo.';
}

final String _tA = _token(_a);
final String _tB = _token(_b);

Map<String, dynamic> _valore(Object? v) {
  if (v == null) return {'nullValue': null};
  if (v is bool) return {'booleanValue': v};
  if (v is int) return {'integerValue': '$v'};
  if (v is String) return {'stringValue': v};
  if (v is DateTime) return {'timestampValue': v.toUtc().toIso8601String()};
  if (v is List) {
    return {
      'arrayValue': {'values': v.map(_valore).toList()},
    };
  }
  throw ArgumentError('tipo non supportato: $v');
}

Future<(int, String)> _http(
  String metodo,
  Uri url, {
  Object? corpo,
  String? token,
}) async {
  final client = HttpClient();
  try {
    final r = await client.openUrl(metodo, url);
    if (corpo != null) r.headers.set('Content-Type', 'application/json');
    if (token != null) r.headers.set('Authorization', 'Bearer $token');
    if (corpo != null) r.add(utf8.encode(jsonEncode(corpo)));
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

/// [eliminati]: campi tolti dal documento (nella maschera, senza valore).
Map<String, dynamic> _scrittura(
  String percorso,
  Map<String, Object?> campi, {
  bool aggiornamento = false,
  List<String> eliminati = const [],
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
        'fieldPaths': [
          ...campi.keys.where((x) => campi[x] != _server),
          ...eliminati,
        ],
      },
    if (trasf.isNotEmpty) 'updateTransforms': trasf,
  };
}

/// Mezzanotte UTC di oggi (giorno del contatore SEC-015).
DateTime _oggiUtc() {
  final n = DateTime.now().toUtc();
  return DateTime.utc(n.year, n.month, n.day);
}

/// BUG-014: A dichiara il centro dell'area di ricerca nel proprio
/// documento privato utenti/A (come fa il telefono prima di cercare).
Future<void> _areaRicerca(String cella) async {
  await _utenteAdmin(_a);
  final s = await _scrivi(
    'utenti/$_a',
    {
      'areaRicerca': cella,
      // SEC-015: ogni cambio di area conta nel contatore giornaliero
      // (documento appena scritto: è il primo cambio di oggi).
      'areaGiorno': _oggiUtc(),
      'areeNelGiorno': 1,
      'aggiornatoIl': _server,
    },
    _tA,
    aggiornamento: true,
  );
  expect(s, 200, reason: 'area di ricerca');
}

Future<int> _scrivi(
  String percorso,
  Map<String, Object?> campi,
  String? token, {
  bool aggiornamento = false,
}) =>
    _commit([_scrittura(percorso, campi, aggiornamento: aggiornamento)], token);

final DateTime _passato = DateTime.now().toUtc().subtract(
  const Duration(days: 2),
);
DateTime _oreFa(int h) =>
    DateTime.now().toUtc().subtract(Duration(hours: h, minutes: 1));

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
    'zonaCambiataIl': _server,
    ...cambi,
  };
  p.removeWhere((_, v) => v == _togli);
  return p;
}

/// Profilo senza zona come lo crea l'onboarding P5.0.
Map<String, Object?> _senzaZona([Map<String, Object?> cambi = const {}]) =>
    _profilo({..._nessunaZona, 'zonaCambiataIl': null, ...cambi});

const Map<String, Object?> _nessunaZona = {
  'citta': null,
  'quartiere': null,
  'paese': null,
  'geohash': null,
};
const Map<String, Object?> _baseSenzaZona = {
  ..._nessunaZona,
  'zonaCambiataIl': null,
};
const Map<String, Object?> _roma = {
  'citta': 'Roma',
  'quartiere': null,
  'paese': 'IT',
  'geohash': 'sr2yk',
};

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

Future<void> _utenteAdmin(String uid, [bool cittaManuale = true]) async {
  final r = await _scrivi('utenti/$uid', {
    'maggiorenne': true,
    'maggiorenneDichiaratoIl': _passato,
    'informativaVersione': '2027-01-citta-provvisoria',
    'informativaAccettataIl': _passato,
    'terminiVersione': '2026-12-provvisori',
    'terminiAccettatiIl': _passato,
    'creatoIl': _passato,
    'aggiornatoIl': _passato,
    'cittaManuale': cittaManuale,
  }, _admin);
  expect(r, 200, reason: 'preparazione utente $uid');
}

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

Future<(int, String)> _vicini(List<String> celle, String token) {
  Map<String, dynamic> uguale(String c, bool v) => {
    'fieldFilter': {
      'field': {'fieldPath': c},
      'op': 'EQUAL',
      'value': _valore(v),
    },
  };
  return _http(
    'POST',
    _fs('/v1/$_radice:runQuery'),
    token: token,
    corpo: {
      'structuredQuery': {
        'from': [
          {'collectionId': 'profili'},
        ],
        'where': {
          'compositeFilter': {
            'op': 'AND',
            'filters': [
              uguale('completo', true),
              uguale('visibile', true),
              uguale('sospeso', false),
              {
                'fieldFilter': {
                  'field': {'fieldPath': 'geohash'},
                  'op': 'IN',
                  'value': _valore(celle),
                },
              },
            ],
          },
        },
        'orderBy': [
          {
            'field': {'fieldPath': '__name__'},
            'direction': 'ASCENDING',
          },
        ],
        'limit': 20,
      },
    },
  );
}

List<String> _id(String corpo) => [
  for (final m in RegExp(
    r'"name":\s*"[^"]*/profili/([^"/]+)"',
  ).allMatches(corpo))
    m.group(1)!,
];

bool _ok(int stato) => stato >= 200 && stato < 300;

void definisciRegoleZona() {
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
        expect(_ok(stato), atteso, reason: 'HTTP $stato');
      },
    );
  }

  final celleRoma = celleEntroRaggio(
    'sr2yk',
    5,
  ).values.expand((c) => c).toList();
  final celleMilano = celleEntroRaggio(
    'u0nd9',
    5,
  ).values.expand((c) => c).toList();

  group('Creazione e coerenza (RR1-RR3)', () {
    caso(
      'RR1',
      'creazione senza zona e zonaCambiataIl null',
      true,
      () => _scrivi('profili/$_a', _senzaZona(), _tA),
    );
    caso(
      'RR1',
      'creazione senza zona con zonaCambiataIl = ora (non null)',
      false,
      () =>
          _scrivi('profili/$_a', _senzaZona({'zonaCambiataIl': _server}), _tA),
    );
    caso(
      'RR1',
      'creazione con zona e zonaCambiataIl = ora',
      true,
      () => _scrivi('profili/$_a', _profilo(), _tA),
    );
    caso(
      'RR2',
      'creazione con citta e geohash null',
      false,
      () => _scrivi('profili/$_a', _senzaZona({'citta': 'Roma'}), _tA),
    );
    caso(
      'RR2',
      'creazione con geohash e citta null',
      false,
      () => _scrivi('profili/$_a', _senzaZona({'geohash': 'sr2yk'}), _tA),
    );
    caso(
      'RR2',
      'creazione con paese solo',
      false,
      () => _scrivi('profili/$_a', _senzaZona({'paese': 'IT'}), _tA),
    );
    caso(
      'RR2',
      'creazione con citta e geohash ma paese null',
      false,
      () => _scrivi('profili/$_a', _profilo({'paese': null}), _tA),
    );
    caso(
      'RR2',
      'aggiornamento: citta valorizzata e geohash null',
      false,
      () => _aggiornaA({
        'citta': 'Roma',
        'zonaCambiataIl': _server,
      }, _baseSenzaZona),
    );
    caso(
      'RR2',
      'aggiornamento: geohash senza citta',
      false,
      () => _aggiornaA({
        'geohash': 'sr2yk',
        'paese': 'IT',
        'zonaCambiataIl': _server,
      }, _baseSenzaZona),
    );
    caso(
      'RR3',
      'creazione con quartiere e citta null',
      false,
      () => _scrivi('profili/$_a', _senzaZona({'quartiere': 'Brera'}), _tA),
    );
    caso(
      'RR3',
      'aggiornamento: quartiere senza zona',
      false,
      () => _aggiornaA({'quartiere': 'Brera'}, _baseSenzaZona),
    );
  });

  group('Impostare, cambiare e togliere la zona (RR4-RR10)', () {
    caso(
      'RR4',
      'senza zona imposta la zona con zonaCambiataIl = ora',
      true,
      () => _aggiornaA({..._roma, 'zonaCambiataIl': _server}, _baseSenzaZona),
    );
    caso(
      'RR5',
      'cambio zona con ultimo cambio 23 ore fa',
      false,
      () => _aggiornaA(
        {..._roma, 'zonaCambiataIl': _server},
        {'zonaCambiataIl': _oreFa(22)},
      ),
    );
    caso(
      'RR5',
      'cambio zona con ultimo cambio 25 ore fa',
      true,
      () => _aggiornaA(
        {..._roma, 'zonaCambiataIl': _server},
        {'zonaCambiataIl': _oreFa(25)},
      ),
    );
    caso(
      'RR6',
      'toglie la zona con ultimo cambio 1 ora fa, campo invariato',
      true,
      () => _aggiornaA(_nessunaZona, {'zonaCambiataIl': _oreFa(1)}),
    );
    caso(
      'RR7',
      'toglie la zona e cambia zonaCambiataIl',
      false,
      () => _aggiornaA(
        {..._nessunaZona, 'zonaCambiataIl': _server},
        {'zonaCambiataIl': _oreFa(30)},
      ),
    );
    caso(
      'RR8',
      'cambia la zona senza aggiornare zonaCambiataIl',
      false,
      () => _aggiornaA(_roma, {'zonaCambiataIl': _passato}),
    );
    caso(
      'RR8',
      'cambia la zona con zonaCambiataIl scelto dal client (futuro)',
      false,
      () => _aggiornaA(
        {
          ..._roma,
          'zonaCambiataIl': DateTime.now().toUtc().add(const Duration(days: 1)),
        },
        {'zonaCambiataIl': _passato},
      ),
    );
    caso(
      'RR9',
      'cambia la zona con identitaCambiataIl di 1 ora fa invariato',
      true,
      () => _aggiornaA(
        {..._roma, 'zonaCambiataIl': _server},
        {'identitaCambiataIl': _oreFa(1), 'zonaCambiataIl': _passato},
      ),
    );
    caso(
      'RR10',
      'cambia nomeVisualizzato con identitaCambiataIl di 1 ora fa',
      false,
      () => _aggiornaA(
        {'nomeVisualizzato': 'Marco', 'identitaCambiataIl': _server},
        {'identitaCambiataIl': _oreFa(1)},
      ),
    );
    caso(
      'RR10',
      'cambia nomeVisualizzato dopo 25 ore',
      true,
      () => _aggiornaA(
        {'nomeVisualizzato': 'Marco', 'identitaCambiataIl': _server},
        {'identitaCambiataIl': _oreFa(25)},
      ),
    );
  });

  group('Casi aggiuntivi della consegna P5.0a', () {
    test('zona tolta e rimessa entro 24 ore: negato', () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      await _profiloAdmin(_a, {'zonaCambiataIl': _oreFa(1)});
      final togli = await _scrivi(
        'profili/$_a',
        {..._nessunaZona, 'aggiornatoIl': _server},
        _tA,
        aggiornamento: true,
      );
      expect(_ok(togli), isTrue, reason: 'togliere: HTTP $togli');
      // Porto indietro aggiornatoIl (RP37) senza toccare la zona.
      await _scrivi(
        'profili/$_a',
        {'aggiornatoIl': _passato},
        _admin,
        aggiornamento: true,
      );
      final rimetti = await _scrivi(
        'profili/$_a',
        {..._roma, 'zonaCambiataIl': _server, 'aggiornatoIl': _server},
        _tA,
        aggiornamento: true,
      );
      expect(_ok(rimetti), isFalse, reason: 'rimettere: HTTP $rimetti');
    });
    caso(
      'RR8',
      'zonaCambiataIl toccato senza cambiare la zona',
      false,
      () =>
          _aggiornaA({'zonaCambiataIl': _server}, {'zonaCambiataIl': _passato}),
    );
    caso(
      'RR8',
      'zonaCambiataIl toccato su profilo senza zona',
      false,
      () => _aggiornaA({'zonaCambiataIl': _server}, _baseSenzaZona),
    );
    caso(
      'RR4',
      'profilo di prima di P5.0 (senza zonaCambiataIl): presentazione',
      true,
      () => _aggiornaA({'presentazione': 'Ciao'}, {'zonaCambiataIl': _togli}),
    );
    caso(
      'RR4',
      'profilo di prima di P5.0 (senza zonaCambiataIl): cambio zona',
      true,
      () => _aggiornaA(
        {..._roma, 'zonaCambiataIl': _server},
        {'zonaCambiataIl': _togli},
      ),
    );
    caso(
      'RR6',
      'profilo di prima di P5.0: toglie la zona',
      true,
      () => _aggiornaA(_nessunaZona, {'zonaCambiataIl': _togli}),
    );
    caso(
      'RR4',
      'quartiere da solo cambiato con zona presente',
      true,
      () => _aggiornaA({'quartiere': 'Navigli'}),
    );
    test('batch impostaZona come il repository (profilo + utenti)', () async {
      if (motivoSalto != null) return markTestSkipped(motivoSalto!);
      await _utenteAdmin(_a, false);
      await _profiloAdmin(_a, {..._nessunaZona, 'zonaCambiataIl': _passato});
      final stato = await _commit([
        _scrittura('profili/$_a', {
          ..._roma,
          'zonaCambiataIl': _server,
          'aggiornatoIl': _server,
        }, aggiornamento: true),
        _scrittura('utenti/$_a', {
          'cittaManuale': true,
          'aggiornatoIl': _server,
        }, aggiornamento: true),
      ], _tA);
      expect(_ok(stato), isTrue, reason: 'HTTP $stato');
    });
    test(
      'batch togliZona come il repository (cittaManuale cancellato)',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _utenteAdmin(_a);
        await _profiloAdmin(_a, {'zonaCambiataIl': _oreFa(1)});
        final stato = await _commit([
          _scrittura('profili/$_a', {
            ..._nessunaZona,
            'aggiornatoIl': _server,
          }, aggiornamento: true),
          _scrittura(
            'utenti/$_a',
            {'aggiornatoIl': _server},
            aggiornamento: true,
            eliminati: ['cittaManuale'],
          ),
        ], _tA);
        expect(_ok(stato), isTrue, reason: 'HTTP $stato');
        final r = await _http(
          'GET',
          _fs('/v1/$_radice/utenti/$_a'),
          token: _admin,
        );
        expect(r.$2.contains('cittaManuale'), isFalse);
      },
    );
  });

  group('Luogo di ricerca e query (RR11-RR14)', () {
    for (final extra in <Map<String, Object?>>[
      {'luogoAttivo': 'roma'},
      {
        'comuniRecenti': ['roma', 'milano'],
      },
      {'cittaCercata': 'Roma'},
      {'geohashCercato': 'sr2yk'},
    ]) {
      caso('RR11', 'utenti/A con $extra', false, () async {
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
      'RR11',
      'profili/A con luogoAttivo',
      false,
      () => _aggiornaA({'luogoAttivo': 'roma'}),
    );
    caso('RR14', 'utenti/A cancella cittaManuale', true, () async {
      await _utenteAdmin(_a);
      return _commit([
        _scrittura(
          'utenti/$_a',
          {'aggiornatoIl': _server},
          aggiornamento: true,
          eliminati: ['cittaManuale'],
        ),
      ], _tA);
    });
    caso(
      'RR14',
      'utenti/A cancella un campo obbligatorio (creatoIl)',
      false,
      () async {
        await _utenteAdmin(_a);
        return _commit([
          _scrittura(
            'utenti/$_a',
            {'aggiornatoIl': _server},
            aggiornamento: true,
            eliminati: ['creatoIl'],
          ),
        ], _tA);
      },
    );
    test(
      'RR12: A senza zona esegue la query di Roma e trova i romani',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _profiloAdmin(_a, {..._nessunaZona, 'zonaCambiataIl': null});
        await _profiloAdmin('r1', _roma);
        // BUG-014: il telefono dichiara prima il centro dell'area di ricerca.
        await _areaRicerca('sr2yk');
        final r = await _vicini(celleRoma, _tA);
        expect(_ok(r.$1), isTrue, reason: 'HTTP ${r.$1} ${r.$2}');
        expect(_id(r.$2), ['r1']);
      },
    );
    test(
      'CR5: A con zona a Milano esegue la query di Roma (cercare altrove)',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _profiloAdmin(_a);
        await _profiloAdmin('r1', _roma);
        await _areaRicerca('sr2yk');
        final r = await _vicini(celleRoma, _tA);
        expect(_ok(r.$1), isTrue, reason: 'HTTP ${r.$1} ${r.$2}');
        expect(_id(r.$2), ['r1']);
      },
    );
    test(
      'BUG-014: A con area di ricerca a Milano non può interrogare Roma',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _profiloAdmin(_a, {..._nessunaZona, 'zonaCambiataIl': null});
        await _profiloAdmin('r1', _roma);
        await _areaRicerca('u0nd9');
        final r = await _vicini(celleRoma, _tA);
        expect(r.$1, 403, reason: r.$2);
      },
    );
    test(
      'BUG-014: celle sparse (Milano e Roma nella stessa query) negate',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _profiloAdmin(_a);
        await _areaRicerca('sr2yk');
        final r = await _vicini(['sr2yk', 'u0nd9'], _tA);
        expect(r.$1, 403, reason: r.$2);
      },
    );
    test(
      'BUG-014: senza zona e senza area di ricerca la query è negata',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _profiloAdmin(_a, {..._nessunaZona, 'zonaCambiataIl': null});
        await _profiloAdmin('r1', _roma);
        await _utenteAdmin(_a);
        final r = await _vicini(celleRoma, _tA);
        expect(r.$1, 403, reason: r.$2);
      },
    );
    test(
      'BUG-014: area di ricerca con un geohash di 7 caratteri negata',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _utenteAdmin(_a);
        final s = await _scrivi(
          'utenti/$_a',
          {'areaRicerca': 'sr2yk12', 'aggiornatoIl': _server},
          _tA,
          aggiornamento: true,
        );
        expect(s, 403);
      },
    );
    test(
      'RR13: il profilo di A senza zona non è nei risultati di Milano',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _profiloAdmin(_a, {..._nessunaZona, 'zonaCambiataIl': null});
        await _profiloAdmin('m1', {'geohash': 'u0nd9'});
        await _profiloAdmin(_b, {'geohash': 'u0nd9', 'visibile': false});
        final r = await _vicini(celleMilano, _tB);
        expect(_ok(r.$1), isTrue, reason: 'HTTP ${r.$1} ${r.$2}');
        expect(_id(r.$2), contains('m1'));
        expect(_id(r.$2), isNot(contains(_a)));
      },
    );
    test(
      'RR13: una query senza cella è rifiutata (nessuna lista dei senza zona)',
      () async {
        if (motivoSalto != null) return markTestSkipped(motivoSalto!);
        await _profiloAdmin(_a, {..._nessunaZona, 'zonaCambiataIl': null});
        final r = await _http(
          'POST',
          _fs('/v1/$_radice:runQuery'),
          token: _tB,
          corpo: {
            'structuredQuery': {
              'from': [
                {'collectionId': 'profili'},
              ],
              'limit': 20,
            },
          },
        );
        expect(_id(r.$2), isNot(contains(_a)));
      },
    );
  });
}
