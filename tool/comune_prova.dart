// Aiuti comuni agli script dei dati di prova di M3–M4 per l'Emulator Suite
// (solo dart:io: nessuna dipendenza in più).
//
// Scrivono con il token speciale "owner" dell'emulatore, che salta le
// regole: funzionano SOLO sull'emulatore, mai su un progetto reale.

import 'dart:convert';
import 'dart:io';

import 'package:popi/models/versioni_consensi.dart';

const String progettoProva = 'demo-popi';
const String _auth = '127.0.0.1:9099';
const String _firestore = '127.0.0.1:8080';
const String _radice = 'projects/$progettoProva/databases/(default)/documents';

/// Password di tutti gli utenti di prova.
const String passwordProva = 'Password1';

/// Un papà di prova: chiave breve (A, B...), nome, cella, visibile, sospeso.
typedef PapaProva = ({
  String chiave,
  String email,
  String nome,
  String cella,
  bool visibile,
  bool sospeso,
});

/// I papà di contatti.md §11.1 (usati anche da dati_prova_chat.dart).
const List<PapaProva> papaDiProva = [
  (
    chiave: 'A',
    email: 'marco@prova.it',
    nome: 'Marco',
    cella: 'u0nd9',
    visibile: true,
    sospeso: false,
  ),
  (
    chiave: 'B',
    email: 'luca@prova.it',
    nome: 'Luca',
    cella: 'u0ndd',
    visibile: true,
    sospeso: false,
  ),
  (
    chiave: 'C',
    email: 'giorgio@prova.it',
    nome: 'Giorgio',
    cella: 'u0ndc',
    visibile: true,
    sospeso: false,
  ),
  (
    chiave: 'H',
    email: 'hugo@prova.it',
    nome: 'Hugo',
    cella: 'u0nd9',
    visibile: false,
    sospeso: false,
  ),
  (
    chiave: 'S',
    email: 'sandro@prova.it',
    nome: 'Sandro',
    cella: 'u0nd9',
    visibile: true,
    sospeso: true,
  ),
];

Future<(int, Map<String, dynamic>)> _chiama(
  String metodo,
  Uri url, {
  Object? corpo,
  String? token,
}) async {
  final client = HttpClient();
  try {
    final r = await client.openUrl(metodo, url);
    r.headers.contentType = ContentType.json;
    if (token != null) r.headers.set('Authorization', 'Bearer $token');
    if (corpo != null) r.write(jsonEncode(corpo));
    final risposta = await r.close();
    final testo = await utf8.decodeStream(risposta);
    final json = testo.isEmpty ? <String, dynamic>{} : jsonDecode(testo);
    return (
      risposta.statusCode,
      json is Map<String, dynamic> ? json : <String, dynamic>{},
    );
  } finally {
    client.close(force: true);
  }
}

/// Un GeoPoint di Firestore (luogo di un evento, P5.2).
typedef PuntoProva = ({double lat, double lng});

Map<String, dynamic> _valore(Object? v) => switch (v) {
  null => {'nullValue': null},
  PuntoProva p => {
    'geoPointValue': {'latitude': p.lat, 'longitude': p.lng},
  },
  bool b => {'booleanValue': b},
  int i => {'integerValue': '$i'},
  String s => {'stringValue': s},
  DateTime d => {'timestampValue': d.toUtc().toIso8601String()},
  List<Object?> l => {
    'arrayValue': {
      'values': [for (final x in l) _valore(x)],
    },
  },
  Map<String, Object?> m => {
    'mapValue': {'fields': m.map((k, x) => MapEntry(k, _valore(x)))},
  },
  _ => throw ArgumentError('tipo non supportato'),
};

/// Scrive (crea o sostituisce) più documenti in un solo commit, saltando
/// le regole. [documenti]: percorso → campi.
Future<void> scriviDocumenti(
  Map<String, Map<String, Object?>> documenti,
) async {
  final scritture = [
    for (final e in documenti.entries)
      {
        'update': {
          'name': '$_radice/${e.key}',
          'fields': e.value.map((k, v) => MapEntry(k, _valore(v))),
        },
      },
  ];
  // Al massimo 500 scritture per commit.
  for (var i = 0; i < scritture.length; i += 400) {
    final parte = scritture.sublist(
      i,
      i + 400 > scritture.length ? scritture.length : i + 400,
    );
    final (stato, json) = await _chiama(
      'POST',
      Uri.http(_firestore, '/v1/$_radice:commit'),
      token: 'owner',
      corpo: {'writes': parte},
    );
    if (stato != 200) throw StateError('Scrittura fallita: $json');
  }
}

/// Cancella i documenti indicati (se non esistono non succede nulla).
Future<void> cancellaDocumenti(List<String> percorsi) async {
  if (percorsi.isEmpty) return;
  final (stato, json) = await _chiama(
    'POST',
    Uri.http(_firestore, '/v1/$_radice:commit'),
    token: 'owner',
    corpo: {
      'writes': [
        for (final p in percorsi) {'delete': '$_radice/$p'},
      ],
    },
  );
  if (stato != 200) throw StateError('Cancellazione fallita: $json');
}

