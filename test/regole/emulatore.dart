// Aiuti per i test contro l'Emulator Suite (progetto demo-popi), solo con dart:io.
//
// Scelta (P0.9): test Dart in test/regole/ che parlano con le API REST degli
// emulatori. Nessuna dipendenza nuova, nessun SDK Firebase nei test, e le
// regole sono provate "dall'esterno" come le vedrebbe un client qualsiasi.
// Se gli emulatori non sono accesi i test vengono saltati con un messaggio.

import 'dart:convert';
import 'dart:io';

const String hostEmulatori = '127.0.0.1';
const String progetto = 'demo-popi';
const int portaAuth = 9099;
const int portaFirestore = 8080;

final String _radiceDocumenti =
    'projects/$progetto/databases/(default)/documents';

/// Risposta HTTP semplificata.
class Risposta {
  Risposta(this.stato, this.testo);
  final int stato;
  final String testo;
  dynamic get json => testo.isEmpty ? null : jsonDecode(testo);
  @override
  String toString() => 'HTTP $stato: $testo';
}

Future<Risposta> _chiama(
  String metodo,
  Uri url, {
  Object? corpo,
  String? token,
}) async {
  final client = HttpClient();
  try {
    final richiesta = await client.openUrl(metodo, url);
    richiesta.headers.contentType = ContentType.json;
    if (token != null) {
      richiesta.headers.set('Authorization', 'Bearer $token');
    }
    if (corpo != null) richiesta.write(jsonEncode(corpo));
    final risposta = await richiesta.close();
    final testo = await utf8.decodeStream(risposta);
    return Risposta(risposta.statusCode, testo);
  } finally {
    client.close(force: true);
  }
}

/// Vero se Auth e Firestore rispondono.
Future<bool> emulatoriAttivi() async {
  try {
    final a = await _chiama(
      'GET',
      Uri.http(
        '$hostEmulatori:$portaAuth',
        '/emulator/v1/projects/$progetto/config',
      ),
    );
    final f = await _chiama(
      'GET',
      Uri.http('$hostEmulatori:$portaFirestore', '/'),
    );
    return a.stato == 200 && f.stato == 200;
  } on Object {
    return false;
  }
}

/// Motivo da passare a `skip:` dei test (null se gli emulatori sono accesi).
String? motivoSalto;

Future<void> preparaSalto() async {
  motivoSalto = await emulatoriAttivi()
      ? null
      : 'Emulatori spenti: esegui firebase emulators:exec --project demo-popi '
            '--only auth,firestore "flutter test test/regole"';
}

/// Svuota Auth e Firestore tra un test e l'altro.
Future<void> pulisci() async {
  await _chiama(
    'DELETE',
    Uri.http(
      '$hostEmulatori:$portaFirestore',
      '/emulator/v1/projects/$progetto/databases/(default)/documents',
    ),
  );
  await _chiama(
    'DELETE',
    Uri.http(
      '$hostEmulatori:$portaAuth',
      '/emulator/v1/projects/$progetto/accounts',
    ),
  );
}

/// Utente creato nell'emulatore Auth.
class UtenteEmulatore {
  UtenteEmulatore(this.uid, this.token, this.email);
  final String uid;
  final String token;
  final String email;
}

Uri _auth(String percorso, [Map<String, String>? q]) => Uri.http(
  '$hostEmulatori:$portaAuth',
  '/identitytoolkit.googleapis.com/v1/$percorso',
  {'key': 'demo-api-key', ...?q},
);

Future<Risposta> registraAuth(String email, String password) => _chiama(
  'POST',
  _auth('accounts:signUp'),
  corpo: {'email': email, 'password': password, 'returnSecureToken': true},
);

Future<Risposta> accediAuth(String email, String password) => _chiama(
  'POST',
  _auth('accounts:signInWithPassword'),
  corpo: {'email': email, 'password': password, 'returnSecureToken': true},
);

Future<UtenteEmulatore> creaUtente(
  String email, [
  String password = 'Password1',
]) async {
  final r = await registraAuth(email, password);
  if (r.stato != 200) throw StateError('signUp fallita: $r');
  final j = r.json as Map<String, dynamic>;
  return UtenteEmulatore(j['localId'] as String, j['idToken'] as String, email);
}

Future<Risposta> inviaVerificaAuth(String idToken) => _chiama(
  'POST',
  _auth('accounts:sendOobCode'),
  corpo: {'requestType': 'VERIFY_EMAIL', 'idToken': idToken},
);

