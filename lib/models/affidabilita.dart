// Livello di affidabilità per M2–M4 (affidabilita.md §3.1, papa-vicini.md §7).
//
// Funzione pura CONDIVISA (P1.4-R1, AFF.2): la usano il chip Nuovo/Attivo
// dell'elenco, la scheda di un papà e la scheda privata "Come crescere".
// Le soglie stanno solo in [CostantiAffidabilita]: nessun widget deve avere
// numeri propri.

import 'costanti_vicini.dart';
import 'profilo.dart';

/// Livelli possibili in M2. "Affidabile" arriverà in M5 con gli eventi.
enum LivelloAffidabilita {
  /// Tutto ciò che non è ancora "Attivo".
  nuovo,

  /// Profilo di almeno 14 giorni e almeno 2 su 3 tra foto, presentazione e
  /// figli indicati.
  attivo,
}

/// `true` se il papà ha indicato qualcosa sui figli: il numero oppure
/// almeno una fascia d'età (affidabilita.md §3.1).
bool haFigliIndicati(Profilo profilo) =>
    profilo.figliNumero != null || profilo.figliFasce.isNotEmpty;

/// `true` se la presentazione contiene almeno un carattere non vuoto.
bool haPresentazione(Profilo profilo) =>
    profilo.presentazione.trim().isNotEmpty;

/// Quanti dei 3 elementi di completezza sono presenti (0–3):
/// foto, presentazione non vuota, figli indicati.
int elementiCompletezza(Profilo profilo) => [
  profilo.haFoto,
  haPresentazione(profilo),
  haFigliIndicati(profilo),
].where((presente) => presente).length;

/// Giorni interi passati dalla creazione del profilo ([ora] meno
/// `creatoIl`); 0 se la data manca o è nel futuro (orologio sbagliato).
int giorniDiProfilo(Profilo profilo, DateTime ora) {
  final creato = profilo.creatoIl;
  if (creato == null) return 0;
  final giorni = ora.difference(creato).inDays;
  return giorni < 0 ? 0 : giorni;
}

/// Livello di [profilo] all'istante [ora] (l'orologio del telefono: il
/// livello è solo informativo, nessun permesso ne dipende).
///
/// Senza `creatoIl` (documento appena scritto o rotto) il livello è "Nuovo".
LivelloAffidabilita livelloAffidabilita(Profilo profilo, DateTime ora) {
  final creato = profilo.creatoIl;
  if (creato == null) return LivelloAffidabilita.nuovo;
  final anzianoAbbastanza =
      ora.difference(creato) >= CostantiAffidabilita.anzianitaMinimaAttivo;
  final completoAbbastanza =
      elementiCompletezza(profilo) >=
      CostantiAffidabilita.completezzaMinimaAttivo;
  return anzianoAbbastanza && completoAbbastanza
      ? LivelloAffidabilita.attivo
      : LivelloAffidabilita.nuovo;
}