/// Percorsi (relativi alla radice) di tutti i documenti di una collezione,
/// es. `chat/A_B/messaggi`: serve a ripulire prima di riscrivere.
Future<List<String>> elencaDocumenti(String collezione) async {
  final percorsi = <String>[];
  String? pagina;
  do {
    final (stato, json) = await _chiama(
      'GET',
      Uri.http(_firestore, '/v1/$_radice/$collezione', {
        'pageSize': '300',
        'mask.fieldPaths': '__name__',
        'pageToken': ?pagina,
      }),
      token: 'owner',
    );
    if (stato != 200) throw StateError('Lettura fallita: $json');
    for (final d in (json['documents'] as List?) ?? const []) {
      final nome = (d as Map<String, dynamic>)['name'] as String;
      percorsi.add(nome.substring(_radice.length + 1));
    }
    pagina = json['nextPageToken'] as String?;
  } while (pagina != null && pagina.isNotEmpty);
  return percorsi;
}

/// Toglie tutti i blocchi tra gli [uid] indicati (dati idempotenti).
Future<void> rimuoviBlocchiTra(List<String> uid) => cancellaDocumenti([
  for (final a in uid)
    for (final b in uid)
      if (a != b) 'blocchi/${a}_$b',
]);

/// Crea (o ritrova) un utente con email verificata. Restituisce l'uid.
Future<String> creaUtenteVerificato(String email) async {
  final chiave = {'key': 'demo-api-key'};
  final credenziali = {
    'email': email,
    'password': passwordProva,
    'returnSecureToken': true,
  };
  var (stato, json) = await _chiama(
    'POST',
    Uri.http(
      _auth,
      '/identitytoolkit.googleapis.com/v1/accounts:signUp',
      chiave,
    ),
    corpo: credenziali,
  );
  if (stato != 200) {
    (stato, json) = await _chiama(
      'POST',
      Uri.http(
        _auth,
        '/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword',
        chiave,
      ),
      corpo: credenziali,
    );
  }
  final uid = json['localId'];
  if (stato != 200 || uid is! String) {
    throw StateError('Utente di prova non creato: HTTP $stato');
  }
  final (verifica, _) = await _chiama(
    'POST',
    Uri.http(
      _auth,
      '/identitytoolkit.googleapis.com/v1/projects/$progettoProva/accounts:update',
    ),
    token: 'owner',
    corpo: {'localId': uid, 'emailVerified': true},
  );
  if (verifica != 200) throw StateError('Verifica email non riuscita');
  return uid;
}

/// Crea gli utenti di [papaDiProva] con documento privato e profilo
/// completo. Restituisce la mappa chiave → uid.
Future<Map<String, String>> preparaPapaDiProva() async {
  final ora = DateTime.now().toUtc();
  final vecchio = ora.subtract(const Duration(days: 30));
  final uid = <String, String>{};
  final documenti = <String, Map<String, Object?>>{};
  for (final p in papaDiProva) {
    final u = await creaUtenteVerificato(p.email);
    uid[p.chiave] = u;
    documenti['utenti/$u'] = {
      'maggiorenne': true,
      'maggiorenneDichiaratoIl': ora,
      'informativaVersione': VersioniConsensi.informativa,
      'informativaAccettataIl': ora,
      'terminiVersione': VersioniConsensi.termini,
      'terminiAccettatiIl': ora,
      'creatoIl': vecchio,
      'aggiornatoIl': ora,
      'cittaManuale': false,
    };
    documenti['profili/$u'] = {
      'nomeVisualizzato': p.nome,
      'fotoAggiornataIl': null,
      'presentazione': 'Papà di prova per lo sviluppo.',
      'interessi': ['parchi', 'calcio'],
      'figliNumero': 2,
      'figliFasce': ['3-5'],
      'citta': 'Milano',
      'quartiere': null,
      'paese': 'IT',
      'geohash': p.cella,
      'visibile': p.visibile,
      'sospeso': p.sospeso,
      'completo': true,
      'creatoIl': vecchio,
      'aggiornatoIl': vecchio,
      'identitaCambiataIl': vecchio,
      'zonaCambiataIl': vecchio, // P5.0
    };
  }
  await scriviDocumenti(documenti);
  return uid;
}

/// Id della coppia (stessa regola di `idCoppia` in lib/models/coppia.dart).
String coppiaProva(String a, String b) =>
    a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

/// Documento `contatti/{idCoppia}` già pronto (contatti.md §5.1).
Map<String, Object?> contattoProva({
  required String mittente,
  required String destinatario,
  required String stato,
  required DateTime creata,
  String saluto = '',
  String? chiusaDa,
  DateTime? chiusaIl,
}) {
  final membri = [mittente, destinatario]..sort();
  return {
    'membri': membri,
    'mittente': mittente,
    'destinatario': destinatario,
    'saluto': stato == 'chiusa' ? '' : saluto,
    'stato': stato,
    'creataIl': creata,
    'aggiornataIl': chiusaIl ?? creata,
    'chiusaDa': chiusaDa,
    'chiusaIl': chiusaIl,
  };
}

/// Esegue [corpo] e traduce gli errori più comuni in un messaggio chiaro.
Future<void> eseguiScript(Future<String> Function() corpo) async {
  try {
    stdout.writeln(await corpo());
  } on SocketException {
    stderr.writeln(
      'Emulatori non raggiungibili: avviali con '
      'firebase emulators:start --project demo-popi --only auth,firestore,storage',
    );
    exitCode = 1;
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  }
}
