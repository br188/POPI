// Aiuti comuni ai test delle regole di M3 (contatti, sicurezza) e M4 (chat):
// client REST di Firestore e Storage dell'emulatore, token non firmati e
// preparazione dei dati con l'accesso amministrativo (`Bearer owner`, salta le
// regole). Nessuna dipendenza nuova, come in emulatore.dart.
//
//   env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY \
//     firebase emulators:exec --project demo-popi --only auth,firestore,storage \
//     "flutter test test/regole"
//
// Esito atteso: i test controllano HTTP 200 (consentito) oppure HTTP 403
// (negato dalle regole). Un 400, 404 o 409 inatteso è un errore del test o
// dei dati di prova, non un "negato": così un rifiuto non si confonde con una
// richiesta malformata.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'emulatore.dart';

const int portaStorage = 9199;
const String bucket = 'demo-popi.appspot.com';
const String radice = 'projects/demo-popi/databases/(default)/documents';
const String admin = 'owner';

const String uidA = 'utenteA';
const String uidB = 'utenteB';
const String uidC = 'utenteC';
const String uidD = 'utenteD'; // senza profilo

/// Coppia A_B (A < B per l'ordine lessicografico).
const String coppiaAB = 'utenteA_utenteB';
const String coppiaAC = 'utenteA_utenteC';

/// Segnaposto: il valore diventa l'ora del server (REQUEST_TIME).
const String server = 'SERVER';

/// Segnaposto: il campo non viene inviato.
const String togli = 'TOGLI';

/// Trasformazione "incrementa di [n]" (FieldValue.increment).
class Incrementa {
  const Incrementa(this.n);
  final int n;
}

String _b64(Map<String, Object?> d) =>
    base64Url.encode(utf8.encode(jsonEncode(d))).replaceAll('=', '');

/// JWT non firmato accettato dall'emulatore.
String token(String uid, {bool verificato = true}) {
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

final String tA = token(uidA);
final String tB = token(uidB);
final String tC = token(uidC);
final String tANonVerificato = token(uidA, verificato: false);

/// Ultima risposta ricevuta: serve come motivo nei messaggi d'errore.
String ultimaRisposta = '';

Future<(int, String)> http(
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
    final testo = await const Utf8Decoder(allowMalformed: true)
        .bind(risposta)
        .join();
    ultimaRisposta = testo.length > 300 ? testo.substring(0, 300) : testo;
    return (risposta.statusCode, testo);
  } finally {
    client.close(force: true);
  }
}

Uri _fs(String percorso) =>
    Uri.http('$hostEmulatori:$portaFirestore', percorso);

Map<String, dynamic> valore(Object? v) {
  if (v == null) return {'nullValue': null};
  if (v is bool) return {'booleanValue': v};
  if (v is int) return {'integerValue': '$v'};
  if (v is double) return {'doubleValue': v};
  if (v is String) return {'stringValue': v};
  if (v is Punto) {
    return {
      'geoPointValue': {'latitude': v.lat, 'longitude': v.lng},
    };
  }
  if (v is DateTime) return {'timestampValue': v.toUtc().toIso8601String()};
  if (v is List) {
    return {
      'arrayValue': {'values': v.map(valore).toList()},
    };
  }
  if (v is Map<String, Object?>) {
    return {
      'mapValue': {
        'fields': {
          for (final e in v.entries)
            if (e.value != togli) e.key: valore(e.value),
        },
      },
    };
  }
  throw ArgumentError('tipo non supportato: $v');
}

/// Punto geografico (GeoPoint di Firestore), per `eventi.luogo`.
class Punto {
  const Punto(this.lat, this.lng);
  final double lat;
  final double lng;
}

/// Una scrittura di un batch.
class Scr {
  Scr._(this.percorso, this.campi, this.esiste, {this.elimina = false});

  /// Creazione: il documento non deve esistere (regola `create`).
  factory Scr.crea(String percorso, Map<String, Object?> campi) =>
      Scr._(percorso, campi, false);

