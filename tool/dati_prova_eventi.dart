// Dati di prova degli eventi (eventi.md §5, P5.2) per l'Emulator Suite.
//
// Avvio (con gli emulatori accesi, in un altro terminale):
//   firebase emulators:start --project demo-popi --only auth,firestore,storage
//   dart run tool/dati_prova_eventi.dart
//
// Usa gli stessi papà di tool/dati_prova_contatti.dart (A Marco, B Luca,
// C Giorgio...; password Password1) e crea a Milano:
// - ev-calcetto: di A, con bambini, gratis, tra 2 giorni, max 8; partecipa B;
//   chat con 3 messaggi, l'ultimo di B (A ha il pallino);
// - ev-birra: di B, solo papà, a pagamento, tra 4 giorni, max 2, già PIENO
//   (partecipa C);
// - ev-museo: di C, con bambini, tra 10 giorni, max 6; nessun altro iscritto;
// - ev-annullato: di A, annullato, tra 3 giorni (in "Passati e annullati"
//   di A e B; chat in sola lettura);
// - ev-passato: di A, finito ieri (chat ancora scrivibile per 6 giorni);
// - ev-roma: di C a Roma (fuori dai 25 km da Milano).
// Idempotente: riscrive questi documenti e cancella i messaggi delle loro
// chat. Nessuna foto (gli eventi non ne hanno).

import 'comune_prova.dart';

const PuntoProva _sempione = (lat: 45.4723, lng: 9.1767);
const PuntoProva _navigli = (lat: 45.4508, lng: 9.1747);
const PuntoProva _scienza = (lat: 45.4627, lng: 9.1708);
const PuntoProva _villaBorghese = (lat: 41.9142, lng: 12.4923);

Map<String, Object?> _evento({
  required String organizzatore,
  required String titolo,
  required DateTime inizio,
  required PuntoProva luogo,
  required String geohash4,
  required String luogoNome,
  String comune = 'Milano',
  bool conBambini = true,
  bool gratuito = true,
  int max = 8,
  int numero = 1,
  String stato = 'attivo',
  required DateTime creato,
}) => {
  'organizzatore': organizzatore,
  'titolo': titolo,
  'descrizione':
      'Evento di prova: ci troviamo, facciamo due chiacchiere e passiamo '
      'qualche ora insieme.',
  'conBambini': conBambini,
  'fasceBambini': conBambini ? ['3-5', '6-10'] : <String>[],
  'inizio': inizio,
  'fine': inizio.add(const Duration(hours: 2)),
  'luogoNome': luogoNome,
  'indirizzo': '',
  'comune': comune,
  'luogo': luogo,
  'geohash4': geohash4,
  'luogoPubblicoConfermato': true,
  'maxPartecipanti': max,
  'numeroPartecipanti': numero,
  'gratuito': gratuito,
  'notaCosto': gratuito ? '' : 'Ognuno paga la sua birra',
  'stato': stato,
  'motivoAnnullamento': stato == 'annullato' ? 'Previsto temporale' : '',
  'annullatoIl': stato == 'annullato' ? creato : null,
  'cambioImportanteIl': null,
  'creatoIl': creato,
  'aggiornatoIl': creato,
};

/// Scrive evento, partecipazioni, chat e riepiloghi (come T1 + T2).
Future<void> _scrivi(
  String id,
  Map<String, Object?> evento,
  List<String> altri,
  DateTime creato, {
  List<({String autore, String testo})> messaggi = const [],
  Map<String, DateTime> lettoFinoA = const {},
}) async {
  await cancellaDocumenti(await elencaDocumenti('chat/evento_$id/messaggi'));
  final organizzatore = evento['organizzatore']! as String;
  final membri = [organizzatore, ...altri];
  final documenti = <String, Map<String, Object?>>{
    'eventi/$id': {...evento, 'numeroPartecipanti': membri.length},
  };
  Map<String, Object?>? ultimo;
  for (var i = 0; i < messaggi.length; i++) {
    final m = messaggi[i];
    final quando = creato.add(Duration(minutes: 10 * (i + 1)));
    final idm = 'prova${i + 1}';
    documenti['chat/evento_$id/messaggi/$idm'] = {
      'autore': m.autore,
      'testo': m.testo,
      'inviatoIl': quando,
    };
    ultimo = {
      'id': idm,
      'autore': m.autore,
      'testo': m.testo,
      'inviatoIl': quando,
    };
  }
  documenti['chat/evento_$id'] = {
    'tipo': 'evento',
    'evento': id,
    'ultimoMessaggio': ultimo,
    'creataIl': creato,
  };
  for (final u in membri) {
    documenti['eventi/$id/partecipanti/$u'] = {'uid': u, 'iscrittoIl': creato};
    documenti['utenti/$u/conversazioni/evento_$id'] = {
      'tipo': 'evento',
      'evento': id,
      'lettoFinoA': lettoFinoA[u] ?? creato,
      'creataIl': creato,
    };
  }
  await scriviDocumenti(documenti);
}

