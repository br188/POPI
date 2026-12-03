// Dati di prova dei contatti (contatti.md §11.1) per l'Emulator Suite.
//
// Avvio (con gli emulatori accesi, in un altro terminale):
//   firebase emulators:start --project demo-popi --only auth,firestore,storage
//   dart run tool/dati_prova_contatti.dart
//
// Crea (idempotente: si può rilanciare, riporta tutto allo stato iniziale):
// - A Marco (marco@prova.it, cella u0nd9), B Luca (luca@prova.it, u0ndd),
//   C Giorgio (giorgio@prova.it, u0ndc), H Hugo nascosto (hugo@prova.it),
//   S Sandro sospeso (sandro@prova.it); password Password1, email
//   verificata, consensi correnti, profilo completo;
// - le relazioni di partenza: A↔C accettata, C→B in attesa con saluto
//   "Ciao Luca, anche io ho due bimbi piccoli.", B↔H chiusa da H 2 giorni fa.
// Toglie i blocchi tra questi papà e azzera il loro contatore giornaliero
// (il documento `utenti` viene riscritto).

import 'comune_prova.dart';

Future<void> main() => eseguiScript(() async {
  final u = await preparaPapaDiProva();
  final ora = DateTime.now().toUtc();
  final a = u['A']!, b = u['B']!, c = u['C']!, h = u['H']!;
  await scriviDocumenti({
    'contatti/${coppiaProva(a, c)}': contattoProva(
      mittente: a,
      destinatario: c,
      stato: 'accettata',
      creata: ora.subtract(const Duration(days: 5)),
    ),
    'contatti/${coppiaProva(c, b)}': contattoProva(
      mittente: c,
      destinatario: b,
      stato: 'inAttesa',
      saluto: 'Ciao Luca, anche io ho due bimbi piccoli.',
      creata: ora.subtract(const Duration(hours: 3)),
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
  await rimuoviBlocchiTra(u.values.toList());
  return 'Dati di prova dei contatti caricati: A marco@prova.it, B luca@prova.it, '
      'C giorgio@prova.it, H hugo@prova.it (nascosto), S sandro@prova.it '
      '(sospeso), password $passwordProva.';
});