  /// Aggiornamento dei soli campi indicati (regola `update`).
  factory Scr.aggiorna(String percorso, Map<String, Object?> campi) =>
      Scr._(percorso, campi, true);

  /// Scrittura senza precondizione (crea o sovrascrive): serve a provare che
  /// la regola `update` neghi la riscrittura di un documento esistente.
  factory Scr.imposta(String percorso, Map<String, Object?> campi) =>
      Scr._(percorso, campi, null);

  factory Scr.cancella(String percorso) =>
      Scr._(percorso, const {}, null, elimina: true);

  final String percorso;
  final Map<String, Object?> campi;
  final bool? esiste;
  final bool elimina;

  Map<String, dynamic> json() {
    if (elimina) return {'delete': '$radice/$percorso'};
    final fields = <String, dynamic>{};
    final trasf = <Map<String, dynamic>>[];
    final mascheraTop = <String>[];

    void visita(String prefisso, Map<String, Object?> mappa, bool top) {
      mappa.forEach((k, v) {
        final p = prefisso.isEmpty ? k : '$prefisso.$k';
        if (v == togli) return;
        if (v == server) {
          trasf.add({'fieldPath': p, 'setToServerValue': 'REQUEST_TIME'});
        } else if (v is Incrementa) {
          trasf.add({
            'fieldPath': p,
            'increment': {'integerValue': '${v.n}'},
          });
        } else if (v is Map<String, Object?> && _haSegnaposto(v)) {
          // Mappa con valori del server dentro: la parte statica va nei
          // campi, i segnaposto nelle trasformazioni.
          final statica = <String, Object?>{
            for (final e in v.entries)
              if (e.value != server && e.value is! Incrementa) e.key: e.value,
          };
          _inserisci(fields, p, valore(statica));
          if (top) mascheraTop.add(k);
          visita(p, v, false);
        } else {
          _inserisci(fields, p, valore(v));
          if (top) mascheraTop.add(k);
        }
      });
    }

    visita('', campi, true);
    return {
      'update': {'name': '$radice/$percorso', 'fields': fields},
      if (esiste != null) 'currentDocument': {'exists': esiste},
      if (esiste == true) 'updateMask': {'fieldPaths': mascheraTop},
      if (trasf.isNotEmpty) 'updateTransforms': trasf,
    };
  }

  static bool _haSegnaposto(Map<String, Object?> m) =>
      m.values.any((v) => v == server || v is Incrementa);

  static void _inserisci(
    Map<String, dynamic> fields,
    String percorso,
    Map<String, dynamic> v,
  ) {
    final parti = percorso.split('.');
    if (parti.length == 1) {
      fields[percorso] = v;
    }
    // I campi annidati sono già dentro la mappa del genitore.
  }
}

/// Esegue le scritture in un'unica operazione atomica; restituisce lo stato.
Future<int> commit(List<Scr> scritture, String? tok) async => (await http(
  'POST',
  _fs('/v1/$radice:commit'),
  corpo: {'writes': scritture.map((s) => s.json()).toList()},
  token: tok,
)).$1;

Future<int> leggiDoc(String percorso, String? tok) async =>
    (await http('GET', _fs('/v1/$radice/$percorso'), token: tok)).$1;

/// Query su una collezione. [filtri] = (campo, operatore, valore) con
/// operatore `EQUAL` o `ARRAY_CONTAINS`. [padre] = percorso del documento
/// genitore per le sottocollezioni.
Future<int> interrogaColl(
  String collezione,
  String? tok, {
  String? padre,
  List<(String, String, Object)> filtri = const [],
  int? limit,
}) async {
  final cond = [
    for (final (c, op, v) in filtri)
      {
        'fieldFilter': {
          'field': {'fieldPath': c},
          'op': op,
          'value': valore(v),
        },
      },
  ];
  final q = {
    'structuredQuery': {
      'from': [
        {'collectionId': collezione},
      ],
      'limit': ?limit,
      if (cond.isNotEmpty)
        'where': cond.length == 1
            ? cond.first
            : {
                'compositeFilter': {'op': 'AND', 'filters': cond},
              },
    },
  };
  final base = padre == null ? '' : '/$padre';
  return (await http(
    'POST',
    _fs('/v1/$radice$base:runQuery'),
    corpo: q,
    token: tok,
  )).$1;
}