Future<void> main() => eseguiScript(() async {
  final u = await preparaPapaDiProva();
  final ora = DateTime.now().toUtc();
  final a = u['A']!, b = u['B']!, c = u['C']!;
  await rimuoviBlocchiTra(u.values.toList());
  final creato = ora.subtract(const Duration(days: 1));
  final domani10 = DateTime.utc(ora.year, ora.month, ora.day + 1, 9);

  await _scrivi(
    'ev-calcetto',
    _evento(
      organizzatore: a,
      titolo: 'Calcetto e merenda al parco',
      inizio: domani10.add(const Duration(days: 1)),
      luogo: _sempione,
      geohash4: 'u0nd',
      luogoNome: 'Parco Sempione, ingresso Arco della Pace',
      creato: creato,
    ),
    [b],
    creato,
    messaggi: [
      (autore: a, testo: 'Ciao! Porto io il pallone.'),
      (autore: b, testo: 'Perfetto, noi portiamo la merenda.'),
      (autore: b, testo: 'Ci vediamo all\'Arco della Pace?'),
    ],
  );
  await _scrivi(
    'ev-birra',
    _evento(
      organizzatore: b,
      titolo: 'Birra tra papà sui Navigli',
      inizio: domani10.add(const Duration(days: 3, hours: 10)),
      luogo: _navigli,
      geohash4: 'u0nd',
      luogoNome: 'Darsena, lato piazza XXIV Maggio',
      conBambini: false,
      gratuito: false,
      max: 2,
      creato: creato,
    ),
    [c],
    creato,
  );
  await _scrivi(
    'ev-museo',
    _evento(
      organizzatore: c,
      titolo: 'Museo della Scienza con i bimbi',
      inizio: domani10.add(const Duration(days: 9)),
      luogo: _scienza,
      geohash4: 'u0nd',
      luogoNome: 'Museo della Scienza, ingresso via San Vittore',
      max: 6,
      creato: creato,
    ),
    const [],
    creato,
  );
  await _scrivi(
    'ev-annullato',
    _evento(
      organizzatore: a,
      titolo: 'Bici lungo il Naviglio',
      inizio: domani10.add(const Duration(days: 2)),
      luogo: _navigli,
      geohash4: 'u0nd',
      luogoNome: 'Alzaia Naviglio Grande, Darsena',
      stato: 'annullato',
      creato: creato,
    ),
    [b],
    creato,
  );
  await _scrivi(
    'ev-passato',
    _evento(
      organizzatore: a,
      titolo: 'Colazione al parco',
      inizio: ora.subtract(const Duration(days: 1, hours: 3)),
      luogo: _sempione,
      geohash4: 'u0nd',
      luogoNome: 'Parco Sempione, Arena Civica',
      creato: ora.subtract(const Duration(days: 5)),
    ),
    [c],
    ora.subtract(const Duration(days: 5)),
  );
  await _scrivi(
    'ev-roma',
    _evento(
      organizzatore: c,
      titolo: 'Passeggiata a Villa Borghese',
      inizio: domani10.add(const Duration(days: 2)),
      luogo: _villaBorghese,
      geohash4: 'sr2y',
      luogoNome: 'Villa Borghese, Pincio',
      comune: 'Roma',
      creato: creato,
    ),
    const [],
    creato,
  );
  return 'Eventi di prova caricati: 4 a Milano (uno pieno, uno annullato, '
      'uno passato), uno a Roma. Marco (marco@prova.it) organizza il '
      'calcetto e ha il pallino nella sua chat; password $passwordProva.';
});
