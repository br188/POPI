// Dati di prova di "Papà vicini" (papa-vicini.md §12.1) per l'Emulator Suite.
//
// Avvio (con gli emulatori accesi, in un altro terminale):
//   firebase emulators:start --project demo-popi --only auth,firestore,storage
//   dart run tool/dati_prova_vicini.dart          # dati di §12.1
//   dart run tool/dati_prova_vicini.dart --molti  # + 45 papà nella cella u0nd9 (CV6)
//   dart run tool/dati_prova_vicini.dart --senza-zona  # il cercatore SENZA zona
//                                                      # di casa (P5.0, §3.3–§3.4)
//
// Crea:
// - l'utente che cerca: cercatore@prova.it / Password1, email verificata,
//   consensi correnti, profilo completo nella cella u0nd9 (Milano);
// - i profili P0–P7 (celle a distanze note), PN (nascosto), PS (sospeso),
//   F1–F4 (fasce d'età e interessi della tabella §12.2), con uid
//   `prova-P0`, `prova-F1`... (solo Firestore, nessun account Auth);
// - P5.0 (citta-ricerca.md): tre papà a Roma (`prova-R1`–`R3`, da cercare
//   con la barra della città) e `prova-SZ`, un profilo visibile SENZA zona
//   di casa che non deve comparire in nessun elenco (CR16).
//
// Scrive con il token speciale "owner" dell'emulatore, che salta le regole:
// funziona SOLO sull'emulatore, mai su un progetto reale.
// Solo dart:io e file puri del pacchetto: nessuna dipendenza in più.

import 'dart:convert';
import 'dart:io';

import 'package:popi/models/versioni_consensi.dart';

const _progetto = 'demo-popi';
const _auth = '127.0.0.1:9099';
const _firestore = '127.0.0.1:8080';
const _radice = 'projects/$_progetto/databases/(default)/documents';

const emailCercatore = 'cercatore@prova.it';
const passwordCercatore = 'Password1';

/// Profili di prova: (uid, cella, fasce figli, interessi, visibile, sospeso).
/// Le distanze tra centri da u0nd9 sono in §12.1.
const List<(String, String, List<String>, List<String>, bool, bool)>
profiliDiProva = [
  ('prova-P0', 'u0nd9', ['3-5'], ['calcio'], true, false), // 0,000 km
  ('prova-P1', 'u0ndd', ['3-5'], ['bici'], true, false), // 3,427 km
  ('prova-P2', 'u0ndc', [], ['corsa'], true, false), // 4,886 km
  ('prova-P3', 'u0ndf', ['6-10'], ['nuoto'], true, false), // 5,968 km
  ('prova-P4', 'u0ne1', [], ['musica'], true, false), // 9,773 km
  ('prova-P5', 'u0nds', ['0-2'], ['viaggi'], true, false), // 10,282 km
  ('prova-P6', 'u0nf8', [], ['cucina'], true, false), // 23,991 km
  ('prova-P7', 'u0nf9', [], ['calcio'], true, false), // 27,419 km: fuori
  ('prova-PN', 'u0nd9', [], ['calcio'], false, false), // nascosto
  ('prova-PS', 'u0nd9', [], ['calcio'], true, true), // sospeso
  ('prova-F1', 'u0ndd', ['0-2'], ['calcio'], true, false),
  ('prova-F2', 'u0ndd', ['3-5', '6-10'], ['cucina', 'parchi'], true, false),
  ('prova-F3', 'u0ndc', [], ['calcio', 'parchi'], true, false),
  ('prova-F4', 'u0ndc', ['0-2', '3-5'], ['lettura'], true, false),
];