// ---------- Tempi ----------

DateTime ora() => DateTime.now().toUtc();
DateTime fa({int ore = 0, int giorni = 0}) =>
    ora().subtract(Duration(hours: ore, days: giorni));

/// Mezzanotte UTC di oggi: il valore di `request.time.date()`.
DateTime oggiUtc() {
  final n = ora();
  return DateTime.utc(n.year, n.month, n.day);
}

// ---------- Preparazione con l'accesso amministrativo ----------

Future<void> adminScrivi(String percorso, Map<String, Object?> campi) async {
  final s = await commit([Scr.imposta(percorso, campi)], admin);
  expect(s, 200, reason: 'preparazione $percorso: $ultimaRisposta');
}

Future<void> adminCancella(String percorso) async {
  final s = await commit([Scr.cancella(percorso)], admin);
  expect(s, 200, reason: 'cancellazione $percorso: $ultimaRisposta');
}

Future<void> profiloAdmin(
  String uid, {
  bool visibile = true,
  bool sospeso = false,
  bool completo = true,
}) => adminScrivi('profili/$uid', {
  'nomeVisualizzato': 'Papa ${uid.substring(uid.length - 1)}',
  'fotoAggiornataIl': null,
  'presentazione': '',
  'interessi': ['calcio', 'bici'],
  'figliNumero': 2,
  'figliFasce': ['3-5'],
  'citta': 'Milano',
  'quartiere': 'Brera',
  'paese': 'IT',
  'geohash': 'u0nd9',
  'visibile': visibile,
  'sospeso': sospeso,
  'completo': completo,
  'creatoIl': fa(giorni: 2),
  'aggiornatoIl': fa(giorni: 2),
  'identitaCambiataIl': fa(giorni: 2),
});

/// Documento `utenti/{uid}` valido, con il contatore facoltativo.
Future<void> utenteAdmin(String uid, {DateTime? giorno, Object? nelGiorno}) =>
    adminScrivi('utenti/$uid', {
      'maggiorenne': true,
      'maggiorenneDichiaratoIl': fa(giorni: 2),
      'informativaVersione': '2026-12-chat-provvisoria',
      'informativaAccettataIl': fa(giorni: 2),
      'terminiVersione': '2026-12-provvisori',
      'terminiAccettatiIl': fa(giorni: 2),
      'creatoIl': fa(giorni: 2),
      'aggiornatoIl': fa(giorni: 2),
      'richiesteGiorno': ?giorno,
      'richiesteNelGiorno': ?nelGiorno,
    });

String idCoppia(String x, String y) =>
    x.compareTo(y) < 0 ? '${x}_$y' : '${y}_$x';
List<String> membriOrdinati(String x, String y) =>
    x.compareTo(y) < 0 ? [x, y] : [y, x];

Future<void> contattoAdmin(
  String x,
  String y, {
  String stato = 'accettata',
  String? mittente,
  String? chiusaDa,
  DateTime? chiusaIl,
  String saluto = 'Ciao!',
}) {
  final m = mittente ?? x;
  final chiuso = stato == 'chiusa';
  return adminScrivi('contatti/${idCoppia(x, y)}', {
    'membri': membriOrdinati(x, y),
    'mittente': m,
    'destinatario': m == x ? y : x,
    'saluto': chiuso ? '' : saluto,
    'stato': stato,
    'creataIl': fa(giorni: 40),
    'aggiornataIl': fa(giorni: 40),
    'chiusaDa': chiuso ? (chiusaDa ?? x) : null,
    'chiusaIl': chiuso ? (chiusaIl ?? fa(giorni: 2)) : null,
  });
}

