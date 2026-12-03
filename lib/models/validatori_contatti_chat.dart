// Validatori puri del saluto (contatti.md §3.2, §8) e del testo di un
// messaggio (chat.md §5.2, §8). Stessa logica delle regole di Firestore:
// il telefono non deve mai inviare ciò che le regole rifiuterebbero.

import '../core/validazione/validatori_profilo.dart'
    show contieneContenutoVietato, pulisciPresentazione;
import 'costanti_chat.dart';
import 'costanti_contatti.dart';

// ---------------------------------------------------------------------------
// Saluto della richiesta di contatto
// ---------------------------------------------------------------------------

/// Errori del saluto.
enum ErroreSaluto {
  /// Oltre 200 caratteri (il campo non dovrebbe permetterlo).
  troppoLungo,

  /// Email, link o 6+ cifre: "Niente email, link o numeri di telefono nel
  /// saluto." (stessa funzione `contenutoVietato` del profilo, RP38).
  contenutoVietato,
}

/// Ripulisce il saluto prima dell'invio: toglie i caratteri di controllo
/// (l'a capo resta) e gli spazi iniziali e finali. Una riga di soli spazi
/// diventa `''` (saluto vuoto, ammesso).
String pulisciSaluto(String saluto) => pulisciPresentazione(saluto);

/// Valida il saluto GIÀ ripulito. `null` = valido (anche vuoto).
ErroreSaluto? validaSaluto(String saluto) {
  if (saluto.length > CostantiContatti.salutoMassimo) {
    return ErroreSaluto.troppoLungo;
  }
  if (contieneContenutoVietato(saluto)) return ErroreSaluto.contenutoVietato;
  return null;
}

// ---------------------------------------------------------------------------
// Testo di un messaggio
// ---------------------------------------------------------------------------

/// Errori del testo di un messaggio.
enum ErroreTestoMessaggio {
  /// Vuoto o di soli spazi e a capo: il pulsante Invia non è attivo.
  vuoto,

  /// Oltre 1000 caratteri: "Il messaggio può avere al massimo 1000 caratteri."
  troppoLungo,
}

/// Ripulisce il testo: toglie spazi e a capo iniziali e finali; gli a capo
/// interni restano (le regole chiedono `testo == testo.trim()`).
String pulisciTestoMessaggio(String testo) => testo.trim();

/// Valida il testo GIÀ ripulito. `null` = si può inviare.
/// La lunghezza è in unità UTF-16 (`String.length`), più severa del
/// conteggio delle regole: nessun falso rifiuto (chat.md §10).
ErroreTestoMessaggio? validaTestoMessaggio(String testo) {
  if (testo.isEmpty) return ErroreTestoMessaggio.vuoto;
  if (testo.length > CostantiChat.testoMassimo) {
    return ErroreTestoMessaggio.troppoLungo;
  }
  return null;
}

/// Tronca un testo incollato a 1000 unità senza spezzare una coppia
/// surrogata (es. un'emoji) a metà. Restituisce il testo e `true` se è
/// stato troncato (per l'avviso del designer).
(String, bool) troncaTestoMessaggio(String testo) {
  const massimo = CostantiChat.testoMassimo;
  if (testo.length <= massimo) return (testo, false);
  var fine = massimo;
  // Se l'ultima unità tenuta è la prima metà di una coppia, la togliamo.
  final unita = testo.codeUnitAt(fine - 1);
  if (unita >= 0xD800 && unita <= 0xDBFF) fine--;
  return (testo.substring(0, fine), true);
}
