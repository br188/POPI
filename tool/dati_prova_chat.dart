// Dati di prova della chat (chat.md §11) per l'Emulator Suite.
//
// Avvio (con gli emulatori accesi, in un altro terminale):
//   firebase emulators:start --project demo-popi --only auth,firestore,storage
//   dart run tool/dati_prova_chat.dart
//
// Usa gli stessi papà di tool/dati_prova_contatti.dart (A Marco, B Luca,
// C Giorgio, H Hugo, S Sandro; password Password1) e crea:
// - A↔B contatto accettato con 75 messaggi alternati, uno al minuto,
//   l'ultimo di B; A ha 3 non letti (per provare la paginazione 30+30+15);
// - A↔C contatto accettato e chat SENZA messaggi ("scrivi il primo");
// - B↔H contatto chiuso da H con 3 messaggi (conversazione in sola lettura).
// Idempotente: cancella i messaggi esistenti di queste chat (anche quelli
// scritti a mano durante le prove) e riscrive tutto.

import 'comune_prova.dart';

/// Documento `chat/{idCoppia}`.
Map<String, Object?> _chat(String a, String b, DateTime creata) => {
  'tipo': 'diretta',
  'membri': [a, b]..sort(),
  'creataIl': creata,
};

/// Riepilogo privato `utenti/{proprietario}/conversazioni/{idCoppia}`.
Map<String, Object?> _riepilogo({
  required String altro,
  required DateTime creata,
  required int nonLetti,
  ({String id, String autore, String testo, DateTime quando})? ultimo,
}) => {
  'tipo': 'diretta',
  'altro': altro,
  'ultimoMessaggio': ultimo == null
      ? null
      : {
          'id': ultimo.id,
          'autore': ultimo.autore,
          'testo': ultimo.testo,
          'inviatoIl': ultimo.quando,
        },
  'nonLetti': nonLetti,
  'creataIl': creata,
  'aggiornataIl': ultimo?.quando ?? creata,
};

/// Scrive una chat completa: documento, [quanti] messaggi alternati (uno
/// al minuto da [inizio], l'ultimo di [ultimoDi]) e i due riepiloghi.
Future<void> _scriviChat({
  required String a,
  required String b,
  required DateTime inizio,
  required int quanti,
  required String ultimoDi,
  required Map<String, int> nonLetti,
  required String Function(int numero) testo,
}) async {
  final id = coppiaProva(a, b);
  // Via i messaggi rimasti dalle prove precedenti.
  await cancellaDocumenti(await elencaDocumenti('chat/$id/messaggi'));
  final altroDiUltimo = ultimoDi == a ? b : a;
  final documenti = <String, Map<String, Object?>>{
    'chat/$id': _chat(a, b, inizio),
  };
  ({String id, String autore, String testo, DateTime quando})? ultimo;
  for (var i = 0; i < quanti; i++) {
    final autore = (quanti - 1 - i).isEven ? ultimoDi : altroDiUltimo;
    final quando = inizio.add(Duration(minutes: i + 1));
    final idMessaggio = 'prova${(i + 1).toString().padLeft(3, '0')}';
    documenti['chat/$id/messaggi/$idMessaggio'] = {
      'autore': autore,
      'testo': testo(i + 1),
      'inviatoIl': quando,
    };
    ultimo = (
      id: idMessaggio,
      autore: autore,
      testo: testo(i + 1),
      quando: quando,
    );
  }
  for (final (io, altro) in [(a, b), (b, a)]) {
    documenti['utenti/$io/conversazioni/$id'] = _riepilogo(
      altro: altro,
      creata: inizio,
      nonLetti: nonLetti[io] ?? 0,
      ultimo: ultimo,
    );
  }
  await scriviDocumenti(documenti);
}

Future<void> main() => eseguiScript(() async {
  final u = await preparaPapaDiProva();
  final ora = DateTime.now().toUtc();
  final a = u['A']!, b = u['B']!, c = u['C']!, h = u['H']!;
  await rimuoviBlocchiTra(u.values.toList());
  await scriviDocumenti({
    'contatti/${coppiaProva(a, b)}': contattoProva(
      mittente: a,
      destinatario: b,
      stato: 'accettata',
      creata: ora.subtract(const Duration(days: 3)),
    ),
    'contatti/${coppiaProva(a, c)}': contattoProva(
      mittente: a,
      destinatario: c,
      stato: 'accettata',
      creata: ora.subtract(const Duration(days: 5)),
    ),
    'contatti/${coppiaProva(b, h)}': contattoProva(
      mittente: b,
      destinatario: h,
      stato: 'chiusa',
      creata: ora.subtract(const Duration(days: 10)),
      chiusaDa: h,
      chiusaIl: ora.subtract(const Duration(days: 2)),
    ),
  });
  await _scriviChat(
    a: a,
    b: b,
    inizio: ora.subtract(const Duration(minutes: 90)),
    quanti: 75,
    ultimoDi: b,
    nonLetti: {a: 3},
    testo: (n) => 'Messaggio di prova $n',
  );
  await _scriviChat(
    a: a,
    b: c,
    inizio: ora.subtract(const Duration(days: 5)),
    quanti: 0,
    ultimoDi: c,
    nonLetti: const {},
    testo: (n) => '',
  );
  await _scriviChat(
    a: b,
    b: h,
    inizio: ora.subtract(const Duration(days: 9)),
    quanti: 3,
    ultimoDi: b,
    nonLetti: const {},
    testo: (n) => const [
      'Ciao Hugo, al parco sabato?',
      'Forse, ti faccio sapere.',
      'Ok, a presto.',
    ][n - 1],
  );
  return 'Dati di prova della chat caricati: A↔B 75 messaggi (A ha 3 non '
      'letti), A↔C senza messaggi, B↔H chiusa con 3 messaggi. Accedi con '
      'marco@prova.it / luca@prova.it, password $passwordProva.';
});