Future<void> bloccoAdmin(String bloccante, String bloccato) =>
    adminScrivi('blocchi/${bloccante}_$bloccato', {
      'bloccante': bloccante,
      'bloccato': bloccato,
      'nomeBloccato': 'Luca',
      'creatoIl': fa(giorni: 1),
    });

Map<String, Object?> ultimoMessaggioDi(
  String id,
  String autore,
  String testo,
) => {'id': id, 'autore': autore, 'testo': testo, 'inviatoIl': fa(ore: 1)};

/// Chat diretta tra x e y con i due riepiloghi (vuoti o con un messaggio).
Future<void> chatAdmin(
  String x,
  String y, {
  int nonLettiX = 0,
  int nonLettiY = 0,
  Map<String, Object?>? ultimo,
}) async {
  final id = idCoppia(x, y);
  await adminScrivi('chat/$id', {
    'tipo': 'diretta',
    'membri': membriOrdinati(x, y),
    'creataIl': fa(giorni: 3),
  });
  await adminScrivi('utenti/$x/conversazioni/$id', {
    'tipo': 'diretta',
    'altro': y,
    'ultimoMessaggio': ultimo,
    'nonLetti': nonLettiX,
    'creataIl': fa(giorni: 3),
    'aggiornataIl': fa(giorni: 1),
  });
  await adminScrivi('utenti/$y/conversazioni/$id', {
    'tipo': 'diretta',
    'altro': x,
    'ultimoMessaggio': ultimo,
    'nonLetti': nonLettiY,
    'creataIl': fa(giorni: 3),
    'aggiornataIl': fa(giorni: 1),
  });
}

Future<void> messaggioAdmin(
  String chatId,
  String id,
  String autore,
  String testo,
) => adminScrivi('chat/$chatId/messaggi/$id', {
  'autore': autore,
  'testo': testo,
  'inviatoIl': fa(ore: 1),
});

// ---------- Storage ----------

String _og(String percorso) => Uri.encodeComponent(percorso);

Future<int> caricaFoto(String percorso, String? tok) async => (await http(
  'POST',
  Uri.http('$hostEmulatori:$portaStorage', '/v0/b/$bucket/o', {
    'name': percorso,
  }),
  corpo: [0xff, 0xd8, 0xff, 0xe0, ...List.filled(100, 0x30)],
  token: tok,
  tipo: 'image/jpeg',
)).$1;

Future<int> scaricaFoto(String percorso, String? tok) async => (await http(
  'GET',
  Uri.parse(
    'http://$hostEmulatori:$portaStorage/v0/b/$bucket/o/${_og(percorso)}?alt=media',
  ),
  token: tok,
)).$1;

Future<bool> storageAttivo() async {
  try {
    return (await http(
          'GET',
          Uri.http('$hostEmulatori:$portaStorage', '/'),
        )).$1 >
        0;
  } on Object {
    return false;
  }
}

// ---------- Definizione dei casi ----------

enum Esito { consentito, negato }

/// Registra un caso. [lettura]: per i `get` un documento assente (404) conta
/// come consentito (la regola ha lasciato passare, RC20, RM16).
void casoRegola(
  String codice,
  String descrizione,
  Esito atteso,
  Future<int> Function() corpo, {
  bool lettura = false,
  bool storage = false,
}) {
  test(
    '$codice: $descrizione -> ${atteso == Esito.consentito ? 'consentito' : 'negato'}',
    () async {
      if (motivoSalto != null) {
        markTestSkipped(motivoSalto!);
        return;
      }
      if (storage && !await storageAttivo()) {
        markTestSkipped('Emulatore Storage spento (porta $portaStorage)');
        return;
      }
      final stato = await corpo();
      final passato = atteso == Esito.consentito
          ? (stato == 200 || (lettura && stato == 404))
          : stato == 403;
      expect(
        passato,
        isTrue,
        reason: 'atteso ${atteso.name}, ottenuto HTTP $stato ($ultimaRisposta)',
      );
    },
  );
}