/// P5.0: papà a Roma (celle intorno al centro di Roma dell'elenco, sr2yk).
const List<(String, String, List<String>, List<String>)> romaniDiProva = [
  ('prova-R1', 'sr2yk', ['3-5'], ['calcio']),
  ('prova-R2', 'sr2y7', ['0-2'], ['parchi']),
  ('prova-R3', 'sr2yh', [], ['museiCultura']),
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

Map<String, dynamic> _valore(Object? v) => switch (v) {
  null => {'nullValue': null},
  bool b => {'booleanValue': b},
  int i => {'integerValue': '$i'},
  String s => {'stringValue': s},
  DateTime d => {'timestampValue': d.toUtc().toIso8601String()},
  List<Object?> l => {
    'arrayValue': {
      'values': [for (final x in l) _valore(x)],
    },
  },
  _ => throw ArgumentError('tipo non supportato'),
};

/// Scrive (crea o sostituisce) un documento saltando le regole.
Future<void> _scrivi(String percorso, Map<String, Object?> campi) async {
  final (stato, json) = await _chiama(
    'POST',
    Uri.http(_firestore, '/v1/$_radice:commit'),
    token: 'owner',
    corpo: {
      'writes': [
        {
          'update': {
            'name': '$_radice/$percorso',
            'fields': campi.map((k, v) => MapEntry(k, _valore(v))),
          },
        },
      ],
    },
  );
  if (stato != 200) throw StateError('Scrittura di $percorso fallita: $json');
}

/// Un profilo di prova. Con [cella] `null` il profilo non ha la zona di
/// casa (P5.0): città, paese, geohash, quartiere e `zonaCambiataIl` null.
Map<String, Object?> _profilo({
  required String nome,
  required String? cella,
  String citta = 'Milano',
  required List<String> fasce,
  required List<String> interessi,
  bool visibile = true,
  bool sospeso = false,
  required DateTime creato,
}) => {
  'nomeVisualizzato': nome,
  'fotoAggiornataIl': null,
  'presentazione': 'Papà di prova per lo sviluppo.',
  'interessi': interessi,
  'figliNumero': fasce.isEmpty ? null : fasce.length,
  'figliFasce': fasce,
  'citta': cella == null ? null : citta,
  'quartiere': null,
  'paese': cella == null ? null : 'IT',
  'geohash': cella,
  'visibile': visibile,
  'sospeso': sospeso,
  'completo': true,
  'creatoIl': creato,
  'aggiornatoIl': creato,
  'identitaCambiataIl': creato,
  'zonaCambiataIl': cella == null ? null : creato,
};

/// Crea (o ritrova) l'utente che cerca e ne verifica l'email. Restituisce l'uid.
Future<String> _creaCercatore() async {
  final chiave = {'key': 'demo-api-key'};
  var (stato, json) = await _chiama(
    'POST',
    Uri.http(
      _auth,
      '/identitytoolkit.googleapis.com/v1/accounts:signUp',
      chiave,
    ),
    corpo: {
      'email': emailCercatore,
      'password': passwordCercatore,
      'returnSecureToken': true,
    },
  );
  if (stato != 200) {
    // Esiste già: accediamo per avere l'uid.
    (stato, json) = await _chiama(
      'POST',
      Uri.http(
        _auth,
        '/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword',
        chiave,
      ),
      corpo: {
        'email': emailCercatore,
        'password': passwordCercatore,
        'returnSecureToken': true,
      },
    );
  }
  final uid = json['localId'];
  if (stato != 200 || uid is! String) {
    throw StateError('Utente di prova non creato: HTTP $stato');
  }
  final (statoVerifica, _) = await _chiama(
    'POST',
    Uri.http(
      _auth,
      '/identitytoolkit.googleapis.com/v1/projects/$_progetto/accounts:update',
    ),
    token: 'owner',
    corpo: {'localId': uid, 'emailVerified': true},
  );
  if (statoVerifica != 200) throw StateError('Verifica email non riuscita');
  return uid;
}

Future<void> main(List<String> argomenti) async {
  final ora = DateTime.now().toUtc();
  final vecchio = ora.subtract(const Duration(days: 30)); // livello Attivo
  final recente = ora.subtract(const Duration(days: 2)); // livello Nuovo

  final senzaZona = argomenti.contains('--senza-zona');
  try {
    final uid = await _creaCercatore();
    await _scrivi('utenti/$uid', {
      'maggiorenne': true,
      'maggiorenneDichiaratoIl': ora,
      'informativaVersione': VersioniConsensi.informativa,
      'informativaAccettataIl': ora,
      'terminiVersione': VersioniConsensi.termini,
      'terminiAccettatiIl': ora,
      'creatoIl': ora,
      'aggiornatoIl': ora,
      // P5.0: cittaManuale c'è solo con la zona di casa.
      if (!senzaZona) 'cittaManuale': false,
    });
    await _scrivi(
      'profili/$uid',
      _profilo(
        nome: 'Cercatore',
        cella: senzaZona ? null : 'u0nd9',
        fasce: ['3-5'],
        interessi: ['calcio', 'parchi', 'lettura'],
        creato: vecchio,
      ),
    );

    var i = 0;
    for (final (id, cella, fasce, interessi, visibile, sospeso)
        in profiliDiProva) {
      await _scrivi(
        'profili/$id',
        _profilo(
          nome: id.substring('prova-'.length),
          cella: cella,
          fasce: fasce,
          interessi: interessi,
          visibile: visibile,
          sospeso: sospeso,
          creato: (i++).isEven ? vecchio : recente,
        ),
      );
    }

    for (final (id, cella, fasce, interessi) in romaniDiProva) {
      await _scrivi(
        'profili/$id',
        _profilo(
          nome: id.substring('prova-'.length),
          cella: cella,
          citta: 'Roma',
          fasce: fasce,
          interessi: interessi,
          creato: vecchio,
        ),
      );
    }
    await _scrivi(
      'profili/prova-SZ',
      _profilo(
        nome: 'SenzaZona',
        cella: null,
        fasce: const [],
        interessi: const ['calcio'],
        creato: vecchio,
      ),
    );

    var molti = 0;
    if (argomenti.contains('--molti')) {
      for (; molti < 45; molti++) {
        final n = molti.toString().padLeft(2, '0');
        await _scrivi(
          'profili/prova-M$n',
          _profilo(
            nome: 'Molti $n',
            cella: 'u0nd9',
            fasce: const [],
            interessi: const ['parchi'],
            creato: recente,
          ),
        );
      }
    }

    stdout.writeln(
      'Dati di prova caricati: utente $emailCercatore / '
      '$passwordCercatore${senzaZona ? ' (senza zona di casa)' : ''}, '
      '${profiliDiProva.length} profili di §12.1, '
      '${romaniDiProva.length} a Roma, 1 senza zona'
      '${molti > 0 ? ' + $molti nella cella u0nd9' : ''}.',
    );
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