Future<Risposta> inviaResetAuth(String email) => _chiama(
  'POST',
  _auth('accounts:sendOobCode'),
  corpo: {'requestType': 'PASSWORD_RESET', 'email': email},
);

Future<Risposta> applicaCodice(String oobCode, {String? nuovaPassword}) =>
    _chiama(
      'POST',
      _auth(
        nuovaPassword == null ? 'accounts:update' : 'accounts:resetPassword',
      ),
      corpo: {'oobCode': oobCode, 'newPassword': ?nuovaPassword},
    );

Future<Risposta> cercaUtente(String idToken) =>
    _chiama('POST', _auth('accounts:lookup'), corpo: {'idToken': idToken});

/// Codici email emessi dall'emulatore (VERIFY_EMAIL, PASSWORD_RESET...).
Future<List<Map<String, dynamic>>> codiciOob() async {
  final r = await _chiama(
    'GET',
    Uri.http(
      '$hostEmulatori:$portaAuth',
      '/emulator/v1/projects/$progetto/oobCodes',
    ),
  );
  final lista = (r.json as Map<String, dynamic>)['oobCodes'] as List? ?? [];
  return lista.cast<Map<String, dynamic>>();
}

Future<List<Map<String, dynamic>>> codiciPer(String email, String tipo) async =>
    (await codiciOob())
        .where((c) => c['email'] == email && c['requestType'] == tipo)
        .toList();

// ---------- Firestore (REST) ----------

Uri _doc(String percorso) => Uri.http(
  '$hostEmulatori:$portaFirestore',
  '/v1/$_radiceDocumenti/$percorso',
);

Map<String, dynamic> _valore(Object v) {
  if (v is bool) return {'booleanValue': v};
  if (v is String) return {'stringValue': v};
  if (v is int) return {'integerValue': '$v'};
  if (v is DateTime) return {'timestampValue': v.toUtc().toIso8601String()};
  throw ArgumentError('tipo non supportato: $v');
}

/// Campi di un documento utente valido. I campi in [serverDate] saranno
/// sostituiti dall'ora del server nella scrittura.
Map<String, Object> campiUtenteValidi() => {
  'maggiorenne': true,
  'maggiorenneDichiaratoIl': 'SERVER',
  'informativaVersione': '2026-12-provvisoria',
  'informativaAccettataIl': 'SERVER',
  'terminiVersione': '2026-12-provvisori',
  'terminiAccettatiIl': 'SERVER',
  'creatoIl': 'SERVER',
  'aggiornatoIl': 'SERVER',
};

/// Scrive via `commit`. I valori `'SERVER'` diventano REQUEST_TIME.
/// [maschera]: se presente è un aggiornamento dei soli campi indicati
/// (il documento deve esistere); altrimenti è una creazione.
Future<Risposta> scrivi(
  String percorso,
  Map<String, Object> campi, {
  String? token,
  List<String>? maschera,
}) {
  final fields = <String, dynamic>{};
  final trasformazioni = <Map<String, dynamic>>[];
  campi.forEach((k, v) {
    if (v == 'SERVER') {
      trasformazioni.add({'fieldPath': k, 'setToServerValue': 'REQUEST_TIME'});
    } else {
      fields[k] = _valore(v);
    }
  });
  final scrittura = <String, dynamic>{
    'update': {'name': '$_radiceDocumenti/$percorso', 'fields': fields},
    if (maschera != null)
      'updateMask': {
        'fieldPaths': maschera
            .where((m) => !trasformazioni.any((t) => t['fieldPath'] == m))
            .toList(),
      },
    if (trasformazioni.isNotEmpty) 'updateTransforms': trasformazioni,
    'currentDocument': {'exists': maschera != null},
  };
  return _chiama(
    'POST',
    Uri.http('$hostEmulatori:$portaFirestore', '/v1/$_radiceDocumenti:commit'),
    corpo: {
      'writes': [scrittura],
    },
    token: token,
  );
}

Future<Risposta> leggi(String percorso, {String? token}) =>
    _chiama('GET', _doc(percorso), token: token);

Future<Risposta> elenca(String collezione, {String? token}) =>
    _chiama('GET', _doc(collezione), token: token);

Future<Risposta> cancella(String percorso, {String? token}) =>
    _chiama('DELETE', _doc(percorso), token: token);

/// Crea direttamente un documento utente valido saltando le regole (setup).
Future<void> creaDocumentoConAmministratore(String uid) async {
  final r = await scrivi('utenti/$uid', campiUtenteValidi(), token: 'owner');
  if (r.stato != 200) throw StateError('setup fallito: $r');
}
